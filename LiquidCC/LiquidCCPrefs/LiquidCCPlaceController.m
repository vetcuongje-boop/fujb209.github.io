#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import "LiquidCCPrefsHelpers.h"
#import "LiquidCCSliderCell.h"

@interface LiquidCCPlaceController : PSListController
@end

@implementation LiquidCCPlaceController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = LCLoc(@"displayPos");
    LCPApplyBackButton(self, @selector(lc_goBack), self);
}
- (void)lc_goBack { [self.navigationController popViewControllerAnimated:YES]; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    PSSpecifier *specifier = [self specifierAtIndexPath:indexPath];
    if ([[specifier propertyForKey:@"lcSlider"] boolValue]) {
        LiquidCCSliderCell *cell = [tableView dequeueReusableCellWithIdentifier:@"LiquidCCSliderCell"];
        if (!cell) cell = [[LiquidCCSliderCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"LiquidCCSliderCell"];
        [cell configureWithSpecifier:specifier];
        return cell;
    }
    return [super tableView:tableView cellForRowAtIndexPath:indexPath];
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];

        [specs addObject:LCPGroup(LCLoc(@"statusBar"))];
        [specs addObject:LCPPillSlider(self, @"statusY", -20, 60, 0, NO)];

        [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"controls")), LCLoc(@"controlsNote"))];
        [specs addObject:LCPPillSlider(self, @"gridY", -40, 80, 0, NO)];

        [specs addObject:LCPGroup(LCLoc(@"addButton"))];
        [specs addObject:LCPPillSlider(self, @"plusX", -60, 60, 0, NO)];
        [specs addObject:LCPPillSlider(self, @"plusY", -40, 40, 0, NO)];

        [specs addObject:LCPGroup(LCLoc(@"powerButton"))];
        [specs addObject:LCPPillSlider(self, @"powerX", -60, 60, 0, NO)];
        [specs addObject:LCPPillSlider(self, @"powerY", -40, 40, 0, NO)];

        [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"privacyButton")), LCLoc(@"privacyNote"))];
        [specs addObject:LCPSwitch(self, @"privacyHidden", LCLoc(@"privacyHidden"), NO)];
        [specs addObject:LCPPillSlider(self, @"privacyX", -60, 60, 0, NO)];
        [specs addObject:LCPPillSlider(self, @"privacyY", -40, 40, 0, NO)];

        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPButton(self, @"placeReset", LCLoc(@"resetPositions"), @selector(lc_resetPlaces))];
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
