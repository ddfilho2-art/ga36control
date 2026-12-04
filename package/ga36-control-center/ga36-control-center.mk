################################################################################
#
# ga36-control-center
#
################################################################################

GA36_CONTROL_CENTER_SITE = $(GA36_CONTROL_CENTER_PKGDIR)
GA36_CONTROL_CENTER_SITE_METHOD = local
GA36_CONTROL_CENTER_DEPENDENCIES = sdl2 imgui

# Reuse the Dear ImGui shared library built with goodluckOS' SDL2 renderer backend.
define GA36_CONTROL_CENTER_BUILD_CMDS
	$(TARGET_CXX) $(TARGET_CXXFLAGS) -std=c++11 \
		-I$(STAGING_DIR)/usr/include/SDL2 \
		-o $(@D)/ga36-control-center $(@D)/ga36-control-center.cpp \
		$(TARGET_LDFLAGS) -lpthread -lSDL2 -limgui
endef

define GA36_CONTROL_CENTER_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/ga36-control-center $(TARGET_DIR)/usr/bin/ga36-control-center
endef

$(eval $(generic-package))
