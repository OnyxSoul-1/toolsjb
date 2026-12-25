/*
 * LegacyHTML - a lightweight Xen HTML style widget engine for iOS 9 (32-bit).
 *
 * Shows an HTML/JS widget (like locktimeX) ONLY on the Lock Screen, in a
 * transparent UIWebView inside a top-level UIWindow.
 *
 * Visibility is driven by the device's real lock state: on lock we show the
 * overlay, on unlock we hide it immediately (SBLockScreenManager is queried
 * dynamically, Darwin lock notifications give hints, and a 0.5s timer is a
 * safety net). The widget therefore never stays on the Home Screen or over
 * other apps.
 *
 * Widgets live in:  /var/mobile/Library/LegacyHTML/<folder>/index.html
 * The sample locktimeX widget is installed there by this package.
 */

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#pragma mark - Preferences

static BOOL       lhEnabled      = YES;
static BOOL       lhLockscreen   = YES;
static NSString  *lhWidgetFolder = @"locktimeX";
static NSString  *lhPrefsID      = @"com.legacyhtml.prefs";

static void LHLoadPrefs(void) {
    CFPropertyListRef v;
    if ((v = CFPreferencesCopyAppValue(CFSTR("enabled"),      (CFStringRef)lhPrefsID))) { lhEnabled    = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
    if ((v = CFPreferencesCopyAppValue(CFSTR("lockscreen"),   (CFStringRef)lhPrefsID))) { lhLockscreen = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
    if ((v = CFPreferencesCopyAppValue(CFSTR("widgetFolder"), (CFStringRef)lhPrefsID))) { lhWidgetFolder = [(__bridge NSString *)v copy];        CFRelease(v); }
}

#pragma mark - Real lock state (queried dynamically, no private headers)

static NSNumber *LHQueryDeviceLocked(void) {
    Class cls = objc_getClass("SBLockScreenManager");
    if (!cls) return nil;

    id mgr = nil;
    if ([cls respondsToSelector:@selector(sharedInstance)]) {
        mgr = [cls performSelector:@selector(sharedInstance)];
    }
    if (!mgr && [cls respondsToSelector:@selector(sharedManager)]) {
        mgr = [cls performSelector:@selector(sharedManager)];
    }
    if (!mgr) return nil;

    SEL sel = @selector(isUILocked);
    if (![mgr respondsToSelector:sel]) return nil;

    typedef BOOL (*LHBoolIMP)(id, SEL);
    BOOL locked = ((LHBoolIMP)[mgr methodForSelector:sel])(mgr, sel);
    return @(locked);
}

#pragma mark - Widget window (Lock Screen only)

// Touch-transparent window: never hit-tested and never key, so touches
// always fall straight through to the lock screen / apps underneath.
@interface LHWidgetWindow : UIWindow
@end
@implementation LHWidgetWindow
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event { return NO; }
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event { return nil; }
- (BOOL)canBecomeKeyWindow { return NO; }
@end

@interface LHWidgetManager : NSObject
@property (nonatomic, strong) UIWindow *lockWindow;
@property (nonatomic, strong) NSTimer *timer;
+ (instancetype)shared;
- (void)configure;
- (void)createLockWindow;
- (void)destroyLockWindow;
- (void)syncVisibility;
- (void)syncVisibilityLockedHint:(NSNumber *)hint;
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
    wv.scrollView.userInteractionEnabled = NO;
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

- (void)createLockWindow {
    UIWindow *w = [[LHWidgetWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    w.windowLevel = UIWindowLevelStatusBar + 1;
    w.userInteractionEnabled = NO;
    w.hidden = YES;
    w.backgroundColor = [UIColor clearColor];
    [w addSubview:[self webViewForWidget]];
    self.lockWindow = w;
}

// Main thread only.
- (void)configure {
    [self.timer invalidate];
    self.timer = nil;
    if (self.lockWindow) {
        [self.lockWindow removeFromSuperview];
        self.lockWindow = nil;
    }

    if (!lhEnabled || !lhLockscreen) return;

    // Window is created lazily by syncVisibility only while locked.

    // Safety net: re-check the real lock state twice a second so the
    // overlay can never get stuck on screen after unlocking.
    self.timer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                  target:self
                                                selector:@selector(syncVisibility)
                                                userInfo:nil
                                                 repeats:YES];
    [self syncVisibility];
}

- (void)syncVisibility {
    [self syncVisibilityLockedHint:nil];
}

// Main thread only. A nil hint means "ask SpringBoard for the real state".
// The window only exists while locked: created on lock, destroyed on
// unlock, so it can never cover the Home Screen, apps or Settings.
- (void)syncVisibilityLockedHint:(NSNumber *)hint {
    if (!lhEnabled || !lhLockscreen) {
        [self destroyLockWindow];
        return;
    }

    NSNumber *locked = hint ?: LHQueryDeviceLocked();
    if (!locked) return; // unknown state: keep current setup

    if (locked.boolValue) {
        if (!self.lockWindow) [self createLockWindow];
        self.lockWindow.hidden = NO;
    } else {
        [self destroyLockWindow];
    }
}

- (void)destroyLockWindow {
    if (self.lockWindow) {
        [self.lockWindow removeFromSuperview];
        self.lockWindow = nil;
    }
}

- (void)reload {
    LHLoadPrefs();
    [self configure]; // configure() syncs visibility from the real lock state
}

@end

#pragma mark - Lock / unlock notifications (Darwin notify)

static void LHLockStateChanged(CFNotificationCenterRef center,
                               void *observer,
                               CFStringRef name,
                               const void *object,
                               CFDictionaryRef userInfo) {
    NSString *n = (__bridge NSString *)name;

    // Never touch UIKit from the Darwin callback thread.
    dispatch_async(dispatch_get_main_queue(), ^{
        LHWidgetManager *mgr = [LHWidgetManager shared];

        if ([n isEqualToString:@"com.apple.springboard.lockcomplete"]) {
            [mgr syncVisibilityLockedHint:@YES];
        } else if ([n isEqualToString:@"com.apple.springboard.lockstate"]) {
            NSString *state = nil;
            if (object && [(__bridge id)object isKindOfClass:[NSString class]]) {
                state = (__bridge NSString *)object; // "1" locked, "0" unlocked (when delivered)
            }
            if ([state isEqualToString:@"0"]) {
                [mgr syncVisibilityLockedHint:@NO];
            } else if ([state isEqualToString:@"1"]) {
                [mgr syncVisibilityLockedHint:@YES];
            } else {
                [mgr syncVisibility]; // no usable object: query real state
            }
        } else if ([n isEqualToString:lhPrefsID]) {
            [mgr reload];
        }
    });
}

#pragma mark - Entry point

%ctor {
    @autoreleasepool {
        // Belt and braces: the filter plist already restricts us to
        // SpringBoard, but never run in any other process (e.g. Settings).
        if (![[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"com.apple.springboard"]) return;

        LHLoadPrefs();

        CFNotificationCenterRef nc = CFNotificationCenterGetDarwinNotifyCenter();
        CFNotificationCenterAddObserver(nc, NULL, LHLockStateChanged,
            CFSTR("com.apple.springboard.lockcomplete"), NULL, CFNotificationSuspensionBehaviorCoalesce);
        CFNotificationCenterAddObserver(nc, NULL, LHLockStateChanged,
            CFSTR("com.apple.springboard.lockstate"), NULL, CFNotificationSuspensionBehaviorCoalesce);
        // PreferenceLoader posts this when settings are saved. Observers are
        // registered even when disabled at boot so the Enable toggle works live.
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
                NSLog(@"[LegacyHTML] loaded (enabled=%d, lockscreen=%d, widget folder: %@)",
                      lhEnabled, lhLockscreen, lhWidgetFolder);
            }];
    }
}
