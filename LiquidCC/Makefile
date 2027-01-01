# LiquidCC (CC27 cua Fujb) — Dopamine (rootless) va RootHide (roothide)
#   Dopamine / palera1n rootless:  make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
#   RootHide Bootstrap:            make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
# Pin SDK 16.5 (khong dung "latest"): ban fork Theos phan giai "latest" theo Xcode,
# tren may macOS moi SDK da len 26 nen SYSROOT rong -> khong tim thay Preferences.framework.
TARGET := iphone:clang:16.5:15.0
THEOS_PACKAGE_SCHEME ?= rootless
# arm64e tren Linux toolchain chi ra ABI cu: iOS 15+ tu choi nap vao process arm64e
# tren A12+ (Settings bao "code signature invalid", tweak khong chay). Ban roothide
# dung slice arm64 don nhu ban goc Fujb: van nap duoc vao process arm64e tren
# RootHide Bootstrap, con Architecture trong control van la iphoneos-arm64e.
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
ARCHS = arm64
else
ARCHS = arm64 arm64e
endif
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LiquidCC
LiquidCC_FILES = Tweak.x LiquidCCPanel.m LCGelView.m
LiquidCC_CFLAGS = -fobjc-arc
LiquidCC_FRAMEWORKS = UIKit QuartzCore CoreMotion CoreTelephony AVFoundation

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += LiquidCCPrefs
include $(THEOS_MAKE_PATH)/aggregate.mk

# File PreferenceLoader (mui ten "CC27" trong Canh dat) nam ngoai PreferenceBundle
after-stage::
	@mkdir -p "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences"
	@cp "$(PWD)/LiquidCCPrefs/Resources/LiquidCC.loader.plist" "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/LiquidCC.plist"
