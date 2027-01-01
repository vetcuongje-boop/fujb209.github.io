#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <spawn.h>
#import "LiquidCCPrefsHelpers.h"
#import "LiquidCCSliderCell.h"

extern char **environ;

@interface LiquidCCRootListController : PSListController
@end
@interface LiquidCCGlassController : UIViewController
@end
@interface LiquidCCMoreListController : PSListController
@end
@interface LiquidCCPlaceController : PSListController
@end

@implementation LiquidCCRootListController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"CC27";
    UIButton *respringBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [respringBtn setTitle:LCLoc(@"respring") forState:UIControlStateNormal];
    respringBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    respringBtn.tintColor = UIColor.whiteColor;
    respringBtn.backgroundColor = [UIColor colorWithWhite:0.16 alpha:0.92];
    respringBtn.layer.cornerRadius = 18;
    respringBtn.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.14].CGColor;
    respringBtn.layer.borderWidth = 0.5;
    UIButtonConfiguration *cfg = [UIButtonConfiguration plainButtonConfiguration];
    cfg.contentInsets = NSDirectionalEdgeInsetsMake(6, 14, 6, 14);
    cfg.baseForegroundColor = UIColor.whiteColor;
    respringBtn.configuration = cfg;
    respringBtn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [respringBtn addTarget:self action:@selector(lc_askRespring) forControlEvents:UIControlEventTouchUpInside];
    [respringBtn sizeToFit];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:respringBtn];
}
- (void)viewWillAppear:(BOOL)animated {
    _specifiers = nil;
    [super viewWillAppear:animated];
}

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

        [specs addObject:LCPGroupFooter([PSSpecifier emptyGroupSpecifier], LCLoc(@"enableNote"))];
        [specs addObject:LCPSwitch(self, @"enabled", LCLoc(@"enable"), YES)];

        [specs addObject:LCPGroup(LCLoc(@"effects"))];
        [specs addObject:LCPSwitch(self, @"menuMorph", LCLoc(@"waterDrop"), YES)];
        [specs addObject:LCPSwitch(self, @"pressGel", LCLoc(@"pressGel"), YES)];

        [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"effectStyle")), LCLoc(@"styleNote"))];
        [specs addObject:LCPChips(self, @"morphStyle",
            @[LCLoc(@"simple"), LCLoc(@"liquid"), LCLoc(@"liquidRefraction")],
            @[@1, @2, @3], @2)];

        [specs addObject:LCPGroup(LCLoc(@"effectSpeed"))];
        [specs addObject:LCPPillSlider(self, @"rate", 0.2, 2.0, 1.0, YES)];

        [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"bounce")), LCLoc(@"bounceNote"))];
        [specs addObject:LCPPillSlider(self, @"bounce", 0, 1, 0.5, NO)];

        [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"liquidGlass")), LCLoc(@"glassNote"))];
        PSSpecifier *transparency = LCPLink(self, @"glass", LCLoc(@"transparency"), [LiquidCCGlassController class]);
        NSString *lv = [LCPGetPref(@"glassLevel") isKindOfClass:[NSString class]] ? LCPGetPref(@"glassLevel") : @"lvMid";
        [transparency setProperty:LCLoc(lv) forKey:@"value"];
        [specs addObject:transparency];
        [specs addObject:LCPSwitch(self, @"glass", LCLoc(@"glassSwitch"), YES)];
        [specs addObject:LCPSwitch(self, @"glassTiles", LCLoc(@"glassTiles"), YES)];
        [specs addObject:LCPSwitch(self, @"lens", LCLoc(@"lens"), YES)];
        [specs addObject:LCPSwitch(self, @"tiltRim", LCLoc(@"tiltRim"), NO)];

        [specs addObject:LCPGroup(LCLoc(@"panels"))];
        [specs addObject:LCPSwitch(self, @"anchor", LCLoc(@"anchor"), YES)];
        [specs addObject:LCPSwitch(self, @"compactMenu", LCLoc(@"compact"), NO)];
        [specs addObject:LCPSwitch(self, @"roundTiles", LCLoc(@"roundBtns"), NO)];

        [specs addObject:LCPGroupFooter(LCPGroup(nil), LCLoc(@"placeNote"))];
        [specs addObject:LCPLink(self, @"place", LCLoc(@"displayPos"), [LiquidCCPlaceController class])];

        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPLink(self, @"more", LCLoc(@"more"), [LiquidCCMoreListController class])];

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
- (void)lc_askRespring {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:LCLoc(@"respringAsk") message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:LCLoc(@"cancel") style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:LCLoc(@"respring") style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *act) {
        pid_t pid = 0;
        const char *args1[] = {"/usr/bin/sbreload", NULL};
        const char *args2[] = {"/usr/bin/killall", "SpringBoard", NULL};
        if (posix_spawn(&pid, "/usr/bin/sbreload", NULL, NULL, (char *const *)args1, environ) != 0 &&
            posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char *const *)args2, environ) != 0) {
            UIAlertController *fail = [UIAlertController alertControllerWithTitle:LCLoc(@"respring") message:LCLoc(@"respringFail") preferredStyle:UIAlertControllerStyleAlert];
            [fail addAction:[UIAlertAction actionWithTitle:LCLoc(@"close") style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:fail animated:YES completion:nil];
        }
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
