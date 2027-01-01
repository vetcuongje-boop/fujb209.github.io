#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>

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
static inline long LCPGetInt(NSString *key, long def) {
    id v = LCPGetPref(key);
    return [v isKindOfClass:[NSNumber class]] ? [v integerValue] : def;
}

// Ngon ngu: 0 Auto (theo he thong), 1 English, 2 Tieng Viet, 3 Chinese nhu ban goc
static inline long LCPResolvedLang(void) {
    long v = LCPGetInt(@"language", 0);
    if (v >= 1 && v <= 3) return v;
    NSString *l = ([NSLocale preferredLanguages].firstObject ?: @"en").lowercaseString;
    if ([l hasPrefix:@"vi"]) return 2;
    if ([l hasPrefix:@"zh"]) return 3;
    return 1;
}
static inline NSString *LCLoc(NSString *key) {
    long lang = LCPResolvedLang();
    if (lang == 1) {
        NSDictionary *en = @{
            @"enable": @"Enable Tweak", @"enableNote": @"Respring after turning this on or off.",
            @"effects": @"Effects", @"waterDrop": @"Water Drop Panels", @"pressGel": @"Stretch Buttons on Touch",
            @"effectStyle": @"Effect Style", @"styleNote": @"Choose how panels open and close. Liquid + Refraction is closest to iOS 27 and requires Light Refraction.",
            @"simple": @"Simple", @"liquid": @"Liquid", @"liquidRefraction": @"Liquid + Refraction",
            @"effectSpeed": @"Effect Speed", @"bounce": @"Bounce",
            @"bounceNote": @"Buttons bounce with the force of your swipe when you open Control Center or change pages. Drag all the way left to match iOS 27.",
            @"liquidGlass": @"Liquid Glass", @"transparency": @"Transparency",
            @"lvClear": @"Clear", @"lvMid": @"Default", @"lvTint": @"Tinted",
            @"glassSwitch": @"Glass Effect", @"lens": @"Light Refraction", @"tiltRim": @"Highlights Follow Tilt",
            @"glassTiles": @"Apply to All Buttons",
            @"glassNote": @"When Light Refraction is off, Liquid (Gl)ass must be installed to keep the glass effect.",
            @"panels": @"Panels and Buttons", @"anchor": @"Open Panels at Button", @"compact": @"Compact Panels", @"roundBtns": @"Round Buttons",
            @"displayPos": @"Display Positions",
            @"placeNote": @"Adjust the height of the status bar and controls, and move the buttons at the top of Control Center.",
            @"more": @"More", @"statusBar": @"Status Bar", @"controls": @"Controls",
            @"controlsNote": @"Move all controls below the status bar up or down.",
            @"addButton": @"Add Button", @"powerButton": @"Power Button", @"privacyButton": @"Privacy Button",
            @"privacyHidden": @"Hide Privacy Button",
            @"privacyNote": @"This button appears when an app uses the camera, microphone, or location. When hidden, the indicator dot on the status bar still shows.",
            @"resetPositions": @"Reset Positions",
            @"language": @"Language", @"resetLayout": @"Reset Layout", @"logErrors": @"Log Errors",
            @"logNote": @"The log is saved to /var/mobile/Documents/CC27_log.txt.",
            @"about": @"About", @"author": @"Author", @"version": @"Version", @"respring": @"Respring",
            @"respringAsk": @"Respring Now?", @"respringFail": @"Unable to respring. Try another way.",
            @"incompatible": @"Incompatible Tweaks", @"removeConflicts": @"Remove these tweaks to avoid conflicts with CC27.",
            @"inspiredBy": @"Inspired by ControlCenter18",
            @"resetAsk": @"Reset layout to default?", @"resetNote": @"Added buttons and their arrangement will be lost.",
            @"cancel": @"Cancel", @"reset": @"Reset", @"close": @"Close",
            @"welcomeTo": @"Welcome to", @"halong": @"Ha Long Bay", @"quangninh": @"Quang Ninh, Vietnam",
            @"glassIntro": @"Scroll for a few of Vietnam's most beautiful places and watch the glass take on their colors.",
            @"search": @"Search",
            @"glassDesc": @"“Clear” is more transparent, while “Tinted” adds blur and contrast for content and controls.",
            @"muCangChai": @"Mu Cang Chai", @"muCangChaiCap": @"Rice terraces curl around the mountains like giant fingerprints, changing color with every season.",
            @"banGioc": @"Ban Gioc Falls", @"banGiocCap": @"The Quay Son river tumbles over tiers of rock, throwing white spray across the hills of Cao Bang.",
            @"hoiAn": @"Hoi An Ancient Town", @"hoiAnCap": @"At nightfall, lanterns light up by the thousand and the old streets turn a warm red.",
            @"jungleFowl": @"Jungle Fowl", @"jungleFowlCap": @"",
            @"back": @"Back",
        };
        return en[key] ?: key;
    }
    NSDictionary *vi = @{
        @"enable": @"Bật tweak", @"enableNote": @"Cần respring sau khi bật hoặc tắt.",
        @"effects": @"HIỆU ỨNG", @"waterDrop": @"Mở bảng kiểu giọt nước", @"pressGel": @"Co giãn nút khi chạm",
        @"effectStyle": @"KIỂU HIỆU ỨNG", @"styleNote": @"Chọn cách bảng bung ra và thu về. Chất lỏng + khúc xạ giống iOS 27 nhất và cần bật Khúc xạ ánh sáng.",
        @"simple": @"Đơn giản", @"liquid": @"Chất lỏng", @"liquidRefraction": @"Chất lỏng + khúc xạ",
        @"effectSpeed": @"TỐC ĐỘ HIỆU ỨNG", @"bounce": @"ĐỘ NẢY",
        @"bounceNote": @"Các nút này theo lực vuốt khi mở Trung tâm điều khiển và khi chuyển trang. Kéo hết sang trái để giống iOS 27.",
        @"liquidGlass": @"LIQUID GLASS", @"transparency": @"Độ trong suốt",
        @"lvClear": @"Trong suốt", @"lvMid": @"Mặc định", @"lvTint": @"Phủ màu",
        @"glassSwitch": @"Hiệu ứng kính", @"lens": @"Khúc xạ ánh sáng", @"tiltRim": @"Viền sáng theo độ nghiêng",
        @"glassTiles": @"Áp dụng cho tất cả nút",
        @"glassNote": @"Khi tắt Khúc xạ ánh sáng, cần cài Liquid (Gl)ass để giữ hiệu ứng kính.",
        @"panels": @"BẢNG VÀ NÚT", @"anchor": @"Mở bảng tại vị trí nút", @"compact": @"Thu gọn bảng", @"roundBtns": @"Bo tròn các nút",
        @"displayPos": @"Vị trí hiển thị",
        @"placeNote": @"Chỉnh độ cao của thanh trạng thái, các nút điều khiển và dời những nút ở đầu Trung tâm điều khiển.",
        @"more": @"Thêm", @"statusBar": @"THANH TRẠNG THÁI", @"controls": @"CÁC NÚT ĐIỀU KHIỂN",
        @"controlsNote": @"Dời tất cả các nút bên dưới thanh trạng thái lên hoặc xuống.",
        @"addButton": @"NÚT THÊM", @"powerButton": @"NÚT NGUỒN", @"privacyButton": @"NÚT QUYỀN RIÊNG TƯ",
        @"privacyHidden": @"Ẩn nút quyền riêng tư",
        @"privacyNote": @"Nút này xuất hiện khi ứng dụng dùng camera, micrô hoặc vị trí. Khi ẩn nút, chấm báo trên thanh trạng thái vẫn hiển thị.",
        @"resetPositions": @"Đặt lại vị trí",
        @"language": @"NGÔN NGỮ", @"resetLayout": @"Đặt lại bố cục", @"logErrors": @"Ghi nhật ký lỗi",
        @"logNote": @"Nhật ký được lưu tại /var/mobile/Documents/CC27_log.txt.",
        @"about": @"THÔNG TIN", @"author": @"Tác giả", @"version": @"Phiên bản", @"respring": @"Respring",
        @"respringAsk": @"Respring ngay?", @"respringFail": @"Không thể respring. Hãy thử cách khác.",
        @"incompatible": @"TWEAK XUNG ĐỘT", @"removeConflicts": @"Xoá các tweak này để tránh xung đột với CC27.",
        @"inspiredBy": @"Lấy ý tưởng từ ControlCenter18",
        @"resetAsk": @"Đặt lại bố cục về mặc định?", @"resetNote": @"Các nút đã thêm và cách sắp xếp sẽ mất.",
        @"cancel": @"Huỷ", @"reset": @"Đặt lại", @"close": @"Đóng",
        @"welcomeTo": @"Chào mừng đến", @"halong": @"Hạ Long", @"quangninh": @"Quảng Ninh, Việt Nam",
        @"glassIntro": @"Cuộn xem vài địa danh đẹp nhất Việt Nam và nhìn lớp kính mang màu của chúng.",
        @"search": @"Tìm kiếm",
        @"glassDesc": @"Tùy chọn “Trong suốt” có độ xuyên thấu cao hơn, còn “Phủ màu” làm tăng độ mờ và tương phản cho nội dung và các nút điều khiển.",
        @"muCangChai": @"Mù Cang Chải", @"muCangChaiCap": @"Ruộng bậc thang uốn quanh núi như dấu vân tay khổng lồ, đổi màu theo từng mùa.",
        @"banGioc": @"Thác Bản Giốc", @"banGiocCap": @"Sông Quây Sơn đổ qua các tầng đá, tung bọt trắng giữa núi đồi Cao Bằng.",
        @"hoiAn": @"Phố cổ Hội An", @"hoiAnCap": @"Khi đêm xuống, đèn lồng thắp sáng hàng ngàn, phố cổ nhuộm một màu đỏ ấm.",
        @"jungleFowl": @"Gà rừng", @"jungleFowlCap": @"",
        @"back": @"Quay lại",
    };
    NSDictionary *zh = @{
        @"enable": @"启用插件", @"enableNote": @"开关后需要重新启动 SpringBoard。",
        @"effects": @"特效", @"waterDrop": @"水滴面板", @"pressGel": @"按压时按钮拉伸",
        @"effectStyle": @"特效样式", @"styleNote": @"选择面板的打开与关闭方式。“液体 + 折射”最接近 iOS 27，需要开启光线折射。",
        @"simple": @"简单", @"liquid": @"液体", @"liquidRefraction": @"液体 + 折射",
        @"effectSpeed": @"特效速度", @"bounce": @"弹性",
        @"bounceNote": @"按钮会随打开控制中心或切换页面时的滑动力度弹动。拖到最左边即可与 iOS 27 一致。",
        @"liquidGlass": @"液态玻璃", @"transparency": @"透明度",
        @"lvClear": @"清透", @"lvMid": @"默认", @"lvTint": @"着色",
        @"glassSwitch": @"玻璃效果", @"lens": @"光线折射", @"tiltRim": @"高光随倾斜变化",
        @"glassTiles": @"应用于所有按钮",
        @"glassNote": @"关闭光线折射时，需要安装 Liquid (Gl)ass 才能保持玻璃效果。",
        @"panels": @"面板与按钮", @"anchor": @"在按钮处打开面板", @"compact": @"紧凑面板", @"roundBtns": @"按钮圆角",
        @"displayPos": @"显示位置",
        @"placeNote": @"调整状态栏和控件的高度，并移动控制中心顶部的按钮。",
        @"more": @"更多", @"statusBar": @"状态栏", @"controls": @"控件",
        @"controlsNote": @"将状态栏下方的所有控件上移或下移。",
        @"addButton": @"添加按钮", @"powerButton": @"电源按钮", @"privacyButton": @"隐私按钮",
        @"privacyHidden": @"隐藏隐私按钮",
        @"privacyNote": @"当应用使用相机、麦克风或位置时，此按钮会出现。隐藏后状态栏上的指示点仍会显示。",
        @"resetPositions": @"重置位置",
        @"language": @"语言", @"resetLayout": @"重置布局", @"logErrors": @"记录错误日志",
        @"logNote": @"日志保存在 /var/mobile/Documents/CC27_log.txt。",
        @"about": @"关于", @"author": @"作者", @"version": @"版本", @"respring": @"Respring",
        @"respringAsk": @"立即 Respring？", @"respringFail": @"无法 Respring，请尝试其他方式。",
        @"incompatible": @"不兼容的插件", @"removeConflicts": @"删除这些插件以避免与 CC27 冲突。",
        @"inspiredBy": @"灵感来自 ControlCenter18",
        @"resetAsk": @"重置布局为默认？", @"resetNote": @"已添加的按钮及其排列将被删除。",
        @"cancel": @"取消", @"reset": @"重置", @"close": @"关闭",
        @"welcomeTo": @"欢迎来到", @"halong": @"下龙湾", @"quangninh": @"越南广宁",
        @"glassIntro": @"滚动浏览越南最美的几个地方，看着玻璃染上它们的色彩。",
        @"search": @"搜索",
        @"glassDesc": @"“清透”更通透，而“着色”会增加内容和控件的模糊与对比度。",
        @"muCangChai": @"木江界", @"muCangChaiCap": @"梯田环绕山峦，如巨大的指纹，随季节变幻色彩。",
        @"banGioc": @"板角瀑布", @"banGiocCap": @"归山河倾泻过层层岩石，在高平的群山间激起白色水花。",
        @"hoiAn": @"会安古城", @"hoiAnCap": @"入夜后，成千上万的灯笼亮起，老街染上一片暖红。",
        @"jungleFowl": @"原鸡", @"jungleFowlCap": @"",
        @"back": @"返回",
    };
    NSString *t = (lang == 2 ? vi : zh)[key];
    if (t) return t;
    NSDictionary *en = @{@"enable": @"Enable Tweak", @"more": @"More", @"back": @"Back", @"respring": @"Respring"};
    return en[key] ?: key;
}

// Nut back tron kinh nhu ban goc
static inline void LCPApplyBackButton(UIViewController *vc, SEL action, id target) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = CGRectMake(0, 0, 38, 38);
    b.layer.cornerRadius = 19;
    b.backgroundColor = [UIColor colorWithWhite:0.16 alpha:0.92];
    b.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.12].CGColor;
    b.layer.borderWidth = 0.5;
    [b setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    b.tintColor = UIColor.whiteColor;
    [b addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    vc.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:b];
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
// Slider tron (cell tu ve LiquidCCSliderCell, hien thi qua tableView:cellForRowAtIndexPath: override)
static inline PSSpecifier *LCPPillSlider(id target, NSString *key, double minV, double maxV, double def, BOOL showValue) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:@"" target:target
        set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
        detail:nil cell:PSSliderCell edit:nil];
    [s setProperty:@(minV) forKey:PSControlMinimumKey];
    [s setProperty:@(maxV) forKey:PSControlMaximumKey];
    [s setProperty:@(showValue) forKey:PSSliderShowValueKey];
    [s setProperty:@YES forKey:@"lcSlider"];
    [s setProperty:@56 forKey:PSTableCellHeightKey];
    LCPApplyPref(s, key, @(def));
    return s;
}
// Hang lua chon dang chip segmented (Effect Style, Language)
static inline PSSpecifier *LCPChips(id target, NSString *key, NSArray<NSString *> *titles, NSArray *values, id def) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:@"" target:target
        set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
        detail:nil cell:PSSegmentCell edit:nil];
    [s setProperty:titles forKey:PSValidTitlesKey];
    [s setProperty:values forKey:PSValidValuesKey];
    LCPApplyPref(s, key, def);
    return s;
}
static inline PSSpecifier *LCPStatic(NSString *key, NSString *title, id value) {
    PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:title target:nil
        set:nil get:nil detail:nil cell:PSStaticTextCell edit:nil];
    [s setProperty:value forKey:@"value"];
    [s setIdentifier:key];
    return s;
}
