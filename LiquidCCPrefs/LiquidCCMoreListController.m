#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <spawn.h>
#import "LiquidCCPrefsHelpers.h"

extern char **environ;

@interface LiquidCCMoreListController : PSListController
@end

static NSArray *LCCConflictNames(void) {
    // Ten dylib xung dot nhu ban goc quet trong DynamicLibraries / TweakInject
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

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];

        PSSpecifier *lang = LCPSegmented(self, @"language", @"Language", 0, 1, 2, 0);
        [lang setProperty:@"Auto / English" forKey:@"footerText"];
        [specs addObject:LCPGroup(nil)];
        [specs addObject:lang];
        [specs addObject:LCPButton(self, @"resetLayout", @"Reset Layout", @selector(lc_resetLayout))];

        [specs addObject:LCPGroupFooter(LCPGroup(nil), @"The log is saved to /var/mobile/Documents/CC27_log.txt.")];
        [specs addObject:LCPButton(self, @"debugLog", @"Log Errors", @selector(lc_showLog))];

        [specs addObject:LCPGroup(@"About")];
        PSSpecifier *author = LCPButton(self, @"author", @"Author", @selector(lc_openAuthor));
        [author setProperty:@"sleeper2009" forKey:@"value"];
        [specs addObject:author];
        [specs addObject:LCPStatic(@"version", @"Version", @"1.0.19-beta")];

        [specs addObject:LCPGroup(nil)];
        [specs addObject:LCPButton(self, @"respring", @"Respring", @selector(lc_askRespring))];

        NSArray *conflicts = LCCConflictPaths();
        if (conflicts.count) {
            [specs addObject:LCPGroupFooter(LCPGroup(@"Incompatible Tweaks"), @"Remove these tweaks to avoid conflicts with CC27.")];
            for (NSString *p in conflicts) {
                NSString *name = [[p lastPathComponent] stringByDeletingPathExtension];
                PSSpecifier *rm = LCPButton(self, [@"remove_" stringByAppendingString:name], [NSString stringWithFormat:@"Remove %@", name], @selector(lc_removeConflict:));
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
    id v = LCPGetPref(key);
    return v ?: [specifier propertyForKey:PSDefaultValueKey];
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    LCPSetPref([specifier propertyForKey:PSKeyNameKey], value);
}

- (void)alert:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)lc_resetLayout {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Reset layout to default?" message:@"Added buttons and their arrangement will be lost." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *act) {
        [[NSFileManager defaultManager] removeItemAtPath:@"/var/mobile/Library/ControlCenter/CC27ControlConfigurations.plist" error:nil];
        [[NSFileManager defaultManager] removeItemAtPath:@"/var/mobile/Library/ControlCenter/CC27IconState.plist" error:nil];
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge CFStringRef)@"com.fujb-2009.liquidcc/resetLayout", NULL, NULL, true);
        LCPPostChanged();
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)lc_showLog {
    NSString *path = @"/var/mobile/Documents/CC27_log.txt";
    NSString *log = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    NSString *msg = @"The log is saved to /var/mobile/Documents/CC27_log.txt.";
    if (log.length > 1200) log = [log substringFromIndex:log.length - 1200];
    if (log.length) msg = [msg stringByAppendingFormat:@"\n\n%@", log];
    [self alert:@"Log Errors" message:msg];
}
- (void)lc_openAuthor {
    NSURL *u = [NSURL URLWithString:@"https://linkbio.co/sleeper"];
    [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
}
- (void)lc_askRespring {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Respring Now?" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *act) {
        pid_t pid = 0;
        const char *args1[] = {"/usr/bin/sbreload", NULL};
        const char *args2[] = {"/usr/bin/killall", "SpringBoard", NULL};
        if (posix_spawn(&pid, "/usr/bin/sbreload", NULL, NULL, (char *const *)args1, environ) != 0 &&
            posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char *const *)args2, environ) != 0) {
            [self alert:@"Respring" message:@"Unable to respring. Try another way."];
        }
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)lc_removeConflict:(PSSpecifier *)specifier {
    NSString *p = [specifier propertyForKey:@"conflictPath"];
    if (!p) return;
    [[NSFileManager defaultManager] removeItemAtPath:p error:nil];
    NSString *plist = [[p stringByDeletingPathExtension] stringByAppendingPathExtension:@"plist"];
    [[NSFileManager defaultManager] removeItemAtPath:plist error:nil];
    _specifiers = nil;
    [self reloadSpecifiers];
    [self lc_askRespring];
}

@end
