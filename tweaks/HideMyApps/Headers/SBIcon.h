/*
 * Minimal SpringBoard header stubs for iOS 9 (32-bit).
 * These declare only the methods HideMyApps touches, so the tweak compiles
 * without the full private headers. If your exact iOS 9 build uses different
 * method names, adjust them here (see README).
 */
@interface SBIcon : NSObject
- (NSString *)applicationBundleID;
- (NSString *)displayName;
- (NSString *)leafIdentifier;
@end
