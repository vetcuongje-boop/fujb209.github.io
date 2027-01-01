#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <spawn.h>
#import "LiquidCCPrefsHelpers.h"

@interface LiquidCCRootListController : PSListController
@end
@interface LiquidCCGlassController : UIViewController
@end
@interface LiquidCCMoreListController : PSListController
@end
@interface LiquidCCPlaceController : PSListController
@end

extern char **environ;

@implementation LiquidCCRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];

        // Enable Tweak
        [specs addObject:LCPGroupFooter([PSSpecifier emptyGroupSpecifier], @"Respring after turning this on or off.")];
        [specs addObject:LCPSwitch(self, @"enabled", @"Enable Tweak", YES)];

        // Effects
        [specs addObject:LCPGroup(@"Effects")];
        [specs addObject:LCPSwitch(self, @"menuMorph", @"Water Drop Panels", YES)];
        PSSpecifier *style = LCPSegmented(self, @"morphStyle", @"Effect Style", 1, 3, 3, 2);
        [specs addObject:style];
        LCPGroupFooter(style, nil);
        // footer cho hang Effect Style dat tren group ke tiep bang cach gan footerText vao specifier
        [style setProperty:@"Choose how panels open and close. Liquid + Refraction is closest to iOS 27 and requires Light Refraction." forKey:@"footerText"];
        [specs addObject:LCPSwitch(self, @"pressGel", @"Stretch Buttons on Touch", YES)];
        PSSpecifier *bounce = LCPSlider(self, @"bounce", @"Bounce", 0, 1, 0.5);
        [bounce setProperty:@"Buttons bounce with the force of your swipe when you open Control Center or change pages. Drag all the way left to match iOS 27." forKey:@"footerText"];
        [specs addObject:bounce];

        // Panels and Buttons
        [specs addObject:LCPGroupFooter(LCPGroup(@"Panels and Buttons"), @"Adjust the height of the status bar and controls, and move the buttons at the top of Control Center.")];
        [specs addObject:LCPLink(self, @"place", @"Display Positions", [LiquidCCPlaceController class])];
        [specs addObject:LCPSwitch(self, @"anchor", @"Open Panels at Button", NO)];
        [specs addObject:LCPSwitch(self, @"compactMenu", @"Compact Panels", NO)];
        [specs addObject:LCPSwitch(self, @"roundTiles", @"Round Buttons", NO)];

        // Glass Effect
        [specs addObject:LCPGroup(@"Glass Effect")];
        [specs addObject:LCPLink(self, @"glass", @"Glass Effect", [LiquidCCGlassController class])];

        // More
        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPLink(self, @"more", @"More", [LiquidCCMoreListController class])];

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
    NSString *key = [specifier propertyForKey:PSKeyNameKey];
    LCPSetPref(key, value);
}

@end
