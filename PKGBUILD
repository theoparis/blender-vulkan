# Maintainer: local test build
#
# Blender built with the experimental Cycles Vulkan compute backend from
# https://github.com/Isaac-Duarte/cycles (branch vulkan-backend), applied
# on top of a pinned upstream Blender commit.
#
# Upstream Blender pin:
#   3744940972df435f7006b3df368e88069c03c223
# Cycles Vulkan fork pin (vulkan-backend):
#   66b1f760b944006be87474daa5535b632c8f94e0

_blender_commit=3744940972df435f7006b3df368e88069c03c223

pkgname=blender-vulkan-git
pkgver=5.4.0.alpha
pkgrel=1
pkgdesc="A fully integrated 3D graphics creation suite (with Cycles Vulkan compute backend)"
arch=('x86_64')
url="https://www.blender.org"
license=('GPL-3.0-or-later')
depends=(
  'alsa-lib'
  'bash'
  'desktop-file-utils'
  'ffmpeg'
  'hicolor-icon-theme'
  'jack'
  'libgl'
  'libpipewire'
  'libpulse'
  'libsndfile'
  'shared-mime-info'
  'xdg-utils'
)
makedepends=(
  'alembic'
  'cmake'
  'curl'
  'eigen'
  'embree'
  'expat'
  'ffmpeg'
  'fftw'
  'fmt'
  'freetype2'
  'git'
  'glew'
  'glslang'
  'imath'
  'libharu'
  'libjpeg-turbo'
  'libpng'
  'libspnav'
  'libtiff'
  'libwebp'
  'libx11'
  'libxfixes'
  'libxi'
  'libxkbcommon'
  'libxrender'
  'libxxf86vm'
  'manifold'
  'materialx'
  'meson'
  'mold'
  'ninja'
  'onetbb'
  'openal'
  'opencolorio'
  'openexr'
  'openimagedenoise'
  'openimageio'
  'openjpeg2'
  'openpgl'
  'openshadinglanguage'
  'opensubdiv'
  'openvdb'
  'potrace'
  'pugixml'
  'pystring'
  'python'
  'shaderc'
  'spirv-tools'
  'usd'
  'vulkan-headers'
  'vulkan-icd-loader'
  'wayland-protocols'
  'yaml-cpp'
)
optdepends=(
  'vulkan-radeon: Vulkan backend on AMD GPUs'
  'vulkan-intel: Vulkan backend on Intel GPUs'
  'nvidia-utils: Vulkan backend on NVIDIA GPUs'
)
options=('!lto')
conflicts=('blender')
provides=('blender')
source=(
  "blender-${_blender_commit}.tar.gz::https://github.com/blender/blender/archive/3744940972df435f7006b3df368e88069c03c223.tar.gz"
  'thorvg-1.0.3.tar.xz::https://github.com/thorvg/thorvg/releases/download/v1.0.3/thorvg-1.0.3.tar.xz'
  'thorvg.diff'
  'cycles-vulkan.patch'
  'lfs-fetch.sh'
)
sha256sums=(
  '0d04ee12295a1a1e608a048e7e89c092358f1c0f0e061012214462bbd5fb0110'
  'c47ad3cc793d2b251dd0828b65d64cae941bbb4c6cd04a793185d3594a92b34f'
  'c27e191fcc02cc80729fdd2b0d4166316aaa75c21804e338f9cbe8b8ce8a71c5'
  'd4e2273c1ca958eba319bb4f95f0467230b1de538b783c22c26a2a28cbb712b1'
  '932da068660606e3e132bb488f9fd9197d005577a079a4927bf26d276f9a4ea2'
)

_get_pyver() {
  python -c 'import sys; print(str(sys.version_info[0]) + "." + str(sys.version_info[1]))'
}

prepare() {
  cd "blender-${_blender_commit}"

  # Apply the Cycles Vulkan backend (fork branch vulkan-backend, rebased onto
  # the pinned Blender Cycles tree).
  if [ ! -f .vulkan-patch-applied ]; then
    patch -Np1 -i ../cycles-vulkan.patch
    touch .vulkan-patch-applied
  fi

  # Remove ThorVG's replacement of the global operator new/delete (matches
  # Blender's own build_environment patch).
  if [ ! -f ../thorvg-1.0.3/.thorvg-patch-applied ]; then
    patch -Np1 -d ../thorvg-1.0.3 < ../thorvg.diff
    touch ../thorvg-1.0.3/.thorvg-patch-applied
  fi

  # Fetch the Git LFS assets needed at runtime (startup blend, icons, color
  # management, studio lights, bundled Python modules). GitHub's LFS endpoint
  # does not serve these objects for this mirror, so they are pulled from
  # projects.blender.org's LFS endpoint instead.
  bash ../lfs-fetch.sh .
}

build() {
  # ThorVG is not in the Arch repositories; build it statically with the same
  # options Blender's own build_environment uses (svg loader only).
  if [ ! -f "${srcdir}/thorvg-build/build.ninja" ]; then
    meson setup \
      --prefix "${srcdir}/thorvg-install" \
      --libdir lib \
      --default-library static \
      --buildtype release \
      -Dloaders=svg \
      -Dextra= \
      "${srcdir}/thorvg-build" \
      "${srcdir}/thorvg-1.0.3"
  fi
  ninja -C "${srcdir}/thorvg-build" -j "$(nproc)"
  ninja -C "${srcdir}/thorvg-build" install

  cd "blender-${_blender_commit}"

  local cmake_options=(
    -B build
    -G Ninja
    -S .
    -D CMAKE_BUILD_TYPE=Release
    -D CMAKE_INSTALL_PREFIX=/usr
    -D PYTHON_VERSION="$(_get_pyver)"
    -D THORVG_ROOT_DIR="${srcdir}/thorvg-install"
    -D WITH_INSTALL_PORTABLE=OFF
    -D WITH_PYTHON_INSTALL=OFF
    -D WITH_LINKER_MOLD=ON
    -D WITH_GHOST_WAYLAND=ON
    -D WITH_GHOST_X11=ON
    -D WITH_SYSTEM_GFLAGS=ON
    -D WITH_SYSTEM_GLOG=ON
    -D WITH_TBB=ON
    # Cycles: Vulkan compute backend on, other GPU backends off.
    -D WITH_CYCLES=ON
    -D WITH_CYCLES_DEVICE_VULKAN=ON
    -D WITH_CYCLES_DEVICE_CUDA=OFF
    -D WITH_CYCLES_DEVICE_OPTIX=OFF
    -D WITH_CYCLES_DEVICE_HIP=OFF
    -D WITH_CYCLES_DEVICE_HIPRT=OFF
    -D WITH_CYCLES_DEVICE_ONEAPI=OFF
    -D WITH_CYCLES_CUDA_BINARIES=OFF
    -D WITH_CYCLES_HIP_BINARIES=OFF
    -D WITH_CYCLES_ONEAPI_BINARIES=OFF
    -D WITH_CYCLES_OSL=OFF
    -D WITH_CYCLES_PATH_GUIDING=OFF
    -D WITH_CYCLES_PARALLEL_DEVICE_KERNEL_BUILD=ON
    -D WITH_OPENIMAGEDENOISE=ON
    -D WITH_EMBREE=ON
    -D WITH_USD=OFF
    -D WITH_ALEMBIC=OFF
    -D WITH_MATERIALX=OFF
    -D WITH_OPENVDB=OFF
    -D WITH_NANOVDB=OFF
    -D WITH_OPENSUBDIV=OFF
    -D WITH_DRACO=OFF
    -D WITH_FREESTYLE=OFF
    -D WITH_HARU=OFF
    -D WITH_POTRACE=OFF
    -D WITH_GMP=OFF
    -D WITH_MANIFOLD=OFF
    -D WITH_MOD_FLUID=OFF
    -D WITH_XR_OPENXR=OFF
    -D WITH_JOLT=OFF
    -D WITH_LIBMV=OFF
    -D WITH_QUADRIFLOW=OFF
    -D WITH_UV_SLIM=OFF
    -D WITH_OPENAL=OFF
    -D WITH_FFMPEG=ON
    -D WITH_CODEC_FFMPEG=ON
    -D WITH_CODEC_SNDFILE=ON
    -D WITH_JACK=ON
    -D WITH_JACK_DYNLOAD=ON
    -D WITH_PULSEAUDIO=ON
    -D WITH_PULSEAUDIO_DYNLOAD=ON
    -D WITH_PIPEWIRE=OFF
    -D WITH_PIPEWIRE_DYNLOAD=ON
    -D WITH_FFTW3=OFF
    -D WITH_IMAGE_OPENJPEG=OFF
    -D WITH_PYTHON_SAFETY=OFF
    -D WITH_FRIBIDI=OFF
    -D WITH_HARFBUZZ=OFF
  )

  cmake "${cmake_options[@]}"
  cmake --build build
}

package() {
  cd "blender-${_blender_commit}"

  DESTDIR="${pkgdir}" cmake --install build

  install -Dm644 release/freedesktop/org.blender.Blender.metainfo.xml \
    "${pkgdir}/usr/share/metainfo/org.blender.Blender.metainfo.xml"

  install -Dm644 release/license/licenses.json \
    "${pkgdir}/usr/share/licenses/${pkgname}/licenses.json"
  if [ -f release/license/license.md ]; then
    install -Dm644 release/license/license.md \
      "${pkgdir}/usr/share/licenses/${pkgname}/license.md"
  fi
  install -Dm644 release/license/spdx/* \
    -t "${pkgdir}/usr/share/licenses/${pkgname}/spdx/"
  if [ -d release/license/others ]; then
    install -Dm644 release/license/others/* \
      -t "${pkgdir}/usr/share/licenses/${pkgname}/others/"
  fi
}
