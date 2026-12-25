@interface SBIconController : NSObject
+ (id)sharedInstance;
- (void)reloadIcons;
- (NSArray *)rootIconLists;
@end
