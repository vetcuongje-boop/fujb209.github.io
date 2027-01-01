# LiquidCC27 — bản của Fujb

Tweak Control Center phong cách Liquid Glass (kiểu iOS 27), **đã đổi nhận diện sang Fujb**
và build sẵn cho **Dopamine (rootless)** + **RootHide Bootstrap (roothide)** — đã thử build
trên iOS 16.3 / iPhone XS Max.

## Thông tin gói

| Mục | Giá trị |
| --- | --- |
| Package | `com.fujb-2009.liquidcc27` |
| Tên | LiquidCC27 |
| Version | `1.0.0-beta` |
| Tác giả | Sleeper2009 (Fujb) |
| Preferences domain | `com.fujb-2009.liquidcc27` |

Các khoá tuỳ chỉnh (đọc bằng `CFPreferencesCopyAppValue` nên chạy đúng cả rootless lẫn roothide):

- `isTweakEnabled` (bool, mặc định `YES`) — bật/tắt panel thay Control Center gốc
- `glassClarity` (0–1, mặc định `0.7`) — độ trong của kính

## Build

Cần macOS + Theos + iOS SDK (workflow `.github/workflows/build-liquidcc27.yml` làm tự động
trên GitHub Actions, chạy mỗi lần push và cho tải file `.deb` về ở mục Artifacts):

```bash
cd LiquidCC27
export THEOS="$HOME/theos"

# Dopamine (rootless) -> com.fujb-2009.liquidcc27_1.0.0-beta_iphoneos-arm64.deb
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless

# RootHide Bootstrap -> com.fujb-2009.liquidcc27_1.0.0-beta_iphoneos-arm64e.deb
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
```

File `.deb` nằm trong `LiquidCC27/packages/`. Repo Sileo (`debs/` ở thư mục gốc) tự liệt kê
các gói này nhờ `build.sh` + `dpkg-scanpackages`, không cần sửa gì thêm.

> iPhone XS Max (A12, arm64e) cài **Dopamine** dùng bản `iphoneos-arm64` (rootless);
> cài **RootHide Bootstrap** dùng bản `iphoneos-arm64e` (roothide).

## Cấu trúc mã

| File | Vai trò |
| --- | --- |
| `Tweak.x` | Hook `CCUIModularControlCenterOverlayViewController`: ẩn Control Center gốc, gắn panel LiquidCC27 |
| `LCC27Controller.m` | Giao diện 3 trang vuốt được (lưới nút / media / mạng), slider độ sáng & âm lượng, các nút bật/tắt nhanh |
| `LCC27Glass.m` | Lớp kính Liquid Glass (`CABackdropLayer` + blur/saturate, viền gradient) và ánh sáng chạy theo chuyển động máy (CoreMotion) |
| `LCC27.h` | Khai báo `LCC27Glass`, `LCC27Motion`, `LCC27Controller` |
| `LiquidCC27.plist` | Filter: chỉ inject vào `com.apple.springboard` |
| `Makefile` / `control` | Cấu hình build Theos / thông tin gói |

## Nguồn gốc & giấy phép

Mã nền tảng là dự án LiquidCC27 công khai tại
https://github.com/dimdim20132015-crypto/LiquidCC27 (commit
`f26c61d3cd38be882e3414e2b7cbce1a7b7489cf`), được Fujb đổi package ID/tác giả, dịch giao diện
sang tiếng Việt và sửa cơ chế đọc preferences để tương thích Dopamine + RootHide.
Đây **không phải** mã nguồn gốc của gói đóng `com.fujb-2009.liquidcc` trước đây (tác giả chưa
công khai). Repo gốc không kèm file LICENSE — cân nhắc xin phép tác giả gốc nếu phát hành rộng rãi.
