#import "LCC27.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import <CoreTelephony/CTCarrier.h>
#import <objc/message.h>
#import <dlfcn.h>

static id Obj(id t, NSString *n) {
    SEL s = NSSelectorFromString(n);
    return [t respondsToSelector:s] ? ((id (*)(id, SEL))objc_msgSend)(t, s) : nil;
}
static id Shared(NSString *c, NSString *s) { return Obj(NSClassFromString(c), s); }
static BOOL Flag(id t, NSString *n) {
    SEL s = NSSelectorFromString(n);
    return [t respondsToSelector:s] && ((BOOL (*)(id, SEL))objc_msgSend)(t, s);
}
static void SetFlag(id t, NSString *n, BOOL v) {
    SEL s = NSSelectorFromString(n);
    if ([t respondsToSelector:s]) ((void (*)(id, SEL, BOOL))objc_msgSend)(t, s, v);
}
static void Media(int command) {
    void *h = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    Boolean (*send)(int, id) = h ? (Boolean (*)(int, id))dlsym(h, "MRMediaRemoteSendCommand") : NULL;
    if (send) send(command, nil);
}
static UIImageView *Icon(NSString *name, CGFloat size, UIColor *color) {
    UIImage *i = [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightSemibold]];
    UIImageView *v = [[UIImageView alloc] initWithImage:i];
    v.tintColor = color; v.contentMode = UIViewContentModeCenter;
    return v;
}
static UILabel *Text(NSString *t, CGRect f, CGFloat size, CGFloat alpha) {
    UILabel *l = [[UILabel alloc] initWithFrame:f];
    l.text = t; l.numberOfLines = 2;
    l.font = [UIFont systemFontOfSize:size weight:UIFontWeightSemibold];
    l.textColor = [UIColor colorWithWhite:1 alpha:alpha];
    return l;
}
static void OnTap(UIControl *c, void (^block)(void)) {
    [c addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { block(); }] forControlEvents:UIControlEventTouchUpInside];
}
#define BLUE [UIColor colorWithRed:0.22 green:0.55 blue:1 alpha:1]
#define GREEN [UIColor colorWithRed:0.35 green:0.80 blue:0.42 alpha:1]
#define DIM [UIColor colorWithWhite:1 alpha:0.14]

@interface LCC27Slider : LCC27Glass
@property (nonatomic) CGFloat value;
@property (nonatomic, copy) void (^changed)(CGFloat);
@end
@implementation LCC27Slider { UIView *_fill; CGFloat _start; }
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        _fill = [UIView new];
        _fill.backgroundColor = [UIColor colorWithWhite:1 alpha:0.96];
        _fill.userInteractionEnabled = NO;
        [self addSubview:_fill];
    }
    return self;
}
- (void)setValue:(CGFloat)v {
    _value = MIN(MAX(v, 0), 1);
    CGSize s = self.bounds.size;
    _fill.frame = CGRectMake(0, s.height * (1 - _value), s.width, s.height * _value);
}
- (void)drag:(UIPanGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) _start = self.value;
    CGFloat raw = _start - [g translationInView:self].y / self.bounds.size.height;
    self.value = raw;
    if (self.changed) self.changed(self.value);
    CGFloat over = raw > 1 ? raw - 1 : (raw < 0 ? raw : 0);
    BOOL live = g.state == UIGestureRecognizerStateChanged;
    [UIView animateWithDuration:live ? 0 : 0.3 animations:^{
        self.transform = live ? CGAffineTransformMakeTranslation(0, -over * 18) : CGAffineTransformIdentity;
    }];
}
@end

@implementation LCC27Controller {
    UIScrollView *_scroll;
    CGFloat _s;
    NSArray<UIImageView *> *_dots;
}
- (CGRect)x:(CGFloat)x y:(CGFloat)y w:(CGFloat)w h:(CGFloat)h {
    return CGRectMake(x * _s, y * _s, w * _s, h * _s);
}
- (LCC27Glass *)glass:(CGRect)f in:(UIView *)p radius:(CGFloat)r {
    LCC27Glass *g = [[LCC27Glass alloc] initWithFrame:f];
    g.radius = r * _s;
    [p addSubview:g];
    return g;
}
- (void)icon:(NSString *)n in:(UIView *)p size:(CGFloat)size color:(UIColor *)c {
    UIImageView *v = Icon(n, size * _s, c);
    v.frame = p.bounds;
    [p addSubview:v];
}
// Toggle: the circle is coloured from the real system state
- (void)toggle:(CGRect)f in:(UIView *)p icon:(NSString *)n color:(UIColor *)on state:(BOOL (^)(void))state action:(void (^)(void))action {
    UIButton *b = [[UIButton alloc] initWithFrame:f];
    b.layer.cornerRadius = f.size.width / 2;
    b.backgroundColor = state() ? on : DIM;
    b.tintColor = UIColor.whiteColor;
    if (n) [b setImage:Icon(n, f.size.width * 0.42, UIColor.whiteColor).image forState:UIControlStateNormal];
    else {
        [b setTitle:@"ᛒ" forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:f.size.width * 0.6];
    }
    __weak UIButton *wb = b;
    OnTap(b, ^{
        action();
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2), dispatch_get_main_queue(), ^{ wb.backgroundColor = state() ? on : DIM; });
    });
    [p addSubview:b];
}
- (void)open:(NSString *)bundle {
    if (self.onClose) self.onClose();
    id ws = Shared(@"LSApplicationWorkspace", @"defaultWorkspace");
    SEL s = NSSelectorFromString(@"openApplicationWithBundleID:");
    if ([ws respondsToSelector:s]) ((BOOL (*)(id, SEL, id))objc_msgSend)(ws, s, bundle);
}
- (void)connectivity:(CGRect)f in:(UIView *)p kind:(int)kind {
    id wifi = Shared(@"SBWiFiManager", @"sharedInstance");
    id bt = Shared(@"BluetoothManager", @"sharedInstance");
    id air = Shared(@"SBAirplaneModeController", @"sharedInstance");
    if (kind == 0) [self toggle:f in:p icon:@"airplane" color:UIColor.orangeColor state:^BOOL{ return Flag(air, @"isInAirplaneMode"); } action:^{ SetFlag(air, @"setInAirplaneMode:", !Flag(air, @"isInAirplaneMode")); }];
    if (kind == 1) [self toggle:f in:p icon:@"wifi" color:BLUE state:^BOOL{ return Flag(wifi, @"wiFiEnabled"); } action:^{ SetFlag(wifi, @"setWiFiEnabled:", !Flag(wifi, @"wiFiEnabled")); }];
    if (kind == 2) [self toggle:f in:p icon:nil color:BLUE state:^BOOL{ return Flag(bt, @"enabled"); } action:^{ BOOL v = !Flag(bt, @"enabled"); SetFlag(bt, @"setPowered:", v); SetFlag(bt, @"setEnabled:", v); }];
}
- (void)transport:(UIView *)p y:(CGFloat)y spread:(CGFloat)d size:(CGFloat)size {
    NSArray *icons = @[@"backward.fill", @"play.fill", @"forward.fill"];
    int commands[3] = {5, 2, 4};
    for (int i = 0; i < 3; i++) {
        UIButton *b = [[UIButton alloc] initWithFrame:CGRectMake(p.bounds.size.width / 2 + (i - 1) * d * _s - 24 * _s, y * _s, 48 * _s, 48 * _s)];
        [b setImage:Icon(icons[i], (i == 1 ? size * 1.3 : size) * _s, UIColor.whiteColor).image forState:UIControlStateNormal];
        b.tintColor = UIColor.whiteColor;
        int c = commands[i];
        OnTap(b, ^{ Media(c); });
        [p addSubview:b];
    }
}
- (LCC27Slider *)slider:(CGRect)f in:(UIView *)p icon:(NSString *)n color:(UIColor *)c {
    LCC27Slider *v = [[LCC27Slider alloc] initWithFrame:f];
    v.radius = f.size.width / 2;
    UIImageView *i = Icon(n, 24 * _s, c);
    i.frame = CGRectMake(0, f.size.height - 58 * _s, f.size.width, 48 * _s);
    [v addSubview:i];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:v action:@selector(drag:)];
    [v addGestureRecognizer:pan];
    [_scroll.panGestureRecognizer requireGestureRecognizerToFail:pan];
    [p addSubview:v];
    return v;
}
- (void)pill:(CGRect)f in:(UIView *)p icon:(NSString *)n title:(NSString *)t sub:(NSString *)sub action:(void (^)(void))action {
    LCC27Glass *g = [self glass:f in:p radius:f.size.height / _s / 2];
    UIImageView *i = Icon(n, 24 * _s, UIColor.whiteColor);
    i.frame = [self x:13 y:13 w:40 h:40];
    [g addSubview:i];
    CGFloat w = f.size.width / _s - 68;
    [g addSubview:Text(t, [self x:62 y:sub ? 14 : 13 w:w h:sub ? 20 : 40], 14 * _s, 1)];
    if (sub) [g addSubview:Text(sub, [self x:62 y:34 w:w h:17], 12 * _s, 0.6)];
    if (action) OnTap(g, action);
}
- (void)pageGrid:(UIView *)p {
    __weak LCC27Controller *me = self;
    LCC27Glass *net = [self glass:[self x:38 y:130 w:149 h:149] in:p radius:32];
    [self connectivity:[self x:13 y:13 w:54 h:54] in:net kind:0];
    [self toggle:[self x:81 y:13 w:54 h:54] in:net icon:@"dot.radiowaves.left.and.right" color:BLUE state:^BOOL{ return NO; } action:^{ [me open:@"com.apple.Preferences"]; }];
    [self connectivity:[self x:13 y:81 w:54 h:54] in:net kind:1];
    [self toggle:[self x:81 y:81 w:24 h:24] in:net icon:@"chart.bar.fill" color:GREEN state:^BOOL{ return YES; } action:^{ [me open:@"com.apple.Preferences"]; }];
    [self connectivity:[self x:111 y:81 w:24 h:24] in:net kind:2];
    [self toggle:[self x:81 y:111 w:24 h:24] in:net icon:@"personalhotspot" color:GREEN state:^BOOL{ return NO; } action:^{ [me open:@"com.apple.Preferences"]; }];
    [self toggle:[self x:111 y:111 w:24 h:24] in:net icon:@"network" color:BLUE state:^BOOL{ return NO; } action:^{ [me open:@"com.apple.Preferences"]; }];

    LCC27Glass *media = [self glass:[self x:203 y:130 w:149 h:149] in:p radius:32];
    UIView *art = [[UIView alloc] initWithFrame:[self x:13 y:13 w:52 h:52]];
    art.backgroundColor = DIM; art.layer.cornerRadius = 12 * _s;
    [media addSubview:art];
    [media addSubview:Text(@"Không có nhạc", [self x:16 y:76 w:120 h:20], 13 * _s, 1)];
    [self transport:media y:100 spread:41 size:17];

    LCC27Glass *torch = [self glass:[self x:38 y:295 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"flashlight.off.fill" in:torch size:28 color:UIColor.whiteColor];
    OnTap(torch, ^{
        AVCaptureDevice *d = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
        if (d.hasTorch && [d lockForConfiguration:nil]) {
            d.torchMode = d.torchMode == AVCaptureTorchModeOn ? AVCaptureTorchModeOff : AVCaptureTorchModeOn;
            [d unlockForConfiguration];
        }
    });
    LCC27Glass *shazam = [self glass:[self x:120.5 y:295 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"waveform" in:shazam size:28 color:UIColor.whiteColor];
    LCC27Glass *lpm = [self glass:[self x:38 y:377.5 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"battery.25" in:lpm size:25 color:UIColor.whiteColor];
    OnTap(lpm, ^{
        id saver = Shared(@"_CDBatterySaver", @"batterySaver");
        SEL s = NSSelectorFromString(@"setPowerMode:error:");
        if ([saver respondsToSelector:s]) ((BOOL (*)(id, SEL, NSInteger, NSError **))objc_msgSend)(saver, s, NSProcessInfo.processInfo.lowPowerModeEnabled ? 0 : 1, NULL);
    });
    LCC27Glass *calc = [self glass:[self x:120.5 y:377.5 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"plus.forwardslash.minus" in:calc size:28 color:UIColor.whiteColor];
    OnTap(calc, ^{ [me open:@"com.apple.calculator"]; });

    LCC27Slider *light = [self slider:[self x:203 y:295 w:66.5 h:149] in:p icon:@"sun.max.fill" color:UIColor.systemYellowColor];
    light.value = UIScreen.mainScreen.brightness;
    light.changed = ^(CGFloat v) { UIScreen.mainScreen.brightness = v; };
    LCC27Slider *vol = [self slider:[self x:285.5 y:295 w:66.5 h:149] in:p icon:@"speaker.wave.2.fill" color:UIColor.systemTealColor];
    id av = Shared(@"AVSystemController", @"sharedAVSystemController");
    SEL get = NSSelectorFromString(@"getVolume:forCategory:"), set = NSSelectorFromString(@"setVolumeTo:forCategory:");
    float current = 0.5;
    if ([av respondsToSelector:get]) ((BOOL (*)(id, SEL, float *, id))objc_msgSend)(av, get, &current, @"Audio/Video");
    vol.value = current;
    vol.changed = ^(CGFloat v) {
        if ([av respondsToSelector:set]) ((BOOL (*)(id, SEL, float, id))objc_msgSend)(av, set, (float)v, @"Audio/Video");
    };

    [self pill:[self x:38 y:460 w:149 h:66.5] in:p icon:@"moon.fill" title:@"Tập trung" sub:nil action:^{ [me open:@"com.apple.Preferences"]; }];
    id lock = Shared(@"SBOrientationLockManager", @"sharedInstance");
    [self pill:[self x:203 y:460 w:149 h:66.5] in:p icon:@"lock.rotation.open" title:@"Khóa xoay" sub:Flag(lock, @"isUserLocked") ? @"Đã khóa" : @"Đã mở" action:^{
        Obj(lock, Flag(lock, @"isUserLocked") ? @"unlock" : @"lock");
        [me reload];
    }];
    [self pill:[self x:38 y:542.5 w:149 h:66.5] in:p icon:@"record.circle" title:@"Ghi\nmàn hình" sub:nil action:nil];
    LCC27Glass *dark = [self glass:[self x:203 y:542.5 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"circle.lefthalf.filled" in:dark size:30 color:UIColor.whiteColor];
    OnTap(dark, ^{
        id mode = [NSClassFromString(@"UISUserInterfaceStyleMode") new];
        @try { [mode setValue:[[mode valueForKey:@"modeValue"] integerValue] == 2 ? @1 : @2 forKey:@"modeValue"]; } @catch (__unused NSException *e) {}
    });
}
- (void)pageMedia:(UIView *)p {
    LCC27Glass *card = [self glass:[self x:38 y:171 w:314 h:561] in:p radius:40];
    UIView *art = [[UIView alloc] initWithFrame:[self x:24 y:24 w:266 h:266]];
    art.backgroundColor = DIM; art.layer.cornerRadius = 14 * _s;
    [card addSubview:art];
    [card addSubview:Text(@"Không có nhạc", [self x:24 y:316 w:220 h:22], 15 * _s, 1)];
    [card addSubview:Text(@"•••", [self x:262 y:316 w:30 h:22], 15 * _s, 0.6)];
    UIView *bar = [[UIView alloc] initWithFrame:[self x:24 y:358 w:266 h:7]];
    bar.backgroundColor = [UIColor colorWithWhite:1 alpha:0.35]; bar.layer.cornerRadius = 3.5 * _s;
    [card addSubview:bar];
    [card addSubview:Text(@"--:--", [self x:24 y:372 w:60 h:16], 11 * _s, 0.5)];
    [card addSubview:Text(@"--:--", [self x:262 y:372 w:40 h:16], 11 * _s, 0.5)];
    [self transport:card y:399 spread:64 size:28];
    UIButton *air = [[UIButton alloc] initWithFrame:[self x:117 y:505 w:80 h:31]];
    [air setTitle:@"AirPlay" forState:UIControlStateNormal];
    air.backgroundColor = DIM; air.layer.cornerRadius = 15.5 * _s;
    [card addSubview:air];
}
- (void)pageNet:(UIView *)p {
    [self pill:[self x:38 y:130 w:314 h:66.5] in:p icon:@"airplane" title:@"Chế độ máy bay" sub:@"Chạm biểu tượng" action:nil];
    [self connectivity:[self x:51 y:143 w:40 h:40] in:p kind:0];
    NSArray *titles = @[@"Wi-Fi", @"AirDrop", @"Di động", @"Bluetooth"];
    NSArray *icons = @[@"wifi", @"dot.radiowaves.left.and.right", @"chart.bar.fill", @""];
    for (int i = 0; i < 4; i++) {
        CGFloat x = 38 + (i % 2) * 165, y = 212.5 + (i / 2) * 165;
        LCC27Glass *g = [self glass:[self x:x y:y w:149 h:149] in:p radius:36];
        [g addSubview:Text(titles[i], [self x:18 y:108 w:125 h:20], 14 * _s, 1)];
        CGRect c = [self x:x + 13 y:y + 13 w:40 h:40];
        if (i == 0) [self connectivity:c in:p kind:1];
        else if (i == 3) [self connectivity:c in:p kind:2];
        else [self toggle:c in:p icon:icons[i] color:i == 2 ? GREEN : BLUE state:^BOOL{ return i == 2; } action:^{ [self open:@"com.apple.Preferences"]; }];
    }
    [self pill:[self x:38 y:542.5 w:314 h:66.5] in:p icon:@"personalhotspot" title:@"Điểm truy cập" sub:@"Cài đặt" action:^{ [self open:@"com.apple.Preferences"]; }];
    [self pill:[self x:38 y:624.5 w:314 h:66.5] in:p icon:@"network" title:@"VPN" sub:@"Cài đặt" action:^{ [self open:@"com.apple.Preferences"]; }];
}
- (void)reload {
    for (UIView *v in [self.view.subviews copy]) [v removeFromSuperview];
    CGSize size = self.view.bounds.size;
    _s = size.width / 390.0;
    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.pagingEnabled = YES;
    _scroll.showsVerticalScrollIndicator = NO;
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _scroll.contentSize = CGSizeMake(size.width, size.height * 3);
    _scroll.delegate = (id<UIScrollViewDelegate>)self;
    [self.view addSubview:_scroll];
    [_scroll addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)]];
    for (int i = 0; i < 3; i++) {
        UIView *p = [[UIView alloc] initWithFrame:CGRectMake(0, i * size.height, size.width, size.height)];
        [_scroll addSubview:p];
        if (i == 0) [self pageGrid:p]; else if (i == 1) [self pageMedia:p]; else [self pageNet:p];
    }
    UIDevice.currentDevice.batteryMonitoringEnabled = YES;
    NSString *carrier = @"";
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    carrier = [CTTelephonyNetworkInfo new].serviceSubscriberCellularProviders.allValues.firstObject.carrierName ?: @"";
#pragma clang diagnostic pop
    [self.view addSubview:Text(carrier, [self x:72 y:80 w:170 h:20], 15 * _s, 1)];
    UIImageView *signal = Icon(@"cellularbars", 14 * _s, UIColor.whiteColor);
    signal.frame = [self x:44 y:80 w:24 h:20];
    [self.view addSubview:signal];
    UILabel *battery = Text([NSString stringWithFormat:@"%.0f %%", MAX(0, UIDevice.currentDevice.batteryLevel) * 100], [self x:250 y:80 w:60 h:20], 15 * _s, 1);
    battery.textAlignment = NSTextAlignmentRight;
    [self.view addSubview:battery];
    UIImageView *cell = Icon(@"battery.75", 18 * _s, UIColor.whiteColor);
    cell.frame = [self x:314 y:80 w:32 h:20];
    [self.view addSubview:cell];
    UIImageView *wifi = Icon(@"wifi", 14 * _s, UIColor.whiteColor);
    wifi.frame = [self x:141 y:80 w:20 h:20];
    [self.view addSubview:wifi];
    for (int i = 0; i < 2; i++) {
        UIImageView *b = Icon(i ? @"power" : @"plus", 20 * _s, UIColor.whiteColor);
        b.frame = [self x:i ? 327 : 27 y:19 w:36 h:36];
        [self.view addSubview:b];
    }
    NSMutableArray *dots = [NSMutableArray array];
    NSArray *names = @[@"heart.fill", @"music.note", @"antenna.radiowaves.left.and.right"];
    for (int i = 0; i < 3; i++) {
        UIImageView *d = Icon(names[i], 16 * _s, UIColor.whiteColor);
        d.frame = [self x:357 y:353 + i * 55 w:28 h:28];
        d.alpha = i ? 0.4 : 1;
        d.tag = i; d.userInteractionEnabled = YES;
        [d addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dot:)]];
        [self.view addSubview:d];
        [dots addObject:d];
    }
    _dots = dots;
}
- (void)dot:(UITapGestureRecognizer *)g {
    [[UISelectionFeedbackGenerator new] selectionChanged];
    [_scroll setContentOffset:CGPointMake(0, g.view.tag * _scroll.bounds.size.height) animated:YES];
}
- (void)tapped:(UITapGestureRecognizer *)g {
    UIView *hit = [_scroll hitTest:[g locationInView:_scroll] withEvent:nil];
    if (hit.superview == _scroll && self.onClose) self.onClose();
}
- (void)scrollViewDidScroll:(UIScrollView *)s {
    NSInteger page = lround(s.contentOffset.y / MAX(1, s.bounds.size.height));
    for (UIImageView *d in _dots) d.alpha = d.tag == page ? 1 : 0.4;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reload];
    [[LCC27Motion shared] start];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [[LCC27Motion shared] stop];
}
@end
