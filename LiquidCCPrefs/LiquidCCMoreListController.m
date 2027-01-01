#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import "LiquidCCPrefsHelpers.h"

@interface LiquidCCMoreListController : PSListController
@end

static NSArray *LCCConflictNames(void) {
    return @[@"ControlCenter18", @"ControlCenter26", @"CC26", @"CC18", @"CCOCK18", @"CCiOS18",
             @"ModernCC", @"BigSurCenter", @"Jade", @"Prysm", @"Akara"];
}
static NSArray *LCCConflictPaths(void) {
    NSMutableArray *paths = [NSMutableArray array];
    NSArray *dirs = @[@"/var/jb/Library/MobileSubstrate/DynamicLibraries",
                      @"/Library/MobileSubstrate/DynamicLibraries",
                      @"/var/jb/usr/lib/TweakInject",
                      @"/usr/lib/TweakInject"];
    for (NSString *name in LCCConflictNames()) {
        for (NSString *dir in dirs) {
            NSString *p = [NSString stringWithFormat:@"%@/%@.dylib", dir, name];
            if ([[NSFileManager defaultManager] fileExistsAtPath:p]) [paths addObject:p];
        }
    }
    return paths;
}

@implementation LiquidCCMoreListController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = LCLoc(@"more");
    LCPApplyBackButton(self, @selector(lc_goBack), self);
}
- (void)lc_goBack { [self.navigationController popViewControllerAnimated:YES]; }
- (void)viewWillAppear:(BOOL)animated {
    _specifiers = nil;
    [super viewWillAppear:animated];
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];

        [specs addObject:LCPGroup(LCLoc(@"language"))];
        [specs addObject:LCPChips(self, @"language",
            @[@"Auto", @"English", @"Tiếng Việt", @"中文"],
            @[@0, @1, @2, @3], @0)];

        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPButton(self, @"resetLayout", LCLoc(@"resetLayout"), @selector(lc_resetLayout))];

        [specs addObject:LCPGroupFooter(LCPGroup(nil), LCLoc(@"logNote"))];
        [specs addObject:LCPSwitch(self, @"debugLog", LCLoc(@"logErrors"), NO)];

        [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"about")), LCLoc(@"inspiredBy"))];
        [specs addObject:LCPStatic(@"author", LCLoc(@"author"), @"sleeper2009")];
        [specs addObject:LCPStatic(@"version", LCLoc(@"version"), @"1.0.19-beta")];
        [specs addObject:LCPButton(self, @"authorLink", @"linkbio.co/sleeper", @selector(lc_openAuthor))];

        NSArray *conflicts = LCCConflictPaths();
        if (conflicts.count) {
            [specs addObject:LCPGroupFooter(LCPGroup(LCLoc(@"incompatible")), LCLoc(@"removeConflicts"))];
            for (NSString *p in conflicts) {
                NSString *name = [[p lastPathComponent] stringByDeletingPathExtension];
                PSSpecifier *rm = LCPButton(self, [@"remove_" stringByAppendingString:name], [NSString stringWithFormat:@"%@ %@", LCLoc(@"reset"), name], @selector(lc_removeConflict:));
                [rm setProperty:p forKey:@"conflictPath"];
                [specs addObject:rm];
            }
        }
        _specifiers = [specs copy];
    }
    return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:PSKeyNameKey];
    NSString *k = key;
    id v = LCPGetPref(k);
    return v ?: [specifier propertyForKey:PSDefaultValueKey];
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:PSKeyNameKey];
    LCPSetPref(key, value);
    if ([key isEqualToString:@"language"]) {
        _specifiers = nil;
        [self reloadSpecifiers];
        self.title = LCLoc(@"more");
    }
}
- (void)lc_resetLayout {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:LCLoc(@"resetAsk") message:LCLoc(@"resetNote") preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:LCLoc(@"cancel") style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:LCLoc(@"reset") style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *act) {
        [[NSFileManager defaultManager] removeItemAtPath:@"/var/mobile/Library/ControlCenter/CC27ControlConfigurations.plist" error:nil];
        [[NSFileManager defaultManager] removeItemAtPath:@"/var/mobile/Library/ControlCenter/CC27IconState.plist" error:nil];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge CFStringRef)@"com.fujb-2009.liquidcc/resetLayout", NULL, NULL, true);
        LCPPostChanged();
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)lc_openAuthor {
    NSURL *u = [NSURL URLWithString:@"https://linkbio.co/sleeper"];
    [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
}
- (void)lc_removeConflict:(PSSpecifier *)specifier {
    NSString *p = [specifier propertyForKey:@"conflictPath"];
    if (!p) return;
    [[NSFileManager defaultManager] removeItemAtPath:p error:nil];
    NSString *plist = [[p stringByDeletingPathExtension] stringByAppendingPathExtension:@"plist"];
    [[NSFileManager defaultManager] removeItemAtPath:plist error:nil];
    _specifiers = nil;
    [self reloadSpecifiers];
}

@end
