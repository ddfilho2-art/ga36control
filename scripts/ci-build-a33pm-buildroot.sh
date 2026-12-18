#!/usr/bin/env bash
# Reproducible Buildroot compile stage for the A33PM ARMv7 HOME overlay.
set -euo pipefail

BUILDROOT="/src/buildroot"
OUTPUT="/src/out"
DOWNLOADS="/src/dl"
GLMARK_SOURCE="/src/glmark2-source"
GLMARK_MK="$BUILDROOT/package/glmark2/glmark2.mk"
GLMARK_CONFIG="$BUILDROOT/package/glmark2/Config.in"

: "${GLMARK2_UPSTREAM_SHA:?GLMARK2_UPSTREAM_SHA must identify the pinned glmark2 source commit}"
test -d "$GLMARK_SOURCE/.git"
test -f "$GLMARK_SOURCE/src/native-state-null.cpp"
grep -q "EGL_PLATFORM_SURFACELESS_MESA" "$GLMARK_SOURCE/src/gl-state-egl.cpp"

# Buildroot 2026.08-rc2 ships glmark2 2023.01, which lacks the EGL
# surfaceless/null backend. Extend only this disposable CI checkout.
sed -i 's/^GLMARK2_VERSION = .*/GLMARK2_VERSION = 2023.01-a33pm/' "$GLMARK_MK"
sed -i 's|^GLMARK2_SITE = .*|GLMARK2_SITE = /src/glmark2-source|' "$GLMARK_MK"
if ! grep -qx 'GLMARK2_SITE_METHOD = local' "$GLMARK_MK"; then
    sed -i '/^GLMARK2_SITE = /a GLMARK2_SITE_METHOD = local' "$GLMARK_MK"
fi

# Add an internal null-glesv2 Kconfig switch. Do not enable the DRM/KMS
# benchmark flavor: the A33 display engine is separate from the Lima renderer.
if ! grep -q '^config BR2_PACKAGE_GLMARK2_FLAVOR_NULL_GLESV2$' "$GLMARK_CONFIG"; then
    sed -i '/^config BR2_PACKAGE_GLMARK2$/i\
config BR2_PACKAGE_GLMARK2_FLAVOR_NULL_GLESV2\
\tbool "EGL surfaceless GLES2 (A33PM)"\
\tdefault y\
\tselect BR2_PACKAGE_GLMARK2_FLAVOR_ANY\
' "$GLMARK_CONFIG"
fi

# The upstream Buildroot DRM flavor defaults to y whenever GBM/UDEV are
# available. Disable that default in this isolated build so only surfaceless
# GLES2 is built, without depending on the display controller.
sed -i '/^config BR2_PACKAGE_GLMARK2_FLAVOR_DRM_GLESV2$/,/^config BR2_PACKAGE_GLMARK2_FLAVOR_DRM_GL$/ { /^\tdefault y$/d; }' "$GLMARK_CONFIG"

if ! grep -q '^GLMARK2_FLAVORS += null-glesv2$' "$GLMARK_MK"; then
    sed -i '/^$(eval $(meson-package))$/i\
ifeq ($(BR2_PACKAGE_GLMARK2_FLAVOR_NULL_GLESV2),y)\
GLMARK2_DEPENDENCIES += libgles\
GLMARK2_FLAVORS += null-glesv2\
endif\
' "$GLMARK_MK"
fi

grep -qx 'GLMARK2_SITE_METHOD = local' "$GLMARK_MK"
grep -qx 'config BR2_PACKAGE_GLMARK2_FLAVOR_NULL_GLESV2' "$GLMARK_CONFIG"
grep -qx 'GLMARK2_FLAVORS += null-glesv2' "$GLMARK_MK"

make -C "$BUILDROOT" O="$OUTPUT" BR2_EXTERNAL=/src BR2_DL_DIR="$DOWNLOADS" goodluck_defconfig

# Use a single printf argument list; this avoids shell line-continuation
# ambiguity when invoked through Docker from GitHub Actions.
printf '%s\\n' 'BR2_PACKAGE_MESA3D_GALLIUM_DRIVER_LIMA=y' 'BR2_PACKAGE_MESA3D_OPENGL_EGL=y' 'BR2_PACKAGE_MESA3D_OPENGL_ES=y' 'BR2_PACKAGE_MESA3D_GBM=y' 'BR2_PACKAGE_GLMARK2=y' 'BR2_PACKAGE_GLMARK2_FLAVOR_NULL_GLESV2=y' '# BR2_PACKAGE_GLMARK2_FLAVOR_DRM_GLESV2 is not set' >> "$OUTPUT/.config"

make -C "$BUILDROOT" O="$OUTPUT" BR2_EXTERNAL=/src BR2_DL_DIR="$DOWNLOADS" olddefconfig

echo "=== Effective Buildroot Kconfig ==="
grep -E '^(BR2_INSTALL_LIBSTDCPP|BR2_TOOLCHAIN_GCC_AT_LEAST_4_9|BR2_PACKAGE_GLMARK2|BR2_PACKAGE_GLMARK2_FLAVOR_|BR2_PACKAGE_HAS_LIB(EGL|GLES)|BR2_PACKAGE_MESA3D_(GALLIUM_DRIVER_LIMA|OPENGL_EGL|OPENGL_ES|GBM))=|^# BR2_PACKAGE_GLMARK2' "$OUTPUT/.config" || true

require_config() {
    local expected="$1"
    if ! grep -Fqx "$expected" "$OUTPUT/.config"; then
        echo "Buildroot configuration missing: $expected" >&2
        exit 1
    fi
}

require_config 'BR2_PACKAGE_A33_PERFORMANCE_MANAGER=y'
require_config 'BR2_PACKAGE_MESA3D_GALLIUM_DRIVER_LIMA=y'
require_config 'BR2_PACKAGE_MESA3D_OPENGL_EGL=y'
require_config 'BR2_PACKAGE_MESA3D_OPENGL_ES=y'
require_config 'BR2_PACKAGE_MESA3D_GBM=y'
require_config 'BR2_PACKAGE_GLMARK2=y'
require_config 'BR2_PACKAGE_GLMARK2_FLAVOR_NULL_GLESV2=y'
require_config '# BR2_PACKAGE_GLMARK2_FLAVOR_DRM_GLESV2 is not set'
require_config 'BR2_PACKAGE_HAS_LIBEGL=y'
require_config 'BR2_PACKAGE_HAS_LIBGLES=y'

make -C "$BUILDROOT" O="$OUTPUT" BR2_EXTERNAL=/src BR2_DL_DIR="$DOWNLOADS" a33-performance-manager glmark2

test -x "$OUTPUT/target/usr/bin/a33-performance-manager"
test -f "$OUTPUT/target/usr/lib/libimgui.so"
test -x "$OUTPUT/target/usr/bin/glmark2-es2-null"
test -d "$OUTPUT/target/usr/share/glmark2"
test -f "$OUTPUT/target/usr/lib/dri/lima_dri.so"

MESA_VERSION="$(sed -n 's/^MESA3D_VERSION = //p' "$BUILDROOT/package/mesa3d/mesa3d.mk" | head -n 1)"
GLMARK2_VERSION="$(sed -n 's/^GLMARK2_VERSION = //p' "$GLMARK_MK" | head -n 1)"
BUILDROOT_SHA="$(git -C "$BUILDROOT" rev-parse HEAD)"
{
    echo "Buildroot commit: $BUILDROOT_SHA"
    echo "Mesa version: ${MESA_VERSION:-unknown}"
    echo "glmark2 version: ${GLMARK2_VERSION:-unknown}"
    echo "glmark2 upstream commit: $GLMARK2_UPSTREAM_SHA"
    sha256sum "$OUTPUT/target/usr/bin/glmark2-es2-null"
    sha256sum "$OUTPUT/target/usr/lib/dri/lima_dri.so"
} > "$OUTPUT/a33pm-graphics-build-info.txt"
test -s "$OUTPUT/a33pm-graphics-build-info.txt"

echo "A33PM and glmark2 null-glesv2 compiled and required runtime files verified."
