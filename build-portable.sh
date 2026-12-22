#!/bin/bash
# Build a self-contained, portable Blender distribution with the Cycles Vulkan
# compute backend (for sharing / testing outside a package manager).
#
# Usage: build-portable.sh [output_dir]
#   output_dir defaults to ./dist
#
# Requires a prepared Blender source tree (Blender pinned commit + cycles-vulkan.patch
# applied + LFS assets fetched), see .github/workflows/build.yml.
#
# Environment:
#   BLENDER_SRC   path to prepared Blender source tree (default: src/blender-<commit>)
#   THORVG_SRC    path to extracted ThorVG 1.0.3 source (default: src/thorvg-1.0.3)
#   JOBS           build parallelism (default: nproc)
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
blender_commit=3744940972df435f7006b3df368e88069c03c223

out_dir="${1:-${script_dir}/dist}"
blender_src="${BLENDER_SRC:-${script_dir}/src/blender-${blender_commit}}"
thorvg_src="${THORVG_SRC:-${script_dir}/src/thorvg-1.0.3}"
jobs="${JOBS:-$(nproc)}"
dist_name="blender-5.4.0-alpha-linux-x64-vulkan"

if [ ! -d "$blender_src/intern/cycles/device/vulkan" ]; then
  echo "error: prepared Blender source with Vulkan backend not found at: $blender_src" >&2
  echo "       see .github/workflows/build.yml for how the source tree is prepared" >&2
  exit 1
fi
if [ ! -d "$thorvg_src" ]; then
  echo "error: ThorVG source not found at: $thorvg_src" >&2
  exit 1
fi

# Meson/CMake require absolute paths for prefix/source dirs; resolve relative
# arguments (e.g. `./build-portable.sh dist`) before passing them on.
mkdir -p "$out_dir"
out_dir="$(cd "$out_dir" && pwd)"
blender_src="$(cd "$blender_src" && pwd)"
thorvg_src="$(cd "$thorvg_src" && pwd)"

# 1. Build static ThorVG (svg loader only), matching Blender's build_environment.
thorvg_prefix="${out_dir}/thorvg-install"
if [ ! -f "${thorvg_prefix}/lib/libthorvg-1.a" ]; then
  if [ ! -f "${out_dir}/thorvg-build/build.ninja" ]; then
    meson setup \
      --prefix "$thorvg_prefix" \
      --libdir lib \
      --default-library static \
      --buildtype release \
      -Dloaders=svg \
      -Dextra= \
      "${out_dir}/thorvg-build" \
      "$thorvg_src"
  fi
  ninja -C "${out_dir}/thorvg-build" -j "$jobs"
  ninja -C "${out_dir}/thorvg-build" install
fi

# 2. Configure & build Blender in portable mode with embedded system Python.
pyver="$(python -c 'import sys; print(str(sys.version_info[0]) + "." + str(sys.version_info[1]))')"
build_dir="${out_dir}/build-portable"
install_prefix="${out_dir}/${dist_name}"

cmake -B "$build_dir" -G Ninja -S "$blender_src" \
  -D CMAKE_BUILD_TYPE=Release \
  -D CMAKE_INSTALL_PREFIX="$install_prefix" \
  -D PYTHON_VERSION="$pyver" \
  -D THORVG_ROOT_DIR="$thorvg_prefix" \
  -D WITH_INSTALL_PORTABLE=ON \
  -D WITH_PYTHON_INSTALL=ON \
  -D WITH_PYTHON_INSTALL_NUMPY=ON \
  -D WITH_PYTHON_INSTALL_REQUESTS=ON \
  -D WITH_PYTHON_INSTALL_ZSTANDARD=OFF \
  -D WITH_LINKER_MOLD=ON \
  -D WITH_GHOST_WAYLAND=ON \
  -D WITH_GHOST_X11=ON \
  -D WITH_SYSTEM_GFLAGS=ON \
  -D WITH_SYSTEM_GLOG=ON \
  -D WITH_TBB=ON \
  -D WITH_CYCLES=ON \
  -D WITH_CYCLES_DEVICE_VULKAN=ON \
  -D WITH_CYCLES_DEVICE_CUDA=OFF \
  -D WITH_CYCLES_DEVICE_OPTIX=OFF \
  -D WITH_CYCLES_DEVICE_HIP=OFF \
  -D WITH_CYCLES_DEVICE_HIPRT=OFF \
  -D WITH_CYCLES_DEVICE_ONEAPI=OFF \
  -D WITH_CYCLES_CUDA_BINARIES=OFF \
  -D WITH_CYCLES_HIP_BINARIES=OFF \
  -D WITH_CYCLES_ONEAPI_BINARIES=OFF \
  -D WITH_CYCLES_OSL=OFF \
  -D WITH_CYCLES_PATH_GUIDING=OFF \
  -D WITH_CYCLES_PARALLEL_DEVICE_KERNEL_BUILD=ON \
  -D WITH_OPENIMAGEDENOISE=ON \
  -D WITH_EMBREE=ON \
  -D WITH_USD=OFF \
  -D WITH_ALEMBIC=OFF \
  -D WITH_MATERIALX=OFF \
  -D WITH_OPENVDB=OFF \
  -D WITH_NANOVDB=OFF \
  -D WITH_OPENSUBDIV=OFF \
  -D WITH_DRACO=OFF \
  -D WITH_FREESTYLE=OFF \
  -D WITH_HARU=OFF \
  -D WITH_POTRACE=OFF \
  -D WITH_GMP=OFF \
  -D WITH_MANIFOLD=OFF \
  -D WITH_MOD_FLUID=OFF \
  -D WITH_XR_OPENXR=OFF \
  -D WITH_JOLT=OFF \
  -D WITH_LIBMV=OFF \
  -D WITH_QUADRIFLOW=OFF \
  -D WITH_UV_SLIM=OFF \
  -D WITH_OPENAL=OFF \
  -D WITH_FFMPEG=ON \
  -D WITH_CODEC_FFMPEG=ON \
  -D WITH_CODEC_SNDFILE=ON \
  -D WITH_JACK=ON \
  -D WITH_JACK_DYNLOAD=ON \
  -D WITH_PULSEAUDIO=ON \
  -D WITH_PULSEAUDIO_DYNLOAD=ON \
  -D WITH_PIPEWIRE=OFF \
  -D WITH_PIPEWIRE_DYNLOAD=ON \
  -D WITH_FFTW3=OFF \
  -D WITH_IMAGE_OPENJPEG=OFF \
  -D WITH_PYTHON_SAFETY=OFF \
  -D WITH_FRIBIDI=OFF \
  -D WITH_HARFBUZZ=OFF

cmake --build "$build_dir" -j "$jobs"
cmake --install "$build_dir"

# 3. Package as a tarball.
tarball="${out_dir}/${dist_name}.tar.zst"
tar -C "$out_dir" -I "zstd -T0 -19" -cf "$tarball" "$dist_name"
echo "Portable distribution: $tarball"
