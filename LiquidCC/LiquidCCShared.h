#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>

// Kho tuy chon cua CC27 (Fujb goc): /var/mobile/Library/Preferences/com.fujb-2009.liquidcc.plist
// Dung CFPreferences de doc dung o ca rootless (Dopamine) lan roothide (RootHide).
static inline NSString *LCCDomain(void) { return @"com.fujb-2009.liquidcc"; }
static inline NSString *LCCNotifyChanged(void) { return @"com.fujb-2009.liquidcc/changed"; }
static inline NSString *LCCNotifyReloadLayout(void) { return @"com.fujb-2009.liquidcc/reloadLayout"; }
static inline NSString *LCCNotifyResetLayout(void) { return @"com.fujb-2009.liquidcc/resetLayout"; }

static inline id LCCPrefValue(NSString *key) {
    return CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)LCCDomain()));
}
static inline BOOL LCCPrefBool(NSString *key, BOOL def) {
    id v = LCCPrefValue(key);
    return [v isKindOfClass:[NSNumber class]] ? [v boolValue] : def;
}
static inline double LCCPrefDouble(NSString *key, double def) {
    id v = LCCPrefValue(key);
    return [v isKindOfClass:[NSNumber class]] ? [v doubleValue] : def;
}
static inline long LCCPrefInt(NSString *key, long def) {
    id v = LCCPrefValue(key);
    return [v isKindOfClass:[NSNumber class]] ? [v integerValue] : def;
}
static inline NSString *LCCPrefString(NSString *key, NSString *def) {
    id v = LCCPrefValue(key);
    return [v isKindOfClass:[NSString class]] ? v : def;
}

// glassLevel luu theo preset cua ban goc: lvClear / lvMid (Default) / lvTint
static inline CGFloat LCCGlassClarity(void) {
    id v = LCCPrefValue(@"glassLevel");
    if ([v isKindOfClass:[NSNumber class]]) { // 0 Clear, 1 Default, 2 Tinted
        long n = [v integerValue];
        return n == 0 ? 0.9 : (n == 2 ? 0.25 : 0.6);
    }
    NSString *s = [v isKindOfClass:[NSString class]] ? v : @"lvMid";
    if ([s isEqualToString:@"lvClear"]) return 0.9;   // trong nhat
    if ([s isEqualToString:@"lvTint"]) return 0.25;   // dam mau nhat
    return 0.6;
}
static inline BOOL LCCEnabled(void) { return LCCPrefBool(@"enabled", YES); }

// morphStyle: 1 = Simple, 2 = Liquid, 3 = Liquid + Refraction
static inline long LCCMorphStyle(void) {
    long v = LCCPrefInt(@"morphStyle", 2);
    return (v >= 1 && v <= 3) ? v : 2;
}
