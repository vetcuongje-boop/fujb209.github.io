#import "LiquidCCPanel.h"
#import "LiquidCCShared.h"
#import <objc/runtime.h>

@interface CCUIModularControlCenterOverlayViewController : UIViewController
- (void)dismissAnimated:(BOOL)animated withCompletionHandler:(id)handler;
@end

static char kPanel;
static NSString * const LCCConfigPath2 = @"/var/mobile/Library/ControlCenter/CC27ControlConfigurations.plist";

static void LCCPrefsChanged(__unused CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *vc = (__bridge UIViewController *)observer;
        LCPanelController *panel = objc_getAssociatedObject(vc, &kPanel);
        if (CFEqual(name, (__bridge CFStringRef)LCCNotifyResetLayout())) {
            [[NSFileManager defaultManager] removeItemAtPath:LCCConfigPath2 error:nil];
            [[NSFileManager defaultManager] removeItemAtPath:@"/var/mobile/Library/ControlCenter/CC27IconState.plist" error:nil];
        }
        [panel reloadPanel];
    });
}

%hook CCUIModularControlCenterOverlayViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (!LCCEnabled()) {
        LCPanelController *panel = objc_getAssociatedObject(self, &kPanel);
        [panel willMoveToParentViewController:nil];
        [panel.view removeFromSuperview];
        [panel removeFromParentViewController];
        objc_setAssociatedObject(self, &kPanel, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        UIViewController *m = nil;
        @try { m = [self valueForKey:@"_moduleCollectionViewController"]; } @catch (__unused NSException *e) {}
        if (m) m.view.hidden = NO;
        return;
    }
    @try {
        UIViewController *m = [self valueForKey:@"_moduleCollectionViewController"];
        m.view.hidden = YES;
    } @catch (__unused NSException *e) {}
    LCPanelController *panel = objc_getAssociatedObject(self, &kPanel);
    if (panel) { [panel reloadPanel]; return; }
    panel = [LCPanelController new];
    __weak CCUIModularControlCenterOverlayViewController *weakSelf = self;
    panel.onClose = ^{ [weakSelf dismissAnimated:YES withCompletionHandler:nil]; };
    [self addChildViewController:panel];
    panel.view.frame = self.view.bounds;
    panel.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:panel.view];
    [panel didMoveToParentViewController:self];
    objc_setAssociatedObject(self, &kPanel, panel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), (__bridge void *)self, LCCPrefsChanged,
        (__bridge CFStringRef)(LCCNotifyChanged()), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), (__bridge void *)self, LCCPrefsChanged,
        (__bridge CFStringRef)(LCCNotifyResetLayout()), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
}
%end
