#import <UIKit/UIKit.h>
@interface LCC27Glass : UIControl
@property (nonatomic) CGFloat radius;
- (void)light:(CGPoint)v;
@end
@interface LCC27Motion : NSObject
+ (instancetype)shared;
- (void)add:(LCC27Glass *)v;
- (void)start;
- (void)stop;
@end
@interface LCC27Controller : UIViewController
@property (nonatomic, copy) void (^onClose)(void);
@end
