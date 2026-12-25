/*
 * DarkMode - a best-effort system-wide dark mode for iOS 9 (32-bit).
 *
 * iOS 9 has no native dark mode, so this tweak does two things:
 *   1. Applies dark UIAppearance proxies (nav bars, tab bars, tables, ...).
 *   2. Hooks UIView/UILabel/etc. color setters to flip light -> dark.
 *
 * It is heuristic: apps that paint their own colors may not be fully covered.
 * Toggle in Settings, then respring to apply everywhere.
 */

#import <UIKit/UIKit.h>

static BOOL dmEnabled     = YES;
static BOOL dmBackgrounds = YES;
static NSString *dmPrefs  = @"com.darkmode.prefs";

static void DMLoadPrefs(void) {
    CFPropertyListRef v;
    if ((v = CFPreferencesCopyAppValue(CFSTR("enabled"),     (CFStringRef)dmPrefs))) { dmEnabled     = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
    if ((v = CFPreferencesCopyAppValue(CFSTR("backgrounds"),  (CFStringRef)dmPrefs))) { dmBackgrounds = [(__bridge NSNumber *)v boolValue]; CFRelease(v); }
}

static CGFloat DMLum(UIColor *c) {
    CGFloat r, g, b, a;
    if (![c getRed:&r green:&g blue:&b alpha:&a]) return 1.0;
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

static UIColor *DMDarken(UIColor *c) {
    if (!c) return c;
    CGFloat a = CGColorGetAlpha(c.CGColor);
    CGFloat lum = DMLum(c);
    if (lum > 0.5) {
        CGFloat k = (lum - 0.5) * 0.12; // a little variation so not everything is identical
        return [UIColor colorWithRed:(0.07 + k) green:(0.07 + k) blue:(0.09 + k) alpha:a];
    }
    return c; // already dark -> leave it
}

static UIColor *DMLighten(UIColor *c) {
    if (!c) return c;
    CGFloat a = CGColorGetAlpha(c.CGColor);
    CGFloat lum = DMLum(c);
    if (lum < 0.5) {
        return [UIColor colorWithRed:0.92 green:0.92 blue:0.94 alpha:a];
    }
    return c; // already light -> leave it
}

%hook UIView
- (void)setBackgroundColor:(UIColor *)color {
    if (dmEnabled && dmBackgrounds) color = DMDarken(color);
    %orig(color);
}
%end

%hook UILabel
- (void)setTextColor:(UIColor *)color {
    if (dmEnabled) color = DMLighten(color);
    %orig(color);
}
%end

%hook UITextField
- (void)setTextColor:(UIColor *)color {
    if (dmEnabled) color = DMLighten(color);
    %orig(color);
}
%end

%hook UITextView
- (void)setTextColor:(UIColor *)color {
    if (dmEnabled) color = DMLighten(color);
    %orig(color);
}
%end

#pragma mark - Appearance

static void DMApplyAppearance(void) {
    if (!dmEnabled) return;

    [UINavigationBar appearance].barStyle = UIBarStyleBlack;
    [[UINavigationBar appearance] setBarTintColor:[UIColor colorWithWhite:0.10 alpha:1.0]];
    [[UINavigationBar appearance] setTintColor:[UIColor colorWithWhite:0.9 alpha:1.0]];
    [[UINavigationBar appearance] setTitleTextAttributes:@{ NSForegroundColorAttributeName: [UIColor whiteColor] }];

    [[UITabBar appearance] setBarStyle:UIBarStyleBlack];
    [[UITabBar appearance] setBarTintColor:[UIColor blackColor]];
    [[UITabBar appearance] setTintColor:[UIColor colorWithWhite:0.9 alpha:1.0]];

    [[UIToolbar appearance] setBarStyle:UIBarStyleBlack];
    [[UIToolbar appearance] setBarTintColor:[UIColor colorWithWhite:0.12 alpha:1.0]];

    [[UITableView appearance] setBackgroundColor:[UIColor colorWithWhite:0.05 alpha:1.0]];
    [[UITableViewCell appearance] setBackgroundColor:[UIColor colorWithWhite:0.10 alpha:1.0]];

    [[UISwitch appearance] setOnTintColor:[UIColor colorWithRed:0.2 green:0.6 blue:1.0 alpha:1.0]];
    [[UISegmentedControl appearance] setTintColor:[UIColor colorWithWhite:0.9 alpha:1.0]];
    [[UISearchBar appearance] setBarStyle:UIBarStyleBlack];

    [[UITextField appearance] setTextColor:[UIColor whiteColor]];
    [[UILabel appearance] setTextColor:[UIColor whiteColor]];
}

static void DMReload(CFNotificationCenterRef center, void *observer,
                     CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    DMLoadPrefs();
    DMApplyAppearance();
    // For a full live re-theme, respring from Settings after toggling.
}

%ctor {
    @autoreleasepool {
        DMLoadPrefs();
        DMApplyAppearance();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
            NULL, DMReload, (__bridge CFStringRef)dmPrefs, NULL,
            CFNotificationSuspensionBehaviorCoalesce);
        NSLog(@"[DarkMode] loaded (enabled=%d, backgrounds=%d)", dmEnabled, dmBackgrounds);
    }
}
