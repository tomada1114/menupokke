#import "PokkeNative.h"
#import <AppKit/AppKit.h>
#import <dlfcn.h>

// Private macOS 27 SPI. A process-scoped lease avoids editing system preferences.
@protocol MPConfiguration
- (instancetype)initWithAllowedSystemItems:(NSArray *)items allowedBundleIdentifiers:(NSArray *)bundles;
@end
@protocol MPLease
- (void)activateWithConfiguration:(id)config completionHandler:(void (^)(NSError *))done;
- (void)invalidate;
@end

@implementation PokkeSession {
    id<MPLease> _lease;
}
- (void)restore {
    [_lease invalidate];
    _lease = nil;
}
- (BOOL)hide:(NSArray<NSString *> *)hidden completion:(void (^)(BOOL))completion {
    [self restore];
    if (!hidden.count || NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 27) return NO;
    static void *library;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        library = dlopen("/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore", RTLD_LOCAL|RTLD_LAZY);
    });
    Class config = NSClassFromString(@"MBAssessmentModeConfiguration");
    Class lease = NSClassFromString(@"MBAssessmentModeAssertion");
    if (!library || ![config instancesRespondToSelector:@selector(initWithAllowedSystemItems:allowedBundleIdentifiers:)]
        || ![lease instancesRespondToSelector:@selector(invalidate)]
        || ![lease instancesRespondToSelector:@selector(activateWithConfiguration:completionHandler:)]) return NO;
    NSMutableSet *visible = [NSMutableSet set];
    for (NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications) {
        NSString *key = app.bundleIdentifier;
        if (key && ![hidden containsObject:key]) [visible addObject:key];
    }
    id options = [[config alloc] initWithAllowedSystemItems:@[@0,@1,@2,@3,@4,@5,@6,@7,@8]
                                 allowedBundleIdentifiers:visible.allObjects];
    _lease = [[lease alloc] init];
    if (!options || !_lease) return NO;
    __weak id token = _lease;
    __weak PokkeSession *owner = self;
    [_lease activateWithConfiguration:options completionHandler:^(NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            PokkeSession *session = owner;
            if (session && token && session->_lease == token) completion(error == nil);
        });
    }];
    return YES;
}
@end
