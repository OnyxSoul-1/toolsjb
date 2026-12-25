/*
 * LegacyHTML - a lightweight Xen HTML style widget engine for iOS 9 (32-bit).
 *
 * It shows HTML/JS widgets (like your locktimeX) on the Lock Screen (and
 * optionally the Home Screen) by placing a transparent UIWebView inside a
 * top-level UIWindow. No private headers are required: it only uses public
 * UIKit + Darwin notifications that SpringBoard posts.
 *
 * Widgets live in:  /var/mobile/Library/LegacyHTML/<folder>/index.html
 * The sample locktimeX widget is installed there by this package.
 */

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#pragma mark - Preferences

static BOOL       lhEnabled      = YES;
static BOOL       lhLockscreen   = YES;
static BOOL       lhHomescreen   = NO;
static NSString  *lhWidgetFolder = @"locktimeX";
static NSString  *lhPrefsID      = @"com.legacyhtml.prefs";

static void LHLoadPrefs(void) {
    CFPropertyListRef v;
    if ((v = CFPreferencesCopyAppValue(CFSTR("enabled"),      (CFStringRef)lhPrefsID))) { lhEnabled    = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
    if ((v = CFPreferencesCopyAppValue(CFSTR("lockscreen"),   (CFStringRef)lhPrefsID))) { lhLockscreen = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
    if ((v = CFPreferencesCopyAppValue(CFSTR("homescreen"),   (CFStringRef)lhPrefsID))) { lhHomescreen = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
    if ((v = CFPreferencesCopyAppValue(CFSTR("widgetFolder"), (CFStringRef)lhPrefsID))) { lhWidgetFolder = [(__bridge NSString *)v copy];        CFRelease(v); }
}

#pragma mark - Widget window

@interface LHWidgetWindow : UIWindow
@end
@implementation LHWidgetWindow
// Allow any window level (so we can sit above the status bar on the lock screen).
- (BOOL)_isWindowLevelValid:(UIWindowLevel)level { return YES; }
@end

@interface LHWidgetManager : NSObject
@property (nonatomic, strong) LHWidgetWindow *lockWindow;
@property (nonatomic, strong) LHWidgetWindow *homeWindow;
+ (instancetype)shared;
- (void)configure;
- (void)showLockWidget;
- (void)hideLockWidget;
- (void)reload;
@end

@implementation LHWidgetManager

+ (instancetype)shared {
    static LHWidgetManager *m;
    static dispatch_once_t t;
    dispatch_once(&t, ^{ m = [[LHWidgetManager alloc] init]; });
    return m;
}

- (UIWebView *)webViewForWidget {
    UIWebView *wv = [[UIWebView alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    wv.opaque = NO;
    wv.backgroundColor = [UIColor clearColor];
    wv.scrollView.scrollEnabled = NO;
    wv.scrollView.bounces = NO;
    wv.userInteractionEnabled = NO;
    wv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    wv.scalesPageToFit = NO;

    NSString *base = [@"/var/mobile/Library/LegacyHTML" stringByAppendingPathComponent:lhWidgetFolder];
    NSString *html = [base stringByAppendingPathComponent:@"index.html"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:html]) {
        [wv loadRequest:[NSURLRequest requestWithURL:[NSURL fileURLWithPath:html]]];
    } else {
        NSLog(@"[LegacyHTML] widget not found: %@", html);
    }
    return wv;
}

- (LHWidgetWindow *)makeWindowAtLevel:(UIWindowLevel)level {
    LHWidgetWindow *w = [[LHWidgetWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    w.windowLevel = level;
    w.userInteractionEnabled = NO;
    w.hidden = YES;
    w.backgroundColor = [UIColor clearColor];
    [w addSubview:[self webViewForWidget]];
    // Adding a subview + setting hidden=NO later is enough to render an overlay.
    return w;
}

- (void)configure {
    if (self.lockWindow) { [self.lockWindow removeFromSuperview]; self.lockWindow = nil; }
    if (self.homeWindow) { [self.homeWindow removeFromSuperview]; self.homeWindow = nil; }

    if (lhLockscreen) {
        self.lockWindow = [self makeWindowAtLevel:(UIWindowLevelStatusBar + 1)];
    }
    if (lhHomescreen) {
        self.homeWindow = [self makeWindowAtLevel:(UIWindowLevelStatusBar - 1)];
    }
}

- (void)showLockWidget {
    if (lhEnabled && lhLockscreen && self.lockWindow) self.lockWindow.hidden = NO;
}

- (void)hideLockWidget {
    if (self.lockWindow) self.lockWindow.hidden = YES;
}

- (void)reload {
    LHLoadPrefs();
    [self configure];
    // If we are currently locked, re-show.
    [self showLockWidget];
}

@end

#pragma mark - Lock / unlock notifications (Darwin notify, no headers needed)

static void LHLockStateChanged(CFNotificationCenterRef center,
                               void *observer,
                               CFStringRef name,
                               const void *object,
                               CFDictionaryRef userInfo) {
    NSString *n = (__bridge NSString *)name;
    LHWidgetManager *mgr = [LHWidgetManager shared];

    if ([n isEqualToString:@"com.apple.springboard.lockcomplete"]) {
        [mgr showLockWidget];
    } else if ([n isEqualToString:@"com.apple.springboard.lockstate"]) {
        NSString *state = (__bridge NSString *)object; // "1" locked, "0" unlocked
        if ([state isEqualToString:@"0"]) [mgr hideLockWidget];
        else                              [mgr showLockWidget];
    } else if ([n isEqualToString:lhPrefsID]) {
        [mgr reload];
    }
}

#pragma mark - Entry point

%ctor {
    @autoreleasepool {
        // Belt and braces: the filter plist already restricts us to
        // SpringBoard, but never run in any other process (e.g. Settings).
        if (![[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"com.apple.springboard"]) return;

        LHLoadPrefs();
        if (!lhEnabled) return;

        CFNotificationCenterRef nc = CFNotificationCenterGetDarwinNotifyCenter();
        CFNotificationCenterAddObserver(nc, NULL, LHLockStateChanged,
            CFSTR("com.apple.springboard.lockcomplete"), NULL, CFNotificationSuspensionBehaviorCoalesce);
        CFNotificationCenterAddObserver(nc, NULL, LHLockStateChanged,
            CFSTR("com.apple.springboard.lockstate"), NULL, CFNotificationSuspensionBehaviorCoalesce);
        // PreferenceLoader posts this when settings are saved.
        CFNotificationCenterAddObserver(nc, NULL, LHLockStateChanged,
            (__bridge CFStringRef)lhPrefsID, NULL, CFNotificationSuspensionBehaviorCoalesce);

        // Defer window/webview creation until SpringBoard has finished
        // launching - creating UIWindows this early can destabilise it.
        [[NSNotificationCenter defaultCenter]
            addObserverForName:UIApplicationDidFinishLaunchingNotification
            object:nil
            queue:[NSOperationQueue mainQueue]
            usingBlock:^(NSNotification *note) {
                [[LHWidgetManager shared] configure];
                NSLog(@"[LegacyHTML] loaded (widget folder: %@)", lhWidgetFolder);
            }];
    }
}
