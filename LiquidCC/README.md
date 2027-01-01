# CC27 (LiquidCC) — bản dựng lại theo tweak Fujb gốc

Dựng lại từ chính gói `com.fujb-2009.liquidcc_1.0.18-beta` của Fujb trong thư mục `debs/`:
giữ nguyên nhận diện (tên CC27, package `com.fujb-2009.liquidcc`, tác giả sleeper2009),
cấu trúc setting trong Cài đặt (`LiquidCCPrefs`), các khoá tuỳ chỉnh và assets gốc
(`Materials.bundle` với các file `.materialrecipe`, ảnh preview `xem_*.jpg` lấy từ
Wikimedia Commons — xem `xem_tac_gia.txt` trong bundle prefs).

**Bản này bỏ hẳn phần dùng thử 1 ngày + nhập mã kích hoạt theo máy** — cài là dùng,
không có `CC27Trial.txt` / `cc27.locked`.

## Cấu trúc

| Thư mục/file | Vai trò |
| --- | --- |
| `LiquidCC/` | Tweak inject SpringBoard: panel CC mới thay CC gốc, hiệu ứng kính `LCGelView` (blur/saturate, cong mesh khi chạm), 3 trang cuộn dọc, nút thêm/power/privacy ở trên (chỉnh được vị trí X/Y) |
| `LiquidCCPrefs/` | PreferenceBundle trong Cài đặt: `LiquidCCRootListController` (Enable, Water Drop Panels, Effect Style, Bounce, Display Positions, Glass Effect, More), `LiquidCCGlassController` (preview kính trên ảnh Việt Nam), `LiquidCCPlaceController` + `LiquidCCPage` (chỉnh vị trí nút), `LiquidCCMoreListController` (Language, Reset Layout, Log Errors, About, Respring, Incompatible Tweaks) |
| `LiquidCC/Resources/Materials.bundle/` | Recipe kính lấy nguyên từ deb gốc Fujb 1.0.18 |

Khoá setting (domain `com.fujb-2009.liquidcc`): `enabled, menuMorph, morphStyle (1 Simple/2 Liquid/3 Liquid+Refraction), pressGel, bounce, anchor, compactMenu, roundTiles, lens, tiltRim, glassTiles, glassLevel (lvClear/lvMid/lvTint), statusY, gridY, plusX/Y, powerX/Y, privacyX/Y, privacyHidden, language`. Đổi setting tự gửi darwin notification `com.fujb-2009.liquidcc/changed` để panel cập nhật ngay.

## Build

```bash
cd LiquidCC
# RootHide Bootstrap -> .deb iphoneos-arm64e
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
# Dopamine (rootless) -> .deb iphoneos-arm64
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
```

GitHub Actions (`.github/workflows/build-liquidcc27.yml`, dùng fork `roothide/theos`)
tự build bản roothide mỗi lần push và đính kèm `.deb` ở Artifacts.
