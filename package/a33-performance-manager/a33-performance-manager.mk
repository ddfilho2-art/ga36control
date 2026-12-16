################################################################################
#
# a33-performance-manager
#
################################################################################

A33_PERFORMANCE_MANAGER_SITE = $(A33_PERFORMANCE_MANAGER_PKGDIR)
A33_PERFORMANCE_MANAGER_SITE_METHOD = local
A33_PERFORMANCE_MANAGER_DEPENDENCIES = sdl2 imgui

define A33_PERFORMANCE_MANAGER_BUILD_CMDS
	$(TARGET_CXX) $(TARGET_CXXFLAGS) -std=c++11 \
		-I$(STAGING_DIR)/usr/include/SDL2 \
		-o $(@D)/a33-performance-manager $(@D)/a33-performance-manager.cpp \
		$(TARGET_LDFLAGS) -lpthread -lSDL2 -limgui
endef

define A33_PERFORMANCE_MANAGER_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/a33-performance-manager $(TARGET_DIR)/usr/bin/a33-performance-manager
endef

$(eval $(generic-package))
