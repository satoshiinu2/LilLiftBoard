#import <UIKit/UIKit.h>
#import "Prefs.h"
#import "DockBar.h"

// LilLiftBoard raises the system keyboard on Home-button iPhones by giving
// UIKit a non-zero bottom device-specific padding, the same mechanism the
// system itself uses for the dock area on iPhone X and later. The keyboard
// background and the globe / dictation dock are laid out by UIKit into the
// added space, so nothing is left transparent below the keys.

%group LilLiftBoard

%hook UIKeyboardImpl

+ (UIEdgeInsets)deviceSpecificPaddingForInterfaceOrientation:(NSInteger)orientation inputMode:(id)mode {
    UIEdgeInsets padding = %orig;
    if (orientation == UIInterfaceOrientationPortrait || orientation == UIInterfaceOrientationPortraitUpsideDown) {
        // The value before our lift is applied: a non-zero bottom
        // means the keyboard already has a system dock area (iPhone
        // X-style layout), which changes where the bar may live.
        [LLBDockBar noteSystemBottomPadding:padding.bottom];
    }
    if (!LLBEnabled || LLBLiftAmount <= 0) {
        return padding;
    }
    if (padding.bottom > 0) {
        return padding;
    }
    if (orientation != UIInterfaceOrientationPortrait && orientation != UIInterfaceOrientationPortraitUpsideDown) {
        return padding;
    }
    padding.bottom = LLBLiftAmount;
    return padding;
}

%end

%hook UIKeyboardDockView

- (CGRect)bounds {
    CGRect bounds = %orig;
    // Growing the dock only makes sense for the space the lift itself
    // creates; a system dock area (iPhone X-style layout) already has
    // the height its layout expects.
    if (LLBEnabled && LLBLiftAmount > 0 && ![LLBDockBar systemDockActive]) {
        bounds.size.height += MIN(15.0, LLBLiftAmount);
    }
    return bounds;
}

- (void)layoutSubviews {
    %orig;
    [LLBDockBar syncWithDockView:(UIView *)self];
}

%end

// Fallback hosting for the dock bar (see DockBar.m): on Home-button
// devices the dock view may never get a usable frame, but the peripheral
// host view always spans the whole keyboard, lifted strip included.
%hook UIPeripheralHostView

- (void)layoutSubviews {
    %orig;
    [LLBDockBar syncWithHostView:(UIView *)self];
}

%end

%hook UIKeyboardLayoutStar

- (void)layoutSubviews {
    %orig;
    UIView *superview = [(UIView *)self superview];
    if ([superview isKindOfClass:NSClassFromString(@"UIPeripheralHostView")]) {
        [LLBDockBar syncWithHostView:superview];
    }
}

%end

// Last-resort hosting: the keyboard window itself. Its bounds are the
// whole keyboard, so the bar can sit in the lifted strip at its bottom
// no matter how the views inside are laid out.
%hook UITextEffectsWindow

- (void)layoutSubviews {
    %orig;
    // UITextEffectsWindow also hosts non-keyboard effects; where the
    // dedicated remote keyboard window class exists, only it counts.
    Class remoteKeyboardWindow = NSClassFromString(@"UIRemoteKeyboardWindow");
    if (!remoteKeyboardWindow || [(UIWindow *)self isKindOfClass:remoteKeyboardWindow]) {
        [LLBDockBar syncWithWindow:(UIWindow *)self];
    }
}

%end

%hook UIRemoteKeyboardWindow

- (void)layoutSubviews {
    %orig;
    [LLBDockBar syncWithWindow:(UIWindow *)self];
}

%end

%end

static void LLBInitHooks(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        %init(LilLiftBoard);
    });
}

%ctor {
    @autoreleasepool {
        // The UIKit bundle filter also matches daemons that link
        // UIKitCore (profiled, chronod, assistantd, searchd, ...).
        // Running the constructor there - UIDevice, prefs, hook
        // installation - deadlocks those daemons against the
        // ElleKit injection thread during userspace reboot, and
        // SpringBoard then hangs waiting on profiled and misses
        // its backboardd checkin watchdog deadline. The keyboard
        // only exists in apps, so do nothing outside a .app.
        if (![[NSBundle mainBundle].bundlePath hasSuffix:@".app"]) {
            return;
        }
        if ([UIDevice currentDevice].userInterfaceIdiom != UIUserInterfaceIdiomPhone) {
            return;
        }
        LLBReloadPrefs();
        LLBStartObservingPrefs();
        // Delayed hook installation in SpringBoard only:
        // SpringBoard has to check in with backboardd shortly
        // after launch, and keyboard layout hooks firing
        // throughout the launch layout storm can push it past
        // that watchdog deadline on a 2 GB device. The keyboard
        // is not used during the first seconds of SpringBoard,
        // so install after launch has settled there; in regular
        // apps the lift has to be ready immediately. The block
        // runs on the main queue, so it also cannot fire while
        // the main thread is still inside
        // applicationDidFinishLaunching:.
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
            // Install 3 seconds after launch finishes, with a
            // 20 second fallback. A plain fixed delay from load
            // time is not enough: a heavy launch (tweak install,
            // userspace reboot) can still be inside the checkin
            // window when it fires.
            [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    LLBInitHooks();
                });
            }];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(20.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                LLBInitHooks();
            });
        } else {
            LLBInitHooks();
        }
        // One more trigger for the window-hosted bar, in case the
        // keyboard window does not lay out again after it appears.
        [[NSNotificationCenter defaultCenter] addObserverForName:UIKeyboardDidShowNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *notification) {
            [LLBDockBar syncKeyboardWindows];
        }];
    }
}
