#import <UIKit/UIKit.h>

// Lop kinh Liquid cua Fujb: CABackdropLayer blur+saturate, vien gradient chay theo tilt,
// beo gel khi cham (pressGel) va beo mesh khi co Light Refraction (lens).
@interface LCGelView : UIControl
@property (nonatomic) CGFloat radius;
@property (nonatomic) BOOL useGlass;   // glassTiles tat -> chi co lop tint tron
- (void)light:(CGPoint)v;              // tilt vector -1..1 tu CoreMotion
- (void)pressBend:(CGFloat)factor;     // 0..1 do beo mesh luc nhan
@end

@interface LCTiltMotion : NSObject
+ (instancetype)shared;
- (void)add:(LCGelView *)v;
- (void)start;
- (void)stop;
@end
