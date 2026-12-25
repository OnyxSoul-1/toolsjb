# HideMyApps - hide apps from the Home Screen on iOS 9 (32-bit / armv7)
# Configure a comma-separated list of bundle IDs in Settings.

TARGET := iphone:clang:12.4:9.3
ARCHS := armv7 armv7s

THEOS_DEVICE_IP :=
THEOS_DEVICE_PORT :=

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HideMyApps
HideMyApps_FILES = Tweak.xm
HideMyApps_FRAMEWORKS = UIKit
HideMyApps_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/Headers

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 SpringBoard"
