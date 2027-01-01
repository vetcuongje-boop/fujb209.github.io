#import "LCC27.h"
#import <objc/runtime.h>

@interface CCUIModularControlCenterOverlayViewController : UIViewController
- (void)dismissAnimated:(BOOL)animated withCompletionHandler:(id)handler;
@end

static char kPanel;
static BOOL Enabled(void) {
    // CFPreferences tu giai quyet dung duong dan tren rootless (Dopamine) va roothide (RootHide)
    NSNumber *n = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("isTweakEnabled"), CFSTR("com.fujb-2009.liquidcc27")));
    return [n isKindOfClass:[NSNumber class]] ? [n boolValue] : YES;
}
static void SetSystemHidden(UIViewController *vc, BOOL hidden) {
    @try {
        UIViewController *m = [vc valueForKey:@"_moduleCollectionViewController"];
        m.view.hidden = hidden;
    } @catch (__unused NSException *e) {}
}

%hook CCUIModularControlCenterOverlayViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    LCC27Controller *panel = objc_getAssociatedObject(self, &kPanel);
    BOOL on = Enabled();
    SetSystemHidden(self, on);
    if (!on) {
        [panel willMoveToParentViewController:nil];
        [panel.view removeFromSuperview];
        [panel removeFromParentViewController];
        objc_setAssociatedObject(self, &kPanel, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (panel) return;
    panel = [LCC27Controller new];
    __weak CCUIModularControlCenterOverlayViewController *weakSelf = self;
    panel.onClose = ^{ [weakSelf dismissAnimated:YES withCompletionHandler:nil]; };
    [self addChildViewController:panel];
    panel.view.frame = self.view.bounds;
    panel.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:panel.view];
    [panel didMoveToParentViewController:self];
    objc_setAssociatedObject(self, &kPanel, panel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
%end
