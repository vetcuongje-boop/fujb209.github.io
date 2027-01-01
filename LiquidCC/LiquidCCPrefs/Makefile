include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = LiquidCCPrefs
LiquidCCPrefs_FILES = LiquidCCRootListController.m LiquidCCGlassController.m LiquidCCMoreListController.m LiquidCCPlaceController.m LiquidCCSliderCell.m
LiquidCCPrefs_CFLAGS = -fobjc-arc
LiquidCCPrefs_FRAMEWORKS = UIKit Foundation
LiquidCCPrefs_PRIVATE_FRAMEWORKS = Preferences
# Apple ld khong tu tim PrivateFrameworks nhu lld: dua duong dan vao tuong minh
# (SYSROOT da pin ve iPhoneOS16.5.sdk trong TARGET o Makefile cha).
LiquidCCPrefs_LDFLAGS += -F$(SYSROOT)/System/Library/PrivateFrameworks
LiquidCCPrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
