#import <UIKit/UIKit.h>

@interface LCPanelController : UIViewController
@property (nonatomic, copy) void (^onClose)(void);
- (void)reloadPanel;
@end
