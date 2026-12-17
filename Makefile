TARGET := iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = TikTok
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TikTokTweak

TikTokTweak_FILES = Tweak.xm
TikTokTweak_CFLAGS = -fobjc-arc
TikTokTweak_FRAMEWORKS = UIKit Foundation Photos PhotosUI ImageIO QuartzCore AVFoundation MediaPlayer UniformTypeIdentifiers

include $(THEOS_MAKE_PATH)/tweak.mk
