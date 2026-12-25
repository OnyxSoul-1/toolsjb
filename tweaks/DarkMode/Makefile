# DarkMode - system-wide dark mode for iOS 9 (32-bit / armv7)
# Best-effort: uses UIAppearance + color hooks on public UIKit classes.

TARGET := iphone:clang:12.4:9.3
ARCHS := armv7 armv7s

THEOS_DEVICE_IP :=
THEOS_DEVICE_PORT :=

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DarkMode
DarkMode_FILES = Tweak.xm
DarkMode_FRAMEWORKS = UIKit
DarkMode_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 SpringBoard"
