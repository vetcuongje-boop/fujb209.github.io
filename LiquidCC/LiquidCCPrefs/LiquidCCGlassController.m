#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import "LiquidCCPrefsHelpers.h"

static UIImageView *IconImage(NSString *name, CGFloat size);

@interface LiquidCCGlassController : UIViewController <UIScrollViewDelegate>
@end

@implementation LiquidCCGlassController {
    UIScrollView *_scroll;
    CALayer *_searchBackdrop, *_searchTint, *_listBackdrop;
    UIView *_searchPill, *_listBtn;
    UISlider *_levelSlider;
}

- (UIImage *)photo:(NSString *)name {
    NSBundle *b = [NSBundle bundleForClass:[self class]];
    NSString *p = [b pathForResource:name ofType:@"jpg"];
    return p ? [UIImage imageWithContentsOfFile:p] : nil;
}
- (UILabel *)label:(NSString *)t size:(CGFloat)size weight:(UIFontWeight)w color:(UIColor *)c {
    UILabel *l = [UILabel new];
    l.text = t; l.numberOfLines = 0;
    l.font = [UIFont systemFontOfSize:size weight:w];
    l.textColor = c;
    return l;
}
- (CGFloat)clarityForSlider:(CGFloat)v { return 0.9 - 0.65 * v; }
- (void)applyGlassPreview {
    CGFloat k = [self clarityForSlider:_levelSlider.value];
    Class fc = NSClassFromString(@"CAFilter");
    SEL fs = NSSelectorFromString(@"filterWithType:");
    NSMutableArray *filters = [NSMutableArray array];
    for (NSArray *spec in @[@[@"gaussianBlur", @"inputRadius", @(45 - 30 * k)], @[@"colorSaturate", @"inputAmount", @(1.2 + k)]]) {
        id f = nil;
        @try {
            if ([fc respondsToSelector:fs]) {
                f = ((id (*)(id, SEL, id))objc_msgSend)(fc, fs, spec[0]);
                [f setValue:spec[2] forKey:spec[1]];
            }
        } @catch (__unused NSException *e) {}
        if (f) [filters addObject:f];
    }
    _searchBackdrop.filters = filters;
    _listBackdrop.filters = filters;
    _searchTint.backgroundColor = [UIColor colorWithWhite:0.15 alpha:0.55 - 0.43 * k].CGColor;
}
- (void)levelChanged {
    [self applyGlassPreview];
}
- (void)levelEnded {
    CGFloat v = _levelSlider.value;
    NSString *val = v < 0.34 ? @"lvClear" : (v > 0.66 ? @"lvTint" : @"lvMid");
    CGFloat snapped = v < 0.34 ? 0 : (v > 0.66 ? 1 : 0.5);
    _levelSlider.value = snapped;
    [self applyGlassPreview];
    LCPSetPref(@"glassLevel", val);
}
- (CALayer *)makeBackdrop {
    Class bc = NSClassFromString(@"CABackdropLayer");
    return bc ? [bc layer] : [CALayer layer];
}
- (void)goBack { [self.navigationController popViewControllerAnimated:YES]; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    LCPApplyBackButton(self, @selector(goBack), self);

    CGFloat W = self.view.bounds.size.width;
    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:_scroll];
    CGFloat y = 14;

    // The hero: mock iOS 27 glass search over Ha Long Bay nhu anh goc
    UIView *heroCard = [[UIView alloc] initWithFrame:CGRectMake(16, y, W - 32, 300)];
    heroCard.layer.cornerRadius = 28;
    heroCard.clipsToBounds = YES;
    UIImageView *hero = [[UIImageView alloc] initWithFrame:heroCard.bounds];
    hero.contentMode = UIViewContentModeScaleAspectFill;
    hero.image = [self photo:@"xem_halong"];
    [heroCard addSubview:hero];

    // Nut list tron kinh + thanh tim kiem kinh o duoi day anh
    _listBtn = [[UIView alloc] initWithFrame:CGRectMake(14, 300 - 56 - 14, 42, 42)];
    _listBtn.layer.cornerRadius = 21;
    _listBtn.layer.masksToBounds = YES;
    _listBackdrop = [self makeBackdrop];
    _listBackdrop.frame = _listBtn.bounds;
    [_listBtn.layer addSublayer:_listBackdrop];
    UIView *listTint = [[UIView alloc] initWithFrame:_listBtn.bounds];
    listTint.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.35];
    listTint.layer.cornerRadius = 21;
    [_listBtn addSubview:listTint];
    UIImageView *listIcon = IconImage(@"line.3.horizontal.decrease", 17);
    listIcon.frame = CGRectMake(11, 11, 20, 20);
    [_listBtn addSubview:listIcon];
    [heroCard addSubview:_listBtn];

    _searchPill = [[UIView alloc] initWithFrame:CGRectMake(66, 300 - 56 - 14, W - 32 - 66 - 14, 42)];
    _searchPill.layer.cornerRadius = 21;
    _searchPill.layer.masksToBounds = YES;
    _searchBackdrop = [self makeBackdrop];
    _searchBackdrop.frame = _searchPill.bounds;
    [_searchPill.layer addSublayer:_searchBackdrop];
    _searchTint = [CALayer layer];
    _searchTint.frame = _searchPill.bounds;
    _searchTint.backgroundColor = [UIColor colorWithWhite:0.15 alpha:0.3].CGColor;
    [_searchPill.layer addSublayer:_searchTint];
    _searchPill.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
    _searchPill.layer.borderWidth = 0.5;
    UIImageView *mag = IconImage(@"magnifyingglass", 15);
    mag.frame = CGRectMake(16, 13, 17, 17);
    [_searchPill addSubview:mag];
    UILabel *ph = [self label:LCLoc(@"search") size:16 weight:UIFontWeightRegular color:[UIColor colorWithWhite:1 alpha:0.75]];
    ph.frame = CGRectMake(42, 10, 140, 22);
    [_searchPill addSubview:ph];
    [heroCard addSubview:_searchPill];

    [_scroll addSubview:heroCard];
    y += 306;

    // Title lon chong len day anh hero nhu trong anh goc
    UILabel *welcome = [self label:LCLoc(@"welcomeTo") size:15 weight:UIFontWeightSemibold color:UIColor.labelColor];
    welcome.frame = CGRectMake(20, y - 18, W - 40, 20);
    [_scroll addSubview:welcome];
    UILabel *place = [self label:LCLoc(@"halong") size:32 weight:UIFontWeightBold color:UIColor.labelColor];
    place.frame = CGRectMake(20, y + 4, W - 40, 40);
    [_scroll addSubview:place];
    UILabel *region = [self label:LCLoc(@"quangninh") size:15 weight:UIFontWeightMedium color:UIColor.secondaryLabelColor];
    region.frame = CGRectMake(20, y + 48, W - 40, 20);
    [_scroll addSubview:region];
    y += 74;

    // Slider muc kinh (pill) keo de doi preview truc tiep tren thanh tim kiem
    UIView *sliderPill = [[UIView alloc] initWithFrame:CGRectMake(16, y, W - 32, 56)];
    sliderPill.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    sliderPill.layer.cornerRadius = 28;
    UIImageView *iconL = IconImage(@"square.on.square", 20);
    iconL.frame = CGRectMake(16, 18, 20, 20);
    iconL.tintColor = UIColor.secondaryLabelColor;
    [sliderPill addSubview:iconL];
    UIImageView *iconR = IconImage(@"circle.circle", 20);
    iconR.frame = CGRectMake(W - 32 - 36, 18, 20, 20);
    iconR.tintColor = UIColor.secondaryLabelColor;
    [sliderPill addSubview:iconR];
    _levelSlider = [[UISlider alloc] initWithFrame:CGRectMake(48, 12, W - 32 - 48 - 48, 32)];
    _levelSlider.minimumValue = 0; _levelSlider.maximumValue = 1;
    NSString *lv = [LCPGetPref(@"glassLevel") isKindOfClass:[NSString class]] ? LCPGetPref(@"glassLevel") : @"lvMid";
    _levelSlider.value = [lv isEqualToString:@"lvClear"] ? 0 : ([lv isEqualToString:@"lvTint"] ? 1 : 0.5);
    _levelSlider.minimumTrackTintColor = [UIColor colorWithWhite:0.35 alpha:1];
    _levelSlider.maximumTrackTintColor = [UIColor colorWithWhite:0.35 alpha:1];
    [_levelSlider addTarget:self action:@selector(levelChanged) forControlEvents:UIControlEventValueChanged];
    [_levelSlider addTarget:self action:@selector(levelEnded) forControlEvents:UIControlEventEditingDidEnd];
    [sliderPill addSubview:_levelSlider];
    [_scroll addSubview:sliderPill];
    y += 66;

    UILabel *desc = [self label:LCLoc(@"glassDesc") size:14 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
    desc.frame = CGRectMake(20, y, W - 40, 48);
    [desc sizeToFit];
    desc.frame = CGRectMake(20, y, W - 40, desc.bounds.size.height);
    [_scroll addSubview:desc];
    y += desc.bounds.size.height + 26;

    UILabel *intro = [self label:LCLoc(@"glassIntro") size:14 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
    intro.frame = CGRectMake(20, y, W - 40, 40);
    [intro sizeToFit];
    intro.frame = CGRectMake(20, y, W - 40, intro.bounds.size.height);
    [_scroll addSubview:intro];
    y += intro.bounds.size.height + 24;

    NSArray *cards = @[
        @[@"xem_mucangchai", @"muCangChai", @"muCangChaiCap"],
        @[@"xem_bangioc", @"banGioc", @"banGiocCap"],
        @[@"xem_hoian", @"hoiAn", @"hoiAnCap"],
        @[@"xem_ga", @"jungleFowl", @"jungleFowlCap"],
    ];
    for (NSArray *c in cards) {
        UIImageView *img = [[UIImageView alloc] initWithFrame:CGRectMake(16, y, W - 32, 190)];
        img.contentMode = UIViewContentModeScaleAspectFill;
        img.clipsToBounds = YES;
        img.layer.cornerRadius = 20;
        img.image = [self photo:c[0]];
        [_scroll addSubview:img];
        y += 202;
        UILabel *t = [self label:LCLoc(c[1]) size:19 weight:UIFontWeightBold color:UIColor.labelColor];
        t.frame = CGRectMake(20, y, W - 40, 26);
        [t sizeToFit];
        [_scroll addSubview:t];
        y += t.bounds.size.height + 4;
        if ([LCLoc(c[2]) length]) {
            UILabel *cap = [self label:LCLoc(c[2]) size:14 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
            cap.frame = CGRectMake(20, y, W - 40, 44);
            [cap sizeToFit];
            [_scroll addSubview:cap];
            y += cap.bounds.size.height + 18;
        } else y += 18;
    }
    UILabel *inspired = [self label:LCLoc(@"inspiredBy") size:13 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
    inspired.textAlignment = NSTextAlignmentCenter;
    inspired.frame = CGRectMake(0, y, W, 20);
    [_scroll addSubview:inspired];
    y += 32;
    _scroll.contentSize = CGSizeMake(W, y);
    [self applyGlassPreview];
}

static UIImageView *IconImage(NSString *name, CGFloat size);
static UIImageView *IconImage(NSString *name, CGFloat size) {
    UIImage *im = [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightSemibold]];
    UIImageView *v = [[UIImageView alloc] initWithImage:im];
    v.tintColor = UIColor.whiteColor;
    v.contentMode = UIViewContentModeScaleAspectFit;
    return v;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.title = @"Liquid Glass";
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (_searchPill) {
        _searchBackdrop.frame = _searchTint.frame = _searchPill.bounds;
        if (_listBackdrop) _listBackdrop.frame = _listBtn.bounds;
    }
}

@end
