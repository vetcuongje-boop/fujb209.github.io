#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import "LiquidCCPrefsHelpers.h"

@interface LiquidCCGlassController : UIViewController <UIScrollViewDelegate>
@end

@implementation LiquidCCGlassController {
    UIScrollView *_scroll;
    CALayer *_previewBackdrop, *_previewTint;
    UIView *_previewGlass;
    CGFloat _previewK;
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
- (void)applyPreview {
    CGFloat k = _previewK;
    Class bc = NSClassFromString(@"CABackdropLayer");
    SEL fs = NSSelectorFromString(@"filterWithType:");
    NSMutableArray *filters = [NSMutableArray array];
    for (NSArray *spec in @[@[@"gaussianBlur", @"inputRadius", @(45 - 30 * k)], @[@"colorSaturate", @"inputAmount", @(1.2 + k)]]) {
        id f = bc ? nil : nil;
        @try {
            Class fc = NSClassFromString(@"CAFilter");
            if ([fc respondsToSelector:fs]) {
                f = ((id (*)(id, SEL, id))objc_msgSend)(fc, fs, spec[0]);
                [f setValue:spec[2] forKey:spec[1]];
            }
        } @catch (__unused NSException *e) {}
        if (f) [filters addObject:f];
    }
    _previewBackdrop.filters = filters;
    _previewTint.backgroundColor = [UIColor colorWithWhite:0.6 alpha:0.55 - 0.43 * k].CGColor;
}
- (void)switchChanged:(UISwitch *)sw {
    NSString *key = @[@"lens", @"tiltRim", @"glassTiles"][sw.tag];
    LCPSetPref(key, @(sw.on));
}
- (void)transparencyChanged:(UISegmentedControl *)seg {
    NSArray *vals = @[@"lvClear", @"lvMid", @"lvTint"];
    NSNumber *kv = @[@0.9, @0.6, @0.25][seg.selectedSegmentIndex]; _previewK = kv.doubleValue;
    [self applyPreview];
    LCPSetPref(@"glassLevel", vals[seg.selectedSegmentIndex]);
}
- (UIView *)switchRow:(NSString *)title key:(NSString *)key tag:(NSInteger)tag y:(CGFloat)y width:(CGFloat)W {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(16, y, W - 32, 52)];
    row.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    row.layer.cornerRadius = 14;
    UILabel *l = [self label:title size:16 weight:UIFontWeightRegular color:UIColor.labelColor];
    l.frame = CGRectMake(16, 14, W - 120, 24);
    [row addSubview:l];
    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(W - 32 - 16 - 51, 10, 51, 31)];
    sw.tag = tag;
    sw.on = LCPGetBool(key, tag == 0 || tag == 1);
    [sw addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { [self switchChanged:sw]; }] forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];
    return row;
}
- (void)goBack { [self.navigationController popViewControllerAnimated:YES]; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Glass Effect";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    UIBarButtonItem *back = [[UIBarButtonItem alloc] initWithTitle:@"Back" style:UIBarButtonItemStylePlain target:self action:@selector(goBack)];
    back.image = [UIImage systemImageNamed:@"chevron.left"];
    self.navigationItem.leftBarButtonItem = back;

    CGFloat W = self.view.bounds.size.width;
    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:_scroll];
    CGFloat y = 0;

    // Hero: Ha Long Bay
    UIImageView *hero = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, W, 340)];
    hero.contentMode = UIViewContentModeScaleAspectFill;
    hero.clipsToBounds = YES;
    hero.image = [self photo:@"xem_halong"];
    [_scroll addSubview:hero];
    CAGradientLayer *fade = [CAGradientLayer layer];
    fade.frame = CGRectMake(0, 200, W, 140);
    fade.colors = @[(id)[UIColor clearColor].CGColor, (id)[UIColor blackColor].CGColor];
    fade.opacity = 0.55;
    [hero.layer addSublayer:fade];
    UILabel *welcome = [self label:@"Welcome to" size:14 weight:UIFontWeightSemibold color:[UIColor colorWithWhite:1 alpha:0.85]];
    welcome.frame = CGRectMake(20, 236, W - 40, 20);
    [hero addSubview:welcome];
    UILabel *halong = [self label:@"Ha Long Bay" size:34 weight:UIFontWeightBold color:UIColor.whiteColor];
    halong.frame = CGRectMake(20, 258, W - 40, 42);
    [hero addSubview:halong];
    UILabel *quangninh = [self label:@"Quang Ninh, Vietnam" size:15 weight:UIFontWeightMedium color:[UIColor colorWithWhite:1 alpha:0.9]];
    quangninh.frame = CGRectMake(20, 302, W - 40, 20);
    [hero addSubview:quangninh];
    y = 356;

    UILabel *intro = [self label:@"Scroll for a few of Vietnam's most beautiful places and watch the glass take on their colors." size:14 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
    intro.frame = CGRectMake(20, y, W - 40, 40);
    [intro sizeToFit];
    intro.frame = CGRectMake(20, y, W - 40, intro.bounds.size.height);
    [_scroll addSubview:intro];
    y += intro.bounds.size.height + 16;

    // Glass preview sample over a photo strip
    _previewK = 0.6;
    NSString *lv = [LCPGetPref(@"glassLevel") isKindOfClass:[NSString class]] ? LCPGetPref(@"glassLevel") : @"lvMid";
    _previewK = [lv isEqualToString:@"lvClear"] ? 0.9 : ([lv isEqualToString:@"lvTint"] ? 0.25 : 0.6);
    UIView *strip = [[UIView alloc] initWithFrame:CGRectMake(16, y, W - 32, 120)];
    strip.layer.cornerRadius = 20; strip.clipsToBounds = YES;
    UIImageView *stripImg = [[UIImageView alloc] initWithFrame:strip.bounds];
    stripImg.contentMode = UIViewContentModeScaleAspectFill;
    stripImg.image = [self photo:@"xem_mucangchai"];
    [strip addSubview:stripImg];
    _previewGlass = [[UIView alloc] initWithFrame:CGRectMake(20, 34, W - 72, 52)];
    _previewGlass.layer.cornerCurve = kCACornerCurveContinuous;
    _previewGlass.layer.cornerRadius = 26;
    _previewGlass.layer.masksToBounds = YES;
    Class bc = NSClassFromString(@"CABackdropLayer");
    _previewBackdrop = bc ? [bc layer] : [CALayer layer];
    _previewTint = [CALayer layer];
    [_previewGlass.layer addSublayer:_previewBackdrop];
    [_previewGlass.layer addSublayer:_previewTint];
    UILabel *sample = [self label:@"Liquid Glass" size:16 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    sample.frame = CGRectMake(20, 15, 160, 22);
    [_previewGlass addSubview:sample];
    [strip addSubview:_previewGlass];
    _previewBackdrop.frame = _previewTint.frame = _previewGlass.bounds;
    [_scroll addSubview:strip];
    y += 136;

    // Switch rows
    UIView *r0 = [self switchRow:@"Light Refraction" key:@"lens" tag:0 y:y width:W];
    [_scroll addSubview:r0]; y = CGRectGetMaxY(r0.frame) + 8;
    UIView *r1 = [self switchRow:@"Highlights Follow Tilt" key:@"tiltRim" tag:1 y:y width:W];
    [_scroll addSubview:r1]; y = CGRectGetMaxY(r1.frame) + 8;
    UIView *r2 = [self switchRow:@"Apply to All Buttons" key:@"glassTiles" tag:2 y:y width:W];
    [_scroll addSubview:r2]; y = CGRectGetMaxY(r2.frame) + 16;

    // Transparency segmented
    UILabel *tr = [self label:@"Transparency" size:16 weight:UIFontWeightRegular color:UIColor.labelColor];
    tr.frame = CGRectMake(32, y, 160, 24);
    [_scroll addSubview:tr];
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Clear", @"Default", @"Tinted"]];
    seg.frame = CGRectMake(16, y + 30, W - 32, 36);
    seg.selectedSegmentIndex = [lv isEqualToString:@"lvClear"] ? 0 : ([lv isEqualToString:@"lvTint"] ? 2 : 1);
    [seg addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { [self transparencyChanged:seg]; }] forControlEvents:UIControlEventValueChanged];
    [_scroll addSubview:seg];
    y += 82;

    // Photo cards
    NSArray *cards = @[
        @[@"xem_mucangchai", @"Mu Cang Chai", @"Rice terraces curl around the mountains like giant fingerprints, changing color with every season."],
        @[@"xem_bangioc", @"Ban Gioc Falls", @"The Quay Son river tumbles over tiers of rock, throwing white spray across the hills of Cao Bang."],
        @[@"xem_hoian", @"Hoi An Ancient Town", @"At nightfall, lanterns light up by the thousand and the old streets turn a warm red."],
        @[@"xem_ga", @"Jungle Fowl", @""],
    ];
    for (NSArray *c in cards) {
        UIImageView *img = [[UIImageView alloc] initWithFrame:CGRectMake(16, y, W - 32, 190)];
        img.contentMode = UIViewContentModeScaleAspectFill;
        img.clipsToBounds = YES;
        img.layer.cornerRadius = 20;
        img.image = [self photo:c[0]];
        [_scroll addSubview:img];
        y += 202;
        UILabel *t = [self label:c[1] size:19 weight:UIFontWeightBold color:UIColor.labelColor];
        t.frame = CGRectMake(20, y, W - 40, 26);
        [t sizeToFit];
        [_scroll addSubview:t];
        y += t.bounds.size.height + 4;
        if ([c[2] length]) {
            UILabel *cap = [self label:c[2] size:14 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
            cap.frame = CGRectMake(20, y, W - 40, 44);
            [cap sizeToFit];
            [_scroll addSubview:cap];
            y += cap.bounds.size.height + 18;
        } else y += 18;
    }
    UILabel *inspired = [self label:@"Inspired by ControlCenter18" size:13 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
    inspired.textAlignment = NSTextAlignmentCenter;
    inspired.frame = CGRectMake(0, y, W, 20);
    [_scroll addSubview:inspired];
    y += 28;
    UILabel *note = [self label:@"When Light Refraction is off, Liquid (Gl)ass must be installed to keep the glass effect." size:13 weight:UIFontWeightRegular color:UIColor.secondaryLabelColor];
    note.frame = CGRectMake(20, y, W - 40, 36);
    [note sizeToFit];
    [_scroll addSubview:note];
    y += note.bounds.size.height + 24;
    _scroll.contentSize = CGSizeMake(W, y);
    [self applyPreview];
    [self.view setNeedsLayout];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (_previewGlass) _previewBackdrop.frame = _previewTint.frame = _previewGlass.bounds;
}
@end
