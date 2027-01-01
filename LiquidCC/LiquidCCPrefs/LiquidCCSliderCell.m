#import "LiquidCCSliderCell.h"
#import "LiquidCCPrefsHelpers.h"

// Slider tron day du chieu ngang trong pill mau dam nhu anh setting goc
@implementation LiquidCCSliderCell {
    UISlider *_slider;
    UILabel *_valueLabel;
    NSString *_key;
    BOOL _showValue;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if ((self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) {
        self.backgroundColor = UIColor.clearColor;
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        UIView *pill = [[UIView alloc] init];
        pill.backgroundColor = [UIColor colorWithWhite:0.11 alpha:1];
        if (@available(iOS 13.0, *)) pill.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
        pill.layer.cornerRadius = 26;
        pill.tag = 777;
        [self.contentView addSubview:pill];

        _slider = [[UISlider alloc] init];
        _slider.minimumTrackTintColor = [UIColor systemBlueColor];
        _slider.maximumTrackTintColor = [UIColor colorWithWhite:0.35 alpha:1];
        // Num tron trang dai nhu trong anh
        CGSize thumbSize = CGSizeMake(30, 20);
        UIGraphicsBeginImageContextWithOptions(thumbSize, NO, 0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        [[UIColor whiteColor] setFill];
        CGContextAddPath(ctx, CGPathCreateWithRoundedRect(CGRectMake(0, 0, thumbSize.width, thumbSize.height), 10, 10, NULL));
        CGContextFillPath(ctx);
        UIImage *thumb = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        [_slider setThumbImage:thumb forState:UIControlStateNormal];
        [_slider addTarget:self action:@selector(changed) forControlEvents:UIControlEventValueChanged];
        _slider.tag = 778;
        [self.contentView addSubview:_slider];

        _valueLabel = [[UILabel alloc] init];
        _valueLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        _valueLabel.textColor = [UIColor secondaryLabelColor];
        _valueLabel.textAlignment = NSTextAlignmentRight;
        _valueLabel.tag = 779;
        [self.contentView addSubview:_valueLabel];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    UIView *pill = [self.contentView viewWithTag:777];
    pill.frame = CGRectMake(10, 3, self.bounds.size.width - 20, self.bounds.size.height - 6);
    CGFloat inset = 18;
    CGFloat right = pill.bounds.size.width - inset;
    if (_showValue) {
        _valueLabel.frame = CGRectMake(pill.frame.origin.x + right - 52, 14, 44, 24);
        right -= 88;
    } else {
        _valueLabel.frame = CGRectZero;
    }
    _slider.frame = CGRectMake(pill.frame.origin.x + inset, (self.bounds.size.height - 30) / 2, right - inset, 30);
}
- (void)configureWithSpecifier:(PSSpecifier *)specifier {
    _key = [specifier propertyForKey:PSKeyNameKey];
    double minV = [[specifier propertyForKey:PSControlMinimumKey] doubleValue];
    double maxV = [[specifier propertyForKey:PSControlMaximumKey] doubleValue];
    _slider.minimumValue = minV;
    _slider.maximumValue = maxV;
    id v = LCPGetPref(_key);
    double val = [v isKindOfClass:[NSNumber class]] ? [v doubleValue] : [[specifier propertyForKey:PSDefaultValueKey] doubleValue];
    _slider.value = val;
    _showValue = [[specifier propertyForKey:PSSliderShowValueKey] boolValue];
    _valueLabel.hidden = !_showValue;
    _valueLabel.text = _showValue ? [NSString stringWithFormat:@"%.2f", val] : nil;
    [self setNeedsLayout];
}
- (void)changed {
    if (_showValue) _valueLabel.text = [NSString stringWithFormat:@"%.2f", _slider.value];
    LCPSetPref(_key, @(_slider.value));
}
@end
