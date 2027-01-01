#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>

static inline NSString *LCPDomain(void) { return @"com.fujb-2009.liquidcc"; }
static inline NSString *LCPNotifyChanged(void) { return @"com.fujb-2009.liquidcc/changed"; }

static inline void LCPPostChanged(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)LCPNotifyChanged(), NULL, NULL, true);
}
static inline void LCPSetPref(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)value, (__bridge CFStringRef)LCPDomain());
    CFPreferencesAppSynchronize((__bridge CFStringRef)LCPDomain());
    LCPPostChanged();
}
static inline id LCPGetPref(NSString *key) {
    return CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)LCPDomain()));
}
static inline BOOL LCPGetBool(NSString *key, BOOL def) {
    id v = LCPGetPref(key);
    return [v isKindOfClass:[NSNumber class]] ? [v boolValue] : def;
}

static inline PSSpecifier *LCPGroup(NSString *name) {
    return name ? [PSSpecifier groupSpecifierWithName:name] : [PSSpecifier emptyGroupSpecifier];
}
static inline PSSpecifier *LCPGroupFooter(PSSpecifier *g, NSString *footer) {
    if (footer) [g setProperty:footer forKey:PSFooterTextGroupKey];
    return g;
}
static inline void LCPApplyPref(PSSpecifier *s, NSString *key, id def) {
    [s setProperty:LCPDomain() forKey:PSDefaultsKey];
    [s setProperty:key forKey:PSKeyNameKey];
    [s setProperty:def forKey:PSDefaultValueKey];
    [s setProperty:LCPNotifyChanged() forKey:PSValueChangedNotificationKey];
    [s setIdentifier:key];
}
static inline PSSpecifier *LCPSwitch(id target, NSString *key, NSString *title, BOOL def) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:target
        set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
        detail:nil cell:PSSwitchCell edit:nil];
    LCPApplyPref(s, key, @(def));
    return s;
}
static inline PSSpecifier *LCPLink(id target, NSString *key, NSString *title, Class detail) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:target
        set:nil get:nil detail:detail cell:PSLinkCell edit:nil];
    [s setIdentifier:key];
    if (key) [s setProperty:key forKey:@"buttonKey"];
    return s;
}
static inline PSSpecifier *LCPButton(id target, NSString *key, NSString *title, SEL action) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:target
        set:nil get:nil detail:nil cell:PSButtonCell edit:nil];
    s.buttonAction = action;
    [s setIdentifier:key];
    return s;
}
static inline PSSpecifier *LCPSlider(id target, NSString *key, NSString *title, double minV, double maxV, double def) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:target
        set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
        detail:nil cell:PSSliderCell edit:nil];
    [s setProperty:@(minV) forKey:PSControlMinimumKey];
    [s setProperty:@(maxV) forKey:PSControlMaximumKey];
    [s setProperty:@YES forKey:PSSliderShowValueKey];
    [s setProperty:@YES forKey:PSSliderIsContinuous];
    LCPApplyPref(s, key, @(def));
    return s;
}
// Slider co diem dung (segmented) dung cho cac hang lua chon it muc nhu ban goc (lc_axis)
static inline PSSpecifier *LCPSegmented(id target, NSString *key, NSString *title, double minV, double maxV, long segments, double def) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:target
        set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
        detail:nil cell:PSSliderCell edit:nil];
    [s setProperty:@(minV) forKey:PSControlMinimumKey];
    [s setProperty:@(maxV) forKey:PSControlMaximumKey];
    [s setProperty:@YES forKey:PSSliderIsSegmented];
    [s setProperty:@(segments) forKey:PSSliderSegmentCount];
    [s setProperty:@YES forKey:PSSliderShowValueKey];
    LCPApplyPref(s, key, @(def));
    return s;
}
static inline PSSpecifier *LCPStatic(NSString *key, NSString *title, id value) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:nil
        set:nil get:nil detail:nil cell:PSStaticTextCell edit:nil];
    [s setProperty:value forKey:@"value"];
    [s setIdentifier:key];
    return s;
}
