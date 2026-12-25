@interface SBIconModel : NSObject
- (void)addIcon:(id)icon;
- (void)importIcon:(id)icon;
- (id)applicationIconForDisplayIdentifier:(NSString *)ident;
- (NSArray *)visibleIconIdentifiers;
@end
