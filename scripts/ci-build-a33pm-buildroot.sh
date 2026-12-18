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
# surfaceless/null backend. Use the pinned upstream source in this isolated CI.
echo "[A33PM CI] Pinning glmark2 source and local Buildroot site"
sed -i 's/^GLMARK2_VERSION = .*/GLMARK2_VERSION = 2023.01-a33pm/' "$GLMARK_MK"
sed -i 's|^GLMARK2_SITE = .*|GLMARK2_SITE = /src/glmark2-source|' "$GLMARK_MK"
if ! grep -qx 'GLMARK2_SITE_METHOD = local' "$GLMARK_MK"; then
    sed -i '/^GLMARK2_SITE = /a GLMARK2_SITE_METHOD = local' "$GLMARK_MK"
fi

# The upstream package gates GLMARK2 on FLAVOR_ANY. The A33PM null
# backend is a headless EGL/GLES benchmark and must not depend on DRM/KMS,
# GBM, UDEV or a window-system flavor. Remove only this package-level
# flavor gate in the disposable CI checkout, then build null-glesv2 directly.
echo "[A33PM CI] Enabling a headless null-glesv2 flavor without the window-system gate"
sed -i '/^[[:space:]]*depends on BR2_PACKAGE_GLMARK2_FLAVOR_ANY$/d' "$GLMARK_CONFIG"
if ! grep -Fqx 'GLMARK2_DEPENDENCIES = host-pkgconf jpeg libegl libpng' "$GLMARK_MK"; then
    echo "Unexpected upstream glmark2 dependencies in $GLMARK_MK" >&2
    cat "$GLMARK_MK" >&2
    exit 1
fi
sed -i 's/^GLMARK2_DEPENDENCIES = host-pkgconf jpeg libegl libpng$/GLMARK2_DEPENDENCIES = host-pkgconf jpeg libgles libegl libpng/' "$GLMARK_MK"
sed -i '/^ifeq ($(BR2_PACKAGE_GLMARK2_FLAVOR_DRM_GLESV2),y)$/,/^endif$/d' "$GLMARK_MK"
if ! grep -qx 'GLMARK2_FLAVORS += null-glesv2' "$GLMARK_MK"; then
    sed -i '/^$(eval $(meson-package))$/i GLMARK2_FLAVORS += null-glesv2' "$GLMARK_MK"
fi

for expected in \
    'GLMARK2_SITE_METHOD = local' \
    'GLMARK2_DEPENDENCIES = host-pkgconf jpeg libgles libegl libpng' \
    'GLMARK2_FLAVORS += null-glesv2'; do
    if ! grep -Fqx "$expected" "$GLMARK_MK"; then
        echo "Temporary glmark2 package modification missing: $expected" >&2
        cat "$GLMARK_MK" >&2
        exit 1
    fi
done
if grep -q 'depends on BR2_PACKAGE_GLMARK2_FLAVOR_ANY' "$GLMARK_CONFIG"; then
    echo "glmark2 package still has its flavor gate" >&2
    exit 1
fi

echo "[A33PM CI] Creating GoodLuckOS Buildroot configuration"
make -C "$BUILDROOT" O="$OUTPUT" BR2_EXTERNAL=/src BR2_DL_DIR="$DOWNLOADS" goodluck_defconfig

echo "[A33PM CI] Appending required graphics options"
printf '%s\n' 'BR2_PACKAGE_MESA3D_GALLIUM_DRIVER_LIMA=y' 'BR2_PACKAGE_MESA3D_OPENGL_EGL=y' 'BR2_PACKAGE_MESA3D_OPENGL_ES=y' 'BR2_PACKAGE_MESA3D_GBM=y' 'BR2_PACKAGE_GLMARK2=y' >> "$OUTPUT/.config"

echo "[A33PM CI] Resolving Buildroot Kconfig"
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
require_config 'BR2_INSTALL_LIBSTDCPP=y'
require_config 'BR2_TOOLCHAIN_GCC_AT_LEAST_4_9=y'
require_config 'BR2_PACKAGE_MESA3D_GALLIUM_DRIVER_LIMA=y'
require_config 'BR2_PACKAGE_MESA3D_OPENGL_EGL=y'
require_config 'BR2_PACKAGE_MESA3D_OPENGL_ES=y'
require_config 'BR2_PACKAGE_MESA3D_GBM=y'
require_config 'BR2_PACKAGE_GLMARK2=y'
require_config 'BR2_PACKAGE_HAS_LIBEGL=y'
require_config 'BR2_PACKAGE_HAS_LIBGLES=y'

make -C "$BUILDROOT" O="$OUTPUT" BR2_EXTERNAL=/src BR2_DL_DIR="$DOWNLOADS" a33-performance-manager glmark2

# Mesa 26.x can install Gallium as one megadriver (libgallium-<version>.so)
# rather than individual lima_dri.so files. The normal DRI loader interface
# still expects the lima_dri.so driver alias. Buildroot's current Mesa install
# step in this configuration placed libgallium in /usr/lib but did not create
# the alias, so reproduce the upstream megadriver symlink in the disposable
# target tree. Older Mesa layouts that already provide lima_dri.so are kept.
LIMA_DRI="$OUTPUT/target/usr/lib/dri/lima_dri.so"
if [ ! -e "$LIMA_DRI" ]; then
    shopt -s nullglob
    GALLIUM_MODULES=("$OUTPUT/target/usr/lib"/libgallium-*.so)
    shopt -u nullglob
    if [ "${#GALLIUM_MODULES[@]}" -ne 1 ]; then
        echo "Unable to identify exactly one Mesa Gallium megadriver for Lima." >&2
        printf 'Found module: %s\\n' "${GALLIUM_MODULES[@]}" >&2
        find "$OUTPUT/target/usr/lib" -maxdepth 3 \\( -name '*gallium*' -o -name '*lima*' -o -name '*dri*' \\) -print >&2 || true
        exit 1
    fi
    mkdir -p "$(dirname "$LIMA_DRI")"
    ln -sfn "../$(basename "${GALLIUM_MODULES[0]}")" "$LIMA_DRI"
    echo "Created Mesa Lima DRI alias: $LIMA_DRI -> $(readlink "$LIMA_DRI")"
fi

require_path() {
    local description="$1"
    local path="$2"
    local kind="$3"
    case "$kind" in
        executable) [ -x "$path" ] ;;
        file) [ -f "$path" ] ;;
        directory) [ -d "$path" ] ;;
        *) echo "Internal CI error: unknown path check '$kind'." >&2; exit 1 ;;
    esac || {
        echo "Required $kind missing: $description ($path)" >&2
        echo "--- relevant target files ---" >&2
        find "$OUTPUT/target/usr" -maxdepth 4 \\( -name '*a33*' -o -name '*imgui*' -o -name '*glmark*' -o -name '*gallium*' -o -name '*lima*' \\) -print >&2 || true
        exit 1
    }
    echo "Verified $description: $path"
}

require_path "A33PM executable" "$OUTPUT/target/usr/bin/a33-performance-manager" executable
require_path "Dear ImGui shared library" "$OUTPUT/target/usr/lib/libimgui.so" file
require_path "glmark2 EGL surfaceless executable" "$OUTPUT/target/usr/bin/glmark2-es2-null" executable
require_path "glmark2 data assets" "$OUTPUT/target/usr/share/glmark2" directory
require_path "Mesa Lima DRI module/megadriver alias" "$LIMA_DRI" file
LIMA_DRI_REAL="$(readlink -f "$LIMA_DRI")"
case "$LIMA_DRI_REAL" in
    "$OUTPUT/target/usr/lib/"libgallium-*.so|"$OUTPUT/target/usr/lib/dri/lima_dri.so")
        ;;
    *)
        echo "Unexpected Lima DRI module target: $LIMA_DRI_REAL" >&2
        exit 1
        ;;
esac

MESA_VERSION="$(sed -n 's/^MESA3D_VERSION = //p' "$BUILDROOT/package/mesa3d/mesa3d.mk" | head -n 1)"
GLMARK2_VERSION="$(sed -n 's/^GLMARK2_VERSION = //p' "$GLMARK_MK" | head -n 1)"
BUILDROOT_SHA="$(git -C "$BUILDROOT" rev-parse HEAD)"
{
    echo "Buildroot commit: $BUILDROOT_SHA"
    echo "Mesa version: ${MESA_VERSION:-unknown}"
    echo "glmark2 version: ${GLMARK2_VERSION:-unknown}"
    echo "glmark2 upstream commit: $GLMARK2_UPSTREAM_SHA"
    echo "Lima DRI module: $LIMA_DRI"
    echo "Lima DRI resolved target: $LIMA_DRI_REAL"
    sha256sum "$OUTPUT/target/usr/bin/glmark2-es2-null"
    sha256sum "$OUTPUT/target/usr/lib/dri/lima_dri.so"
    sha256sum "$LIMA_DRI_REAL"
} > "$OUTPUT/a33pm-graphics-build-info.txt"
test -s "$OUTPUT/a33pm-graphics-build-info.txt"

echo "A33PM, glmark2 null-glesv2 and Mesa Lima DRI runtime verified."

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
