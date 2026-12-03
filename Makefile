TARGET := iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = TikTok
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TikTokTweak

TikTokTweak_FILES = Tweak.x
TikTokTweak_CFLAGS = -fobjc-arc
TikTokTweak_FRAMEWORKS = UIKit Foundation MapKit CoreLocation CoreTelephony

include $(THEOS_MAKE_PATH)/tweak.mk
