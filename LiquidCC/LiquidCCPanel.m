#import "LiquidCCPanel.h"
#import "LCGelView.h"
#import "LiquidCCShared.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import <CoreTelephony/CTCarrier.h>
#import <objc/message.h>
#import <objc/runtime.h>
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
typedef void (^MRInfoBlock)(CFDictionaryRef);
static void Media(int command) {
    void *h = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    Boolean (*send)(int, id) = h ? (Boolean (*)(int, id))dlsym(h, "MRMediaRemoteSendCommand") : NULL;
    if (send) send(command, nil);
}
static void NowPlayingInfo(MRInfoBlock block) {
    void *h = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    void (*getInfo)(dispatch_queue_t, MRInfoBlock) = h ? (void (*)(dispatch_queue_t, MRInfoBlock))dlsym(h, "MRMediaRemoteGetNowPlayingInfo") : NULL;
    if (getInfo) getInfo(dispatch_get_main_queue(), block);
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

static NSString * const LCCConfigPath = @"/var/mobile/Library/ControlCenter/CC27ControlConfigurations.plist";

@interface LCSlider : LCGelView
@property (nonatomic) CGFloat value;
@property (nonatomic, copy) void (^changed)(CGFloat);
@end
@implementation LCSlider { UIView *_fill; CGFloat _start; }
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

@implementation LCPanelController {
    UIScrollView *_scroll;
    CGFloat _s;
    NSArray<UIImageView *> *_dots;
    UILabel *_npTitleMini, *_npTitleBig, *_npArtistBig;
    UIView *_privacyPill;
    NSDictionary *_modules;
}

#pragma mark - helpers

- (CGRect)x:(CGFloat)x y:(CGFloat)y w:(CGFloat)w h:(CGFloat)h {
    CGFloat gridY = (y > 90) ? LCCPrefDouble(@"gridY", 0) : 0;
    CGFloat compactK = LCCPrefBool(@"compactMenu", NO) ? 0.94 : 1.0;
    return CGRectMake(x * _s, (y + gridY) * _s, w * _s * compactK, h * _s * compactK);
}
- (LCGelView *)glass:(CGRect)f in:(UIView *)p radius:(CGFloat)r {
    LCGelView *g = [[LCGelView alloc] initWithFrame:f];
    g.radius = LCCPrefBool(@"roundTiles", NO) ? MIN(f.size.width, f.size.height) / 2 : r * _s;
    [p addSubview:g];
    return g;
}
- (LCGelView *)tileGlass:(CGRect)f in:(UIView *)p radius:(CGFloat)r {
    LCGelView *g = [self glass:f in:p radius:r];
    g.useGlass = LCCPrefBool(@"glass", YES) && LCCPrefBool(@"glassTiles", YES);
    return g;
}
- (void)icon:(NSString *)n in:(UIView *)p size:(CGFloat)size color:(UIColor *)c {
    UIImageView *v = Icon(n, size * _s, c);
    v.frame = p.bounds;
    [p addSubview:v];
}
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
- (LCSlider *)slider:(CGRect)f in:(UIView *)p icon:(NSString *)n color:(UIColor *)c {
    LCSlider *v = [[LCSlider alloc] initWithFrame:f];
    v.radius = f.size.width / 2;
    v.useGlass = LCCPrefBool(@"glass", YES) && LCCPrefBool(@"glassTiles", YES);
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
    LCGelView *g = [self glass:f in:p radius:f.size.height / _s / 2];
    UIImageView *i = Icon(n, 24 * _s, UIColor.whiteColor);
    i.frame = [self x:13 y:13 w:40 h:40];
    [g addSubview:i];
    CGFloat w = f.size.width / _s - 68;
    [g addSubview:Text(t, [self x:62 y:sub ? 14 : 13 w:w h:sub ? 20 : 40], 14 * _s, 1)];
    if (sub) [g addSubview:Text(sub, [self x:62 y:34 w:w h:17], 12 * _s, 0.6)];
    if (action) OnTap(g, action);
}
- (BOOL)moduleOn:(NSString *)key def:(BOOL)def {
    id v = _modules[key];
    return [v isKindOfClass:[NSNumber class]] ? [v boolValue] : def;
}

#pragma mark - pages

- (void)pageGrid:(UIView *)p {
    __weak LCPanelController *me = self;
    LCGelView *net = [self glass:[self x:38 y:130 w:149 h:149] in:p radius:32];
    [self connectivity:[self x:13 y:13 w:54 h:54] in:net kind:0];
    [self toggle:[self x:81 y:13 w:54 h:54] in:net icon:@"dot.radiowaves.left.and.right" color:BLUE state:^BOOL{ return NO; } action:^{ [me open:@"com.apple.Preferences"]; }];
    [self connectivity:[self x:13 y:81 w:54 h:54] in:net kind:1];
    [self toggle:[self x:81 y:81 w:24 h:24] in:net icon:@"chart.bar.fill" color:GREEN state:^BOOL{ return YES; } action:^{ [me open:@"com.apple.Preferences"]; }];
    [self connectivity:[self x:111 y:81 w:24 h:24] in:net kind:2];
    [self toggle:[self x:81 y:111 w:24 h:24] in:net icon:@"personalhotspot" color:GREEN state:^BOOL{ return NO; } action:^{ [me open:@"com.apple.Preferences"]; }];
    [self toggle:[self x:111 y:111 w:24 h:24] in:net icon:@"network" color:BLUE state:^BOOL{ return NO; } action:^{ [me open:@"com.apple.Preferences"]; }];

    LCGelView *media = [self glass:[self x:203 y:130 w:149 h:149] in:p radius:32];
    UIView *art = [[UIView alloc] initWithFrame:[self x:13 y:13 w:52 h:52]];
    art.backgroundColor = DIM; art.layer.cornerRadius = 12 * _s;
    [media addSubview:art];
    _npTitleMini = Text(@"Không có nhạc", [self x:16 y:76 w:120 h:20], 13 * _s, 1);
    [media addSubview:_npTitleMini];
    [self transport:media y:100 spread:41 size:17];

    LCGelView *torch = [self tileGlass:[self x:38 y:295 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"flashlight.off.fill" in:torch size:28 color:UIColor.whiteColor];
    OnTap(torch, ^{
        AVCaptureDevice *d = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
        if (d.hasTorch && [d lockForConfiguration:nil]) {
            d.torchMode = d.torchMode == AVCaptureTorchModeOn ? AVCaptureTorchModeOff : AVCaptureTorchModeOn;
            [d unlockForConfiguration];
        }
    });
    LCGelView *shazam = [self tileGlass:[self x:120.5 y:295 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"waveform" in:shazam size:28 color:UIColor.whiteColor];
    OnTap(shazam, ^{ [me open:@"com.apple.musics"]; });
    LCGelView *lpm = [self tileGlass:[self x:38 y:377.5 w:66.5 h:66.5] in:p radius:33.25];
    [self icon:@"battery.25" in:lpm size:25 color:UIColor.whiteColor];
    OnTap(lpm, ^{
        id saver = Shared(@"_CDBatterySaver", @"batterySaver");
        SEL s = NSSelectorFromString(@"setPowerMode:error:");
        if ([saver respondsToSelector:s]) ((BOOL (*)(id, SEL, NSInteger, NSError **))objc_msgSend)(saver, s, NSProcessInfo.processInfo.lowPowerModeEnabled ? 0 : 1, NULL);
    });
    if ([self moduleOn:@"calc" def:YES]) {
        LCGelView *calc = [self tileGlass:[self x:120.5 y:377.5 w:66.5 h:66.5] in:p radius:33.25];
        [self icon:@"plus.forwardslash.minus" in:calc size:28 color:UIColor.whiteColor];
        OnTap(calc, ^{ [me open:@"com.apple.calculator"]; });
    }

    LCSlider *light = [self slider:[self x:203 y:295 w:66.5 h:149] in:p icon:@"sun.max.fill" color:UIColor.systemYellowColor];
    light.value = UIScreen.mainScreen.brightness;
    light.changed = ^(CGFloat v) { UIScreen.mainScreen.brightness = v; };
    LCSlider *vol = [self slider:[self x:285.5 y:295 w:66.5 h:149] in:p icon:@"speaker.wave.2.fill" color:UIColor.systemTealColor];
    id av = Shared(@"AVSystemController", @"sharedAVSystemController");
    SEL get = NSSelectorFromString(@"getVolume:forCategory:"), set = NSSelectorFromString(@"setVolumeTo:forCategory:");
    float current = 0.5;
    if ([av respondsToSelector:get]) ((BOOL (*)(id, SEL, float *, id))objc_msgSend)(av, get, &current, @"Audio/Video");
    vol.value = current;
    vol.changed = ^(CGFloat v) {
        if ([av respondsToSelector:set]) ((BOOL (*)(id, SEL, float, id))objc_msgSend)(av, set, (float)v, @"Audio/Video");
    };

    if ([self moduleOn:@"focus" def:YES])
        [self pill:[self x:38 y:460 w:149 h:66.5] in:p icon:@"moon.fill" title:@"Tập trung" sub:nil action:^{ [me open:@"com.apple.Preferences"]; }];
    id lock = Shared(@"SBOrientationLockManager", @"sharedInstance");
    if ([self moduleOn:@"rotation" def:YES])
        [self pill:[self x:[self moduleOn:@"focus" def:YES] ? 203 : 38 y:460 w:149 h:66.5] in:p icon:@"lock.rotation.open" title:@"Khóa xoay" sub:Flag(lock, @"isUserLocked") ? @"Đã khóa" : @"Đã mở" action:^{
            Obj(lock, Flag(lock, @"isUserLocked") ? @"unlock" : @"lock");
            [me reloadPanel];
        }];
    if ([self moduleOn:@"recording" def:YES])
        [self pill:[self x:38 y:542.5 w:149 h:66.5] in:p icon:@"record.circle" title:@"Ghi\nmàn hình" sub:nil action:nil];
    if ([self moduleOn:@"dark" def:YES]) {
        LCGelView *dark = [self tileGlass:[self x:203 y:542.5 w:66.5 h:66.5] in:p radius:33.25];
        [self icon:@"circle.lefthalf.filled" in:dark size:30 color:UIColor.whiteColor];
        OnTap(dark, ^{
            id mode = [NSClassFromString(@"UISUserInterfaceStyleMode") new];
            @try { [mode setValue:[[mode valueForKey:@"modeValue"] integerValue] == 2 ? @1 : @2 forKey:@"modeValue"]; } @catch (__unused NSException *e) {}
        });
    }
}
- (void)pageMedia:(UIView *)p {
    LCGelView *card = [self glass:[self x:38 y:171 w:314 h:561] in:p radius:40];
    UIView *art = [[UIView alloc] initWithFrame:[self x:24 y:24 w:266 h:266]];
    art.backgroundColor = DIM; art.layer.cornerRadius = 14 * _s;
    [card addSubview:art];
    _npTitleBig = Text(@"Không có nhạc", [self x:24 y:310 w:240 h:22], 15 * _s, 1);
    [card addSubview:_npTitleBig];
    _npArtistBig = Text(@"", [self x:24 y:334 w:240 h:18], 12 * _s, 0.6);
    [card addSubview:_npArtistBig];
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
        LCGelView *g = [self glass:[self x:x y:y w:149 h:149] in:p radius:36];
        [g addSubview:Text(titles[i], [self x:18 y:108 w:125 h:20], 14 * _s, 1)];
        CGRect c = [self x:x + 13 y:y + 13 w:40 h:40];
        if (i == 0) [self connectivity:c in:p kind:1];
        else if (i == 3) [self connectivity:c in:p kind:2];
        else { __weak LCPanelController *me = self; [self toggle:c in:p icon:icons[i] color:i == 2 ? GREEN : BLUE state:^BOOL{ return i == 2; } action:^{ [me open:@"com.apple.Preferences"]; }]; }
    }
    __weak LCPanelController *me = self;
    [self pill:[self x:38 y:542.5 w:314 h:66.5] in:p icon:@"personalhotspot" title:@"Điểm truy cập" sub:@"Cài đặt" action:^{ [me open:@"com.apple.Preferences"]; }];
    [self pill:[self x:38 y:624.5 w:314 h:66.5] in:p icon:@"network" title:@"VPN" sub:@"Cài đặt" action:^{ [me open:@"com.apple.Preferences"]; }];
}

#pragma mark - top buttons (plus / power / privacy)

- (UIButton *)topButton:(NSString *)icon in:(UIView *)p at:(CGPoint)pt action:(void (^)(void))action {
    CGFloat sz = 36 * _s;
    UIButton *b = [[UIButton alloc] initWithFrame:CGRectMake(pt.x, pt.y, sz, sz)];
    b.layer.cornerRadius = sz / 2;
    b.backgroundColor = DIM;
    [b setImage:Icon(icon, 18 * _s, UIColor.whiteColor).image forState:UIControlStateNormal];
    OnTap(b, action);
    [p addSubview:b];
    return b;
}
- (void)showGallery {
    __weak LCPanelController *me = self;
    UIView *sheet = [[UIView alloc] initWithFrame:self.view.bounds];
    sheet.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
    UIView *card = [[LCGelView alloc] initWithFrame:[self x:38 y:180 w:314 h:430]];
    ((LCGelView *)card).radius = 28 * _s;
    [sheet addSubview:card];
    [card addSubview:Text(@"Thêm nút", [self x:24 y:20 w:200 h:24], 17 * _s, 1)];
    UIButton *done = [UIButton buttonWithType:UIButtonTypeSystem];
    done.frame = [self x:238 y:16 w:52 h:32];
    [done setTitle:@"Xong" forState:UIControlStateNormal];
    OnTap(done, ^{ [sheet removeFromSuperview]; });
    [card addSubview:done];
    NSArray *items = @[@[@"focus", @"Tập trung"], @[@"calc", @"Máy tính"], @[@"dark", @"Chế độ tối"], @[@"recording", @"Ghi màn hình"], @[@"rotation", @"Khóa xoay"]];
    CGFloat y = 64;
    for (NSArray *it in items) {
        NSString *key = it[0];
        UISwitch *sw = [[UISwitch alloc] initWithFrame:[self x:242 y:y w:52 h:32]];
        sw.on = [self moduleOn:key def:YES];
        sw.tag = [items indexOfObject:it];
        [sw addAction:[UIAction actionWithHandler:^(__unused UIAction *a) {
            LCPanelController *strongMe = me; if (!strongMe) return;
            NSMutableDictionary *m = [[NSMutableDictionary alloc] initWithDictionary:strongMe->_modules ?: @{}];
            m[key] = @(sw.on);
            strongMe->_modules = m;
            [[NSFileManager defaultManager] createDirectoryAtPath:[LCCConfigPath stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];
            [@{@"modules": m} writeToFile:LCCConfigPath atomically:YES];
            [strongMe reloadPanel];
        }] forControlEvents:UIControlEventValueChanged];
        [card addSubview:Text(it[1], [self x:24 y:y + 4 w:200 h:22], 15 * _s, 1)];
        [card addSubview:sw];
        y += 52;
    }
    [self.view addSubview:sheet];
}
- (void)showPowerMenu {
    Class sbui = objc_getClass("SBUIController");
    id shared = sbui ? Obj(sbui, @"sharedInstance") : nil;
    SEL s = NSSelectorFromString(@"presentPowerDownTransientOverlay");
    if ([shared respondsToSelector:s]) { ((void (*)(id, SEL))objc_msgSend)(shared, s); return; }
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"CC27" message:@"Không mở được menu nguồn." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

#pragma mark - reload / lifecycle

- (void)reloadPanel {
    for (UIView *v in [self.view.subviews copy]) [v removeFromSuperview];
    _npTitleMini = _npTitleBig = _npArtistBig = nil;
    NSDictionary *cfg = [NSDictionary dictionaryWithContentsOfFile:LCCConfigPath];
    _modules = [cfg[@"modules"] isKindOfClass:[NSDictionary class]] ? cfg[@"modules"] : @{};
    CGSize size = self.view.bounds.size;
    _s = size.width / 390.0;
    CGFloat statusY = LCCPrefDouble(@"statusY", 0);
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
    [self.view addSubview:Text(carrier, [self x:72 y:80 + statusY w:170 h:20], 15 * _s, 1)];
    UIImageView *signal = Icon(@"cellularbars", 14 * _s, UIColor.whiteColor);
    signal.frame = [self x:44 y:80 + statusY w:24 h:20];
    [self.view addSubview:signal];
    UILabel *battery = Text([NSString stringWithFormat:@"%.0f %%", MAX(0, UIDevice.currentDevice.batteryLevel) * 100], [self x:250 y:80 + statusY w:60 h:20], 15 * _s, 1);
    battery.textAlignment = NSTextAlignmentRight;
    [self.view addSubview:battery];
    UIImageView *cell = Icon(@"battery.75", 18 * _s, UIColor.whiteColor);
    cell.frame = [self x:314 y:80 + statusY w:32 h:20];
    [self.view addSubview:cell];
    UIImageView *wifi = Icon(@"wifi", 14 * _s, UIColor.whiteColor);
    wifi.frame = [self x:141 y:80 + statusY w:20 h:20];
    [self.view addSubview:wifi];

    __weak LCPanelController *me = self;
    CGFloat baseY = (19 + statusY) * _s;
    [self topButton:@"plus" in:self.view at:CGPointMake((236 + LCCPrefDouble(@"plusX", 0)) * _s, baseY + LCCPrefDouble(@"plusY", 0) * _s) action:^{ [me showGallery]; }];
    if (!LCCPrefBool(@"privacyHidden", NO)) {
        _privacyPill = [[UIView alloc] initWithFrame:[self x:120 y:108 + statusY w:150 h:34]];
        _privacyPill.backgroundColor = DIM; _privacyPill.layer.cornerRadius = 17 * _s; _privacyPill.hidden = YES;
        [_privacyPill addSubview:Text(@"Quyền riêng tư", [self x:38 y:7 w:110 h:20], 13 * _s, 1)];
        UIImageView *sh = Icon(@"hand.raised.fill", 16 * _s, UIColor.whiteColor);
        sh.frame = [self x:12 y:8 w:20 h:20];
        [_privacyPill addSubview:sh];
        [self.view addSubview:_privacyPill];
        [self topButton:@"hand.raised.fill" in:self.view at:CGPointMake((283 + LCCPrefDouble(@"privacyX", 0)) * _s, baseY + LCCPrefDouble(@"privacyY", 0) * _s) action:^{ LCPanelController *s2 = me; if (s2) s2->_privacyPill.hidden = !s2->_privacyPill.hidden; }];
    }
    [self topButton:@"power" in:self.view at:CGPointMake((330 + LCCPrefDouble(@"powerX", 0)) * _s, baseY + LCCPrefDouble(@"powerY", 0) * _s) action:^{ [me showPowerMenu]; }];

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
    [self refreshNowPlaying];
}
- (void)refreshNowPlaying {
    __weak LCPanelController *me = self;
    NowPlayingInfo(^(CFDictionaryRef info) {
        if (!info) return;
        NSDictionary *d = (__bridge NSDictionary *)info;
        NSString *title = d[@"kMRMediaRemoteNowPlayingInfoTitle"];
        NSString *artist = d[@"kMRMediaRemoteNowPlayingInfoArtist"];
        LCPanelController *s3 = me;
        if (s3 && [title isKindOfClass:[NSString class]] && title.length) {
            s3->_npTitleMini.text = title;
            s3->_npTitleBig.text = title;
            s3->_npArtistBig.text = [artist isKindOfClass:[NSString class]] ? artist : @"";
        }
    });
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
- (void)animateInMorph {
    if (!LCCPrefBool(@"menuMorph", YES)) return;
    long style = LCCMorphStyle();
    CGFloat b = LCCPrefDouble(@"bounce", 0.5);
    UIView *v = self.view;
    if (LCCPrefBool(@"anchor", NO)) {
        // Mo bang tu nut "+" (anchor point dat tai vi tri nut plus)
        CGPoint plus = CGPointMake((254 + LCCPrefDouble(@"plusX", 0)) * _s, (37 + LCCPrefDouble(@"plusY", 0)) * _s);
        v.layer.anchorPoint = CGPointMake(plus.x / MAX(1, v.bounds.size.width), plus.y / MAX(1, v.bounds.size.height));
        v.frame = CGRectMake(0, 0, v.bounds.size.width, v.bounds.size.height);
    }
    if (style == 1) { // Simple
        v.alpha = 0;
        [UIView animateWithDuration:0.25 animations:^{ v.alpha = 1; }];
        return;
    }
    v.transform = CGAffineTransformMakeScale(0.92, 0.92);
    v.alpha = 0;
    [UIView animateWithDuration:0.55 / MIN(MAX(LCCPrefDouble(@"rate", 1.0), 0.2), 3.0) delay:0 usingSpringWithDamping:0.72 - 0.25 * (1 - b) initialSpringVelocity:0.6 options:UIViewAnimationOptionCurveEaseOut animations:^{
        v.transform = CGAffineTransformIdentity;
        v.alpha = 1;
    } completion:nil];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadPanel];
    [self animateInMorph];
    [[LCTiltMotion shared] start];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [[LCTiltMotion shared] stop];
}
@end
