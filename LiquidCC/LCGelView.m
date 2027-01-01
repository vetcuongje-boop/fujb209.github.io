#import "LCGelView.h"
#import "LiquidCCShared.h"
#import <CoreMotion/CoreMotion.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>

static id LCCMakeFilter(NSString *type, NSString *key, CGFloat value) {
    Class c = NSClassFromString(@"CAFilter");
    SEL s = NSSelectorFromString(@"filterWithType:");
    if (![c respondsToSelector:s]) return nil;
    id f = ((id (*)(id, SEL, id))objc_msgSend)(c, s, type);
    @try { [f setValue:@(value) forKey:key]; } @catch (__unused NSException *e) {}
    return f;
}

// Duong cong beo mesh: dich chuyen dinh theo ham sin giua vuot (band), do lon theo amp.
// CAMutableMeshTransform la class private cua QuartzCore nen tao qua runtime.
static id LCCBend(NSInteger divisions, CGFloat amp) {
    NSMutableArray *vertices = [NSMutableArray array];
    NSMutableArray *faces = [NSMutableArray array];
    for (NSInteger j = 0; j <= divisions; j++) {
        for (NSInteger i = 0; i <= divisions; i++) {
            CGFloat u = (CGFloat)i / divisions, v = (CGFloat)j / divisions;
            CGFloat bend = amp * sinf((float)(v * M_PI)) * sinf((float)(u * M_PI));
            [vertices addObject:[NSValue valueWithCGPoint:CGPointMake(u, v + bend * 0.08)]];
        }
    }
    for (NSInteger j = 0; j < divisions; j++) {
        for (NSInteger i = 0; i < divisions; i++) {
            NSInteger a = j * (divisions + 1) + i, b = a + 1, c = a + divisions + 1, d = c + 1;
            [faces addObject:@[@(a), @(c), @(d)]];
            [faces addObject:@[@(a), @(d), @(b)]];
        }
    }
    Class mc = NSClassFromString(@"CAMutableMeshTransform");
    if (!mc) return nil;
    SEL sel = NSSelectorFromString(@"meshTransformWithVertexCount:vertices:faceCount:faces:depthNormalization:");
    if (![mc respondsToSelector:sel]) return nil;
    return ((id (*)(id, SEL, NSUInteger, id, NSUInteger, id, id))objc_msgSend)(mc, sel, vertices.count, vertices, faces.count, faces, @0);
}

@implementation LCGelView {
    CALayer *_backdrop, *_tint, *_shineImg;
    CAGradientLayer *_rim, *_shine;
    CAShapeLayer *_mask;
    CGFloat _bend;
    BOOL _pressed;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _useGlass = LCCPrefBool(@"glass", YES);
        CGFloat k = LCCGlassClarity();
        Class bc = NSClassFromString(@"CABackdropLayer");
        _backdrop = bc ? [bc layer] : [CALayer layer];
        NSMutableArray *filters = [NSMutableArray array];
        id blur = LCCMakeFilter(@"gaussianBlur", @"inputRadius", 45 - 30 * k);
        id sat = LCCMakeFilter(@"colorSaturate", @"inputAmount", 1.2 + k);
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
        [self setUseGlass:_useGlass];
        [[LCTiltMotion shared] add:self];
    }
    return self;
}
- (void)setUseGlass:(BOOL)v {
    _useGlass = v;
    _backdrop.hidden = !v;
    _shine.hidden = !v;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = self.radius;
    _backdrop.frame = _tint.frame = _shine.frame = _rim.frame = _mask.frame = self.bounds;
    _mask.path = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:self.radius].CGPath;
    if (_bend > 0.001 && LCCPrefBool(@"lens", YES)) {
        id mesh = LCCBend(6, _pressed ? _bend : 0);
        if (mesh) @try { [_backdrop setValue:mesh forKey:@"meshTransform"]; } @catch (__unused NSException *e) {}
    }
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
- (void)pressBend:(CGFloat)factor {
    _bend = MIN(MAX(factor, 0), 1);
    [self setNeedsLayout];
}
- (void)down {
    _pressed = YES;
    BOOL gel = LCCPrefBool(@"pressGel", YES);
    BOOL lens = LCCPrefBool(@"lens", YES);
    if (lens) [self pressBend:1];
    if (gel) {
        [UIView animateWithDuration:0.12 animations:^{ self.transform = CGAffineTransformMakeScale(0.94, 1.05); }];
    }
}
- (void)up {
    _pressed = NO;
    BOOL gel = LCCPrefBool(@"pressGel", YES);
    if (gel) {
        CGFloat b = LCCPrefDouble(@"bounce", 0.5);
        [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
        CASpringAnimation *a = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
        a.fromValue = @0.94; a.toValue = @1;
        a.mass = 1; a.stiffness = 300 + 250 * b; a.damping = 16 + 14 * (1 - b);
        a.duration = a.settlingDuration;
        self.transform = CGAffineTransformIdentity;
        [self.layer addAnimation:a forKey:@"spring"];
    }
    if (LCCPrefBool(@"lens", YES)) {
        [UIView animateWithDuration:0.35 animations:^{ [self pressBend:0]; }];
    }
}
@end

@implementation LCTiltMotion {
    CMMotionManager *_manager;
    NSHashTable<LCGelView *> *_views;
    CMAttitude *_reference;
    CGPoint _filtered;
}
+ (instancetype)shared {
    static LCTiltMotion *m; static dispatch_once_t once;
    dispatch_once(&once, ^{ m = [LCTiltMotion new]; });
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
- (void)add:(LCGelView *)v { [_views addObject:v]; }
- (void)start {
    if (!LCCPrefBool(@"tiltRim", YES)) return;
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
        for (LCGelView *g in self->_views) [g light:p];
    }];
}
- (void)stop { [_manager stopDeviceMotionUpdates]; }
@end
