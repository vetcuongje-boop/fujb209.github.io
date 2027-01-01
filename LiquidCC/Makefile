# LiquidCC (CC27 cua Fujb) — Dopamine (rootless) va RootHide (roothide)
#   Dopamine / palera1n rootless:  make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
#   RootHide Bootstrap:            make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

THEOS_PACKAGE_SCHEME ?= rootless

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
