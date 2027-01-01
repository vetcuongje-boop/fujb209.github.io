# LiquidCC27 (ban cua Fujb) — build cho Dopamine (rootless) va RootHide (roothide)
#   Dopamine / palera1n rootless:  make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
#   RootHide Bootstrap:            make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
# (GitHub Actions trong .github/workflows/build-liquidcc27.yml tu build ca hai ban.)
TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

THEOS_PACKAGE_SCHEME ?= rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LiquidCC27
LiquidCC27_FILES = Tweak.x LCC27Glass.m LCC27Controller.m
LiquidCC27_CFLAGS = -fobjc-arc
LiquidCC27_FRAMEWORKS = UIKit QuartzCore CoreMotion CoreTelephony AVFoundation

include $(THEOS_MAKE_PATH)/tweak.mk
