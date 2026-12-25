export ARCHS = armv7
export TARGET = iphone:clang:10.3:6.0
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = JITTest
JITTest_FILES = main.m
JITTest_FRAMEWORKS = UIKit Foundation
JITTest_CFLAGS = -fobjc-arc
JITTest_CODESIGN_FLAGS = -Sent.plist
include $(THEOS_MAKE_PATH)/application.mk
