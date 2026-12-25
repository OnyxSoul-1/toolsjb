/*
 * HideMyApps - hide apps from the Home Screen on iOS 9 (32-bit).
 *
 * How it works: it asks the SpringBoard icon model to skip any icon whose
 * bundle ID is in your hidden list. The list is edited in Settings
 * (comma-separated bundle IDs). A respring applies changes.
 *
 * NOTE: iOS 9's icon model is private and its exact method names vary slightly
 * between 9.0 - 9.3.6. The hooks below target the common iOS 9 selectors.
 * If an app still shows, check the method names in Headers/SBIconModel.h and
 * adjust (see README -> "Tuning HideMyApps").
 */

#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import "SBIcon.h"
#import "SBIconModel.h"
#import "SBIconController.h"

static NSMutableSet *hmaHidden;
static NSString *hmaPrefsID = @"com.hidemyapps.prefs";

static void HMALoadPrefs(void) {
    [hmaHidden removeAllObjects];
    CFPropertyListRef v = CFPreferencesCopyAppValue(CFSTR("hiddenApps"), (CFStringRef)hmaPrefsID);
    if (v) {
        NSString *csv = (__bridge NSString *)v;
        for (NSString *part in [csv componentsSeparatedByString:@","]) {
            NSString *bid = [part stringByTrimmingCharactersInSet:
                             [NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (bid.length) [hmaHidden addObject:[bid lowercaseString]];
        }
        CFRelease(v);
    }
}

static BOOL HMAShouldHide(NSString *bid) {
    if (!bid.length) return NO;
    return [hmaHidden containsObject:[bid lowercaseString]];
}

%group SpringBoard
%hook SBIconModel

- (void)addIcon:(id)icon {
    NSString *bid = [icon applicationBundleID];
    if (HMAShouldHide(bid)) return;
    %orig;
}

- (void)importIcon:(id)icon {
    NSString *bid = [icon applicationBundleID];
    if (HMAShouldHide(bid)) return;
    %orig;
}

- (id)applicationIconForDisplayIdentifier:(NSString *)ident {
    if (HMAShouldHide(ident)) return nil;
    return %orig;
}

- (NSArray *)visibleIconIdentifiers {
    NSArray *orig = %orig;
    NSMutableArray *out = [NSMutableArray arrayWithCapacity:orig.count];
    for (NSString *bid in orig) {
        if (!HMAShouldHide(bid)) [out addObject:bid];
    }
    return out;
}

%end
%end

static void HMAReload(CFNotificationCenterRef center, void *observer,
                      CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    HMALoadPrefs();
    SBIconController *ic = [%c(SBIconController) sharedInstance];
    if (ic && [ic respondsToSelector:@selector(reloadIcons)]) {
        [ic reloadIcons];
    }
}

%ctor {
    @autoreleasepool {
        hmaHidden = [NSMutableSet set];
        HMALoadPrefs();

        // Only hook inside SpringBoard (not in Preferences or other apps).
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
            %init(SpringBoard);
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                NULL, HMAReload, (__bridge CFStringRef)hmaPrefsID, NULL,
                CFNotificationSuspensionBehaviorCoalesce);
            NSLog(@"[HideMyApps] loaded with %lu hidden app(s)", (unsigned long)hmaHidden.count);
        }
    }
}
