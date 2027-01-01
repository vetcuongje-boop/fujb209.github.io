#import "LCC27.h"
#import <CoreMotion/CoreMotion.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>

static CGFloat LCCClarity(void) {
    NSNumber *n = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("glassClarity"), CFSTR("com.fujb-2009.liquidcc27")));
    return [n isKindOfClass:[NSNumber class]] ? MIN(MAX(n.doubleValue, 0), 1) : 0.7;
}
static id LCCFilter(NSString *type, NSString *key, CGFloat value) {
    Class c = NSClassFromString(@"CAFilter");
    SEL s = NSSelectorFromString(@"filterWithType:");
    if (![c respondsToSelector:s]) return nil;
    id f = ((id (*)(id, SEL, id))objc_msgSend)(c, s, type);
    @try { [f setValue:@(value) forKey:key]; } @catch (__unused NSException *e) {}
    return f;
}

@implementation LCC27Glass {
    CALayer *_backdrop, *_tint;
    CAGradientLayer *_rim, *_shine;
    CAShapeLayer *_mask;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        CGFloat k = LCCClarity();
        Class bc = NSClassFromString(@"CABackdropLayer");
        _backdrop = bc ? [bc layer] : [CALayer layer];
        NSMutableArray *filters = [NSMutableArray array];
        id blur = LCCFilter(@"gaussianBlur", @"inputRadius", 45 - 30 * k);
        id sat = LCCFilter(@"colorSaturate", @"inputAmount", 1.2 + k);
        if (blur) [filters addObject:blur];
        if (sat) [filters addObject:sat];
        _backdrop.filters = filters;
        _tint = [CALayer layer];
        _tint.backgroundColor = [UIColor colorWithWhite:0.6 alpha:0.55 - 0.43 * k].CGColor;
        _shine = [CAGradientLayer layer];
        _shine.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.18 * k].CGColor,
            (id)[UIColor colorWithRed:0.44 green:0.84 blue:1 alpha:0.10 * k].CGColor,
            (id)[UIColor colorWithRed:1 green:0.44 blue:0.65 alpha:0.06 * k].CGColor,
            (id)UIColor.clearColor.CGColor];
        _rim = [CAGradientLayer layer];
        id hi = (id)[UIColor colorWithWhite:1 alpha:0.35 + 0.4 * k].CGColor;
        id lo = (id)[UIColor colorWithWhite:1 alpha:0.08].CGColor;
        _rim.colors = @[hi, lo, lo, hi];
        _rim.locations = @[@0, @0.35, @0.65, @1];
        _mask = [CAShapeLayer layer];
        _mask.fillColor = UIColor.clearColor.CGColor;
        _mask.strokeColor = UIColor.blackColor.CGColor;
        _mask.lineWidth = 2.5;
        _rim.mask = _mask;
        for (CALayer *l in @[_backdrop, _tint, _shine, _rim]) [self.layer addSublayer:l];
        self.layer.masksToBounds = YES;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        [self addTarget:self action:@selector(down) forControlEvents:UIControlEventTouchDown];
        [self addTarget:self action:@selector(up) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [self light:CGPointZero];
        [[LCC27Motion shared] add:self];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = self.radius;
    _backdrop.frame = _tint.frame = _shine.frame = _rim.frame = _mask.frame = self.bounds;
    _mask.path = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:self.radius].CGPath;
}
- (void)light:(CGPoint)v {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _rim.startPoint = CGPointMake(0.2 + v.x * 0.5, v.y * 0.5);
    _rim.endPoint = CGPointMake(0.8 - v.x * 0.5, 1 - v.y * 0.5);
    _shine.startPoint = CGPointMake(0.3 + v.x * 0.4, 0);
    _shine.endPoint = CGPointMake(0.7 - v.x * 0.4, 0.6 + v.y * 0.2);
    [CATransaction commit];
}
- (void)down {
    [UIView animateWithDuration:0.12 animations:^{ self.transform = CGAffineTransformMakeScale(0.93, 0.93); }];
}
- (void)up {
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    CASpringAnimation *a = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
    a.fromValue = @0.93; a.toValue = @1; a.mass = 1; a.stiffness = 340; a.damping = 21;
    a.duration = a.settlingDuration;
    self.transform = CGAffineTransformIdentity;
    [self.layer addAnimation:a forKey:@"spring"];
}
@end

@implementation LCC27Motion {
    CMMotionManager *_manager;
    NSHashTable<LCC27Glass *> *_views;
    CMAttitude *_reference;
    CGPoint _filtered;
}
+ (instancetype)shared {
    static LCC27Motion *m; static dispatch_once_t once;
    dispatch_once(&once, ^{ m = [LCC27Motion new]; });
    return m;
}
- (instancetype)init {
    if ((self = [super init])) {
        _manager = [CMMotionManager new];
        _manager.deviceMotionUpdateInterval = 1.0 / 60.0;
        _views = [NSHashTable weakObjectsHashTable];
    }
    return self;
}
- (void)add:(LCC27Glass *)v { [_views addObject:v]; }
- (void)start {
    if (!_manager.deviceMotionAvailable || _manager.deviceMotionActive) return;
    _reference = nil; _filtered = CGPointZero;
    [_manager startDeviceMotionUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMDeviceMotion *d, NSError *e) {
        if (!d) return;
        CMAttitude *a = [d.attitude copy];
        if (!self->_reference) { self->_reference = a; return; }
        [a multiplyByInverseOfAttitude:self->_reference];
        CGPoint p = self->_filtered;
        p.x = p.x * 0.85 + MAX(-1, MIN(1, a.roll * 2)) * 0.15;
        p.y = p.y * 0.85 + MAX(-1, MIN(1, a.pitch * 2)) * 0.15;
        self->_filtered = p;
        for (LCC27Glass *g in self->_views) [g light:p];
    }];
}
- (void)stop { [_manager stopDeviceMotionUpdates]; }
@end
