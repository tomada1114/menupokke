#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
NSArray<NSNumber *> *MPItemPIDs(void);
double MPAnchor(void);
BOOL MPOpen(pid_t pid, BOOL secondary);
BOOL MPShortcut(void (^action)(void));
void MPStopShortcut(void);
@interface PokkeSession : NSObject
- (BOOL)hide:(NSArray<NSString *> *)hidden completion:(void (^)(BOOL))completion;
- (void)restore;
@end
NS_ASSUME_NONNULL_END
