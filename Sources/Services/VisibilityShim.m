#import "VisibilityShim.h"
#import <AppKit/AppKit.h>
#import <dlfcn.h>
#import <objc/message.h>

// MenuBarClientCore is the private framework behind macOS 27's assessment
// (exam lockdown) mode, which can restrict the menu bar to an allow-list. We
// resolve it at runtime so a macOS release that changes it degrades to
// "unavailable" instead of failing to launch.
static NSString *const kVisibilityFrameworkPath =
    @"/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore";

static NSError *MBSVisibilityError(NSString *message) {
    return [NSError errorWithDomain:@"MenuBarStudio.Visibility"
                               code:1
                           userInfo:@{NSLocalizedDescriptionKey: message}];
}

BOOL MBSVisibilityIsAvailable(void) {
    static dispatch_once_t onceToken;
    static BOOL available = NO;
    dispatch_once(&onceToken, ^{
        if (dlopen(kVisibilityFrameworkPath.fileSystemRepresentation, RTLD_NOW | RTLD_LOCAL) == NULL) {
            return;
        }
        Class configurationClass = NSClassFromString(@"MBAssessmentModeConfiguration");
        Class assertionClass = NSClassFromString(@"MBAssessmentModeAssertion");
        if (configurationClass == nil || assertionClass == nil) {
            return;
        }
        SEL configurationInit = NSSelectorFromString(@"initWithAllowedSystemItems:allowedBundleIdentifiers:");
        SEL assertionActivate = NSSelectorFromString(@"activateWithConfiguration:completionHandler:");
        SEL assertionInvalidate = NSSelectorFromString(@"invalidate");
        available = [configurationClass instancesRespondToSelector:configurationInit]
            && [assertionClass instancesRespondToSelector:assertionActivate]
            && [assertionClass instancesRespondToSelector:assertionInvalidate];
    });
    return available;
}

void MBSVisibilityActivate(NSArray<NSNumber *> *allowedSystemItems,
                           NSArray<NSString *> *allowedBundleIdentifiers,
                           void (^completion)(id _Nullable assertion, NSError * _Nullable error)) {
    if (!MBSVisibilityIsAvailable()) {
        NSError *error = MBSVisibilityError(@"当前 macOS 版本不支持菜单栏可见性接口");
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, error);
        });
        return;
    }

    Class configurationClass = NSClassFromString(@"MBAssessmentModeConfiguration");
    Class assertionClass = NSClassFromString(@"MBAssessmentModeAssertion");
    SEL configurationInit = NSSelectorFromString(@"initWithAllowedSystemItems:allowedBundleIdentifiers:");
    SEL assertionActivate = NSSelectorFromString(@"activateWithConfiguration:completionHandler:");

    @try {
        // Both parameters must be NSArrays: the framework indexes into them.
        id configuration = ((id (*)(id, SEL, NSArray *, NSArray *))objc_msgSend)(
            [configurationClass alloc],
            configurationInit,
            [allowedSystemItems copy] ?: @[],
            [allowedBundleIdentifiers copy] ?: @[]);
        id assertion = [[assertionClass alloc] init];
        if (configuration == nil || assertion == nil) {
            NSError *error = MBSVisibilityError(@"无法创建菜单栏可见性配置");
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(nil, error);
            });
            return;
        }

        ((void (*)(id, SEL, id, void (^)(NSError *)))objc_msgSend)(
            assertion,
            assertionActivate,
            configuration,
            ^(NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(error ? nil : assertion, error);
                });
            });
    } @catch (NSException *exception) {
        NSString *reason = [NSString stringWithFormat:@"%@: %@", exception.name, exception.reason ?: @""];
        NSError *error = MBSVisibilityError(reason);
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, error);
        });
    }
}

void MBSVisibilityInvalidate(id assertion) {
    if (assertion == nil) {
        return;
    }
    SEL assertionInvalidate = NSSelectorFromString(@"invalidate");
    @try {
        if ([assertion respondsToSelector:assertionInvalidate]) {
            ((void (*)(id, SEL))objc_msgSend)(assertion, assertionInvalidate);
        }
    } @catch (NSException *exception) {
        NSLog(@"MBSVisibilityInvalidate failed: %@ — %@", exception.name, exception.reason);
    }
}
