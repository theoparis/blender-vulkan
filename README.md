# blender-vulkan

Blender built with the experimental **Cycles Vulkan compute backend** from
[Isaac-Duarte/cycles](https://github.com/Isaac-Duarte/cycles) (`vulkan-backend` branch),
on top of a pinned upstream Blender commit.

## Pins

| Component | Source | Commit |
|---|---|---|
| Blender | `https://projects.blender.org/blender/blender.git` (also mirrored at `github.com/blender/blender`) | `3744940972df435f7006b3df368e88069c03c223` |
| Cycles Vulkan backend | `https://github.com/Isaac-Duarte/cycles` (`vulkan-backend`) | `66b1f760b944006be87474daa5535b632c8f94e0` |

`cycles-vulkan.patch` applies the Cycles fork's Vulkan backend onto the pinned
Blender tree and wires it into Blender's Cycles bridge (CMake option
`WITH_CYCLES_DEVICE_VULKAN`, `VULKAN` compute device in preferences and
`--cycles-device VULKAN`). Changes beyond a plain cherry-pick:

- Adapted to the pinned Cycles `KernelImageInfo`/`KernelImageTexture` layout
  (`extension_s`/`extension_t`, 8-bit fields) in `params.h` and the GLSL mirrors.
- 32-sampler table (S x T extension x filter) instead of 8.
- Replaced the hard requirement on `VK_EXT_shader_atomic_float`
  (`shaderBufferFloat32AtomicAdd`) with a portable compare-exchange float add,
  so it runs on RADV/RDNA2 as well.
- Fixed the Vulkan denoiser selection to use the actual `effective_denoiser_params`.

## Files

- `lfs-fetch.sh` — fetches the Git LFS assets Blender needs at runtime from
  projects.blender.org (GitHub's LFS endpoint has no objects for this mirror).
- `thorvg.diff` — Blender's patch for ThorVG (not in the Arch repos; built statically).
- `cycles-vulkan.patch` — combined Blender + Cycles Vulkan backend patch.
- `build-portable.sh` — builds a self-contained portable tarball distribution
  (`blender-5.4.0-alpha-linux-x64-vulkan.tar.zst`).
- `.github/workflows/build.yml` — CI building the portable tarball.

## Local build

Use the portable distribution (CI artifact `blender-vulkan-portable`):

```sh
tar --zstd -xf blender-5.4.0-alpha-linux-x64-vulkan.tar.zst
./blender-5.4.0-alpha-linux-x64-vulkan/blender
```

To build it locally, prepare the sources as in `.github/workflows/build.yml`
and run:

```sh
./build-portable.sh dist
```

The build needs ~30 GB disk and ~12 GB RAM; a 12-core machine takes ~10 minutes.

An Arch `PKGBUILD` can wrap a released tarball if a package is wanted.

### Run

```sh
./blender-5.4.0-alpha-linux-x64-vulkan/blender --cycles-device VULKAN --background hello.blend -o /tmp/out -f 1
```

or in the UI: Preferences -> Add-ons -> Cycles -> Compute Device Type -> **Vulkan**,
then Scene -> Render Properties -> Cycles -> Device -> GPU Compute.

The Vulkan device capability summary is printed by Cycles debug logging:

```sh
blender --background --debug-cycles --python-expr \
  "import _cycles; print(_cycles.get_device_types()); print([(d.name, d.type, d.id) for d in _cycles.available_devices('VULKAN')])"
```

## CI

`.github/workflows/build.yml` has one job (in an `archlinux:base-devel` container):
`portable-tarball` runs `build-portable.sh` and uploads
`blender-5.4.0-alpha-linux-x64-vulkan.tar.zst`.

## Notes

- Blender's Git LFS assets are fetched from projects.blender.org's LFS endpoint because the
  GitHub mirror does not serve them.
- Audio codecs (FFmpeg, libsndfile, PulseAudio, JACK) are enabled so packed `.m4a`/etc.
  sounds play; PipeWire is used through its PulseAudio compatibility layer
  (`WITH_PIPEWIRE=OFF`, matching Arch's Blender package).
- Software Vulkan (e.g. lavapipe) is skipped unless `CYCLES_VULKAN_ALLOW_CPU=1`.
- `CYCLES_VULKAN_HWRT=0` forces the BVH2 path instead of hardware ray tracing.
