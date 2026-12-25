# LegacyHTML - a Xen HTML style widget engine for iOS 9 (32-bit / armv7)
# Builds a .deb that drops the locktimeX sample widget into
# /var/mobile/Library/LegacyHTML/locktimeX/ and shows it on the Lock Screen.

TARGET := iphone:clang:12.4:9.3
ARCHS := armv7 armv7s

# Leave THEOS_DEVICE_IP empty for cloud builds (CI just runs `make package`).
THEOS_DEVICE_IP :=
THEOS_DEVICE_PORT :=

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LegacyHTML
LegacyHTML_FILES = Tweak.xm
LegacyHTML_FRAMEWORKS = UIKit
LegacyHTML_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 SpringBoard"
