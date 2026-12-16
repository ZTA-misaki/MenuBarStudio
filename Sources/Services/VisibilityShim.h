#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Whether the menu bar visibility restriction (assessment mode) is available
/// on this macOS version.
FOUNDATION_EXPORT BOOL MBSVisibilityIsAvailable(void);

/// Activates an allow-list for the menu bar. Only the listed system items and
/// app bundles remain visible. The completion is always delivered on the main
/// queue; on success it receives an opaque assertion handle that must be passed
/// to MBSVisibilityInvalidate when the restriction should end.
FOUNDATION_EXPORT void MBSVisibilityActivate(NSArray<NSNumber *> *allowedSystemItems,
                                             NSArray<NSString *> *allowedBundleIdentifiers,
                                             void (^completion)(id _Nullable assertion,
                                                                NSError * _Nullable error));

/// Releases an assertion returned by MBSVisibilityActivate.
FOUNDATION_EXPORT void MBSVisibilityInvalidate(id _Nullable assertion);

NS_ASSUME_NONNULL_END
