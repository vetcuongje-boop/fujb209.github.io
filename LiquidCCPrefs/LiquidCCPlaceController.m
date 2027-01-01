#import <Preferences/PSListController.h>
#import <Preferences/PSViewController.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import "LiquidCCPrefsHelpers.h"

@interface LiquidCCPlaceController : PSListController
@end
@interface LiquidCCPage : PSViewController
@end

@implementation LiquidCCPlaceController

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];
        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPSlider(self, @"statusY", @"Status Bar", -20, 60, 0)];
        PSSpecifier *controls = LCPSlider(self, @"gridY", @"Controls", -40, 80, 0);
        [controls setProperty:@"Move all controls below the status bar up or down." forKey:@"footerText"];
        [specs addObject:controls];

        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPLink(self, @"plus", @"Add Button", [LiquidCCPage class])];
        [specs addObject:LCPLink(self, @"power", @"Power Button", [LiquidCCPage class])];
        [specs addObject:LCPLink(self, @"privacy", @"Privacy Button", [LiquidCCPage class])];
        PSSpecifier *hide = LCPSwitch(self, @"privacyHidden", @"Hide Privacy Button", NO);
        [hide setProperty:@"Hide the privacy button at the top of Control Center." forKey:@"footerText"];
        [specs addObject:hide];

        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPButton(self, @"placeReset", @"Reset Positions", @selector(lc_resetPlaces))];
        _specifiers = [specs copy];
    }
    return _specifiers;
}
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:PSKeyNameKey];
    id v = LCPGetPref(key);
    return v ?: [specifier propertyForKey:PSDefaultValueKey];
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    LCPSetPref([specifier propertyForKey:PSKeyNameKey], value);
}
- (void)lc_resetPlaces {
    for (NSString *k in @[@"statusY", @"gridY", @"plusX", @"plusY", @"powerX", @"powerY", @"privacyX", @"privacyY"])
        LCPSetPref(k, @0);
    _specifiers = nil;
    [self reloadSpecifiers];
}

@end

#pragma mark - LiquidCCPage: trinh chinh vi tri tung nut tren CC

@implementation LiquidCCPage {
    UIView *_stage;
    UIButton *_mock;
    UISlider *_sliderX, *_sliderY;
    NSString *_keyX, *_keyY;
    CGPoint _baseCenter;
    NSDictionary *_icons;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];
    NSString *which = @"plus";
    PSSpecifier *spec = (PSSpecifier *)self.specifier;
    if ([spec respondsToSelector:@selector(propertyForKey:)]) {
        id bk = [spec propertyForKey:@"buttonKey"];
        if ([bk isKindOfClass:[NSString class]]) which = bk;
    }
    _keyX = [which stringByAppendingString:@"X"];
    _keyY = [which stringByAppendingString:@"Y"];
    _icons = @{@"plus": @"plus", @"power": @"power", @"privacy": @"hand.raised.fill"};
    self.title = @{@"plus": @"Add Button", @"power": @"Power Button", @"privacy": @"Privacy Button"}[which] ?: @"Button";
    UIBarButtonItem *back = [[UIBarButtonItem alloc] initWithTitle:@"Back" style:UIBarButtonItemStylePlain target:self action:@selector(goBack)];
    back.image = [UIImage systemImageNamed:@"chevron.left"];
    self.navigationItem.leftBarButtonItem = back;

    CGFloat W = self.view.bounds.size.width;
    _stage = [[UIView alloc] initWithFrame:CGRectMake(16, 24, W - 32, 220)];
    _stage.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    _stage.layer.cornerRadius = 20;
    [self.view addSubview:_stage];
    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, W - 64, 20)];
    hint.text = @"Move the button, or use the arrows.";
    hint.font = [UIFont systemFontOfSize:13];
    hint.textColor = UIColor.secondaryLabelColor;
    [_stage addSubview:hint];

    _mock = [UIButton buttonWithType:UIButtonTypeSystem];
    _mock.frame = CGRectMake(0, 0, 52, 52);
    _mock.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    _mock.layer.cornerRadius = 26;
    [_mock setImage:[UIImage systemImageNamed:_icons[which] ?: @"plus"] forState:UIControlStateNormal];
    _mock.tintColor = UIColor.whiteColor;
    [_stage addSubview:_mock];
    _baseCenter = CGPointMake(W / 2 - 16, 150);

    NSArray *arrows = @[@[@"arrow.left", @"left"], @[@"arrow.right", @"right"], @[@"arrow.up", @"up"], @[@"arrow.down", @"down"]];
    CGFloat ax = 16;
    for (NSArray *a in arrows) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(ax, 190, 44, 36);
        [b setImage:[UIImage systemImageNamed:a[0]] forState:UIControlStateNormal];
        b.tag = [@[@"left", @"right", @"up", @"down"] indexOfObject:a[1]];
        [b addAction:[UIAction actionWithHandler:^(__unused UIAction *act) { [self nudge:b.tag]; }] forControlEvents:UIControlEventTouchUpInside];
        [_stage addSubview:b];
        ax += 52;
    }
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragged:)];
    [_mock addGestureRecognizer:pan];

    _sliderX = [self sliderAtY:266 min:-60 max:60 key:_keyX label:@"X"];
    _sliderY = [self sliderAtY:316 min:-40 max:40 key:_keyY label:@"Y"];
    [self updateMock];
}
- (UISlider *)sliderAtY:(CGFloat)y min:(CGFloat)minV max:(CGFloat)maxV key:(NSString *)key label:(NSString *)label {
    CGFloat W = self.view.bounds.size.width;
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(16, y, 24, 24)];
    l.text = label; l.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [self.view addSubview:l];
    UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(48, y - 2, W - 64, 30)];
    s.minimumValue = minV; s.maximumValue = maxV;
    id v = LCPGetPref(key);
    s.value = [v isKindOfClass:[NSNumber class]] ? [v floatValue] : 0;
    [s addAction:[UIAction actionWithHandler:^(__unused UIAction *a) { [self sliderChanged:s key:key]; }] forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:s];
    return s;
}
- (void)sliderChanged:(UISlider *)s key:(NSString *)key {
    LCPSetPref(key, @(lroundf(s.value)));
    [self updateMock];
}
- (void)nudge:(NSInteger)dir {
    CGFloat dx = (dir == 0 ? -5 : dir == 1 ? 5 : 0);
    CGFloat dy = (dir == 2 ? -5 : dir == 3 ? 5 : 0);
    _sliderX.value += dx; _sliderY.value += dy;
    LCPSetPref(_keyX, @(lroundf(_sliderX.value)));
    LCPSetPref(_keyY, @(lroundf(_sliderY.value)));
    [self updateMock];
}
- (void)dragged:(UIPanGestureRecognizer *)g {
    CGPoint t = [g translationInView:_stage];
    CGFloat nx = _sliderX.value + t.x, ny = _sliderY.value + t.y;
    _sliderX.value = MIN(MAX(nx, -60), 60);
    _sliderY.value = MIN(MAX(ny, -40), 40);
    [self updateMock];
    if (g.state == UIGestureRecognizerStateEnded) {
        LCPSetPref(_keyX, @(lroundf(_sliderX.value)));
        LCPSetPref(_keyY, @(lroundf(_sliderY.value)));
    }
    [g setTranslation:CGPointZero inView:_stage];
}
- (void)updateMock {
    _mock.center = CGPointMake(_baseCenter.x + _sliderX.value, _baseCenter.y + _sliderY.value);
}
- (void)goBack { [self.navigationController popViewControllerAnimated:YES]; }

@end
