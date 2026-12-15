# CRT Player for Pixel 10

An Android video player for local files that also works as a Stremio external player. Every frame is drawn through CRT shaders, tuned for the Google Pixel 10 (Tensor G5, PowerVR DXT-48-1536 GPU, 1080 × 2424 panel). It has two shader engines:

- **CRT-Royale, the original code** (default): TroggleMonkey's 12-pass shader from libretro, run through a RetroArch-compatible preset runner. See section 4.
- **A built-in, lighter pipeline** with five more presets, also used if Royale can't start.

![CRT-Royale running in the app's pipeline](docs/royale-curved.jpg)

*CRT-Royale's own passes and phosphor-mask textures at Pixel 10 resolution, with Royale's spherical curvature (`geom_mode 1`). Rendered by the same GLES shader files the app ships, on a desktop software GPU.*

![Built-in presets](docs/preview-presets.jpg)

*The five built-in presets, with 1:1 zooms inset. Phone screens will look different, especially the mask (see "What you'll miss").*

---

## 1. Build the debug APK

**Status:** I couldn't compile this project in the environment I wrote it in, because there was no Android SDK and no network access for Gradle. Here is what I did check:

- Every shader compiles and renders on a GLES 3.2 driver (Mesa).
- The Kotlin has no syntax errors when run through the Kotlin compiler.
- The XML and JSON files parse.
- The Gradle setup uses versions confirmed to exist and to be compatible: AGP 8.11.1 with Gradle 8.14.3, compileSdk 36, and Media3 1.8.0.

The first real compile will happen on your machine or on GitHub. If it reports an error, send it to me.

The APK is signed with the SDK's debug key, so no release keystore is needed.

### Option A: on a computer (Windows, macOS or Linux)

1. Install **Android Studio** (it includes JDK 17+ and the Android SDK). Open the `CrtPlayer` folder once and let it sync. That installs SDK platform 36 automatically.
   - Command line only: install JDK 17+ and the Android command-line tools, then set `ANDROID_HOME`, or create `local.properties` containing `sdk.dir=/path/to/Android/sdk`.
2. Build:
   ```bash
   cd CrtPlayer
   ./gradlew assembleDebug          # Windows: gradlew.bat assembleDebug
   ```
3. The APK is written to:
   ```
   app/build/outputs/apk/debug/app-debug.apk
   ```

### Option B: no computer, using GitHub Actions

1. Create a GitHub repository and upload this folder. The workflow is already included at `.github/workflows/build-debug-apk.yml`.
2. Open the repo's **Actions** tab, then the latest **Build debug APK** run, then **Artifacts**, then **CrtPlayer-debug-apk**. Download it on your phone and unzip it to get `app-debug.apk`.

## 2. Install on the Pixel 10

**From the phone (sideload):**

1. Open `app-debug.apk` in the Files app.
2. When asked, allow **Install unknown apps** for Files, then tap Install.
3. Play Protect may warn that the app is unknown. Choose **More details**, then **Install anyway**. This is expected for a debug build you made yourself.

**With adb:**

1. On the phone, go to Settings › About phone and tap Build number 7 times.
2. Go to Settings › System › Developer options and turn on **USB debugging**.
3. Connect the phone and run:
   ```bash
   adb install -r app/build/outputs/apk/debug/app-debug.apk
   ```

## 3. Use it

- **Local files:** open CRT Player and tap **Open a video on this phone**. You can also use Share › CRT Player from Photos or Files.
- **Stremio:** go to Settings › Player › *Play in external player* and pick **"Let Android choose"**. Then pick a stream and choose **CRT Player**. Tap **Always** to skip the prompt next time. The *M3U Playlist* option works too.
- **In the player:** tap the screen to show the controls.
  - **Preset** cycles: **Royale curved** (default), **Royale flat** (Royale's stock settings), **Royale fast** (Royale's own fake-bloom preset), then the built-in Trinitron, Consumer TV, PVM 240p, Shadow mask and Battery saver.
  - **CRT: on/off** switches to the plain video so you can compare.
  - **Tune** opens sliders for scanlines, mask strength and size, curvature, glow, brightness, and the max-screen-brightness switch. For Royale presets they drive Royale's own parameters (`geom_radius`, `diffusion_weight`, `halation_weight`, `mask_triad_size_desired`). Mask strength applies to built-in presets only, because Royale's mask comes from its texture images.

---

## 4. Design choices

| Choice | Why |
|---|---|
| **Player: Media3 ExoPlayer 1.8** | Uses the Pixel's hardware decoders through MediaCodec, including 10-bit HEVC and AV1. Handles HLS, DASH, progressive HTTP, `content://` files, request headers and sidecar subtitles. It can also decode straight into a GPU texture. libmpv/VLC would add software decoding for DTS/TrueHD audio, but they need native builds and hand frames to the GPU less cleanly. |
| **Rendering: OpenGL ES 3.2, not Vulkan** | (1) Decoded frames reach the shader with no copies through `SurfaceTexture` → `GL_TEXTURE_EXTERNAL_OES`. Doing the same in Vulkan needs AHardwareBuffer import plus YCbCr sampler conversion, and that is extra driver surface to get wrong. (2) The Pixel 10's PowerVR Vulkan driver has documented regressions; reviewers found some workloads slower under Vulkan than OpenGL. (3) This workload is a few full-screen passes, so Vulkan's main advantage, low CPU overhead per draw call, doesn't apply. The GPU-side cost would be identical. |
| **Architecture** | Plain `Activity` classes with no framework, and a `GLSurfaceView` that draws **only when a new video frame arrives**, so the GPU idles between film frames. Each frame's vsync-aligned release time from ExoPlayer is passed to `eglPresentationTimeANDROID`. `Surface.setFrameRate` lets the panel pick a rate the video divides into evenly (24p → 120 Hz). Subtitles are drawn crisp on top of the CRT image. |

### CRT-Royale, the original code

The app runs libretro's `crt-royale.glslp` (12 passes) and `crt-royale-fake-bloom.glslp` (9 passes). It uses TroggleMonkey's shader code and his six phosphor-mask texture images.

- **How it runs.** `RetroShaderChain.kt` reproduces what RetroArch's GLSL driver does around a preset: the `VertexCoord`/`TexCoord` quad, `Texture`/`TextureSize`/`InputSize`/`OutputSize`/`FrameCount`, `PassPrevN` aliases, mask lookup textures, source/viewport/absolute pass scaling, sRGB framebuffers, mipmapped inputs and wrap modes. Royale's settings are live uniforms (RetroArch's `PARAMETER_UNIFORM` mode), filled with Royale's own defaults.
- **Why the files had to be converted.** Libretro's GLSL Royale was written for desktop OpenGL and doesn't compile on Android's OpenGL ES. It gives global variables non-constant starting values, which ES forbids. That's why RetroArch on Android normally runs Royale through Vulkan instead. `tools/royale_gles.py` fixes this mechanically:
  1. It runs each pass through a C preprocessor once per shader stage, using the macros a GLES 3 RetroArch build would see.
  2. It moves each offending initial value into an init function that `main()` calls first.
  No maths is changed. All 24 shader stages then compile and link on GLES 3.2.
- **Two settings changed from stock** (`tools/royale_build.py`):
  - `interlace_detect = false`. Royale treats input taller than 288 lines as interlaced, which would make film flicker field by field.
  - `geom_max_aspect_ratio = 16/9`, for a widescreen tube. Royale's mask-resize scale works out to the same 0.0625 either way.
  - The "Royale curved" preset also turns on Royale's spherical geometry, `geom_mode 1`.
- **Input.** The app's first pass downsamples the video to a gamma-encoded CRT raster (640×360 on the Pixel 10, 3 px per scanline). That's the "Original" frame Royale expects from a game console core.
- **Source.** Royale's untouched originals are in `third_party/crt-royale/`. Regenerate the app's copies with `python3 tools/royale_build.py <glsl-shaders checkout> app/src/main/assets/royale`; the output matches the shipped files byte for byte. Preview on a computer with `python3 tools/retro_runner.py frame.png app/src/main/assets/royale/royale.json out.png --set=geom_mode_runtime=1`.
- **Cost.** Royale runs five passes at full screen resolution, against one for the built-in pipeline. On a desktop software renderer it took about 3× as long per frame as the built-in pipeline. My unmeasured estimate is that it's comfortable at 24–30 fps on the Pixel 10's GPU, and the heaviest load at 60 fps. When the phone reports it's getting warm, the app switches from full Royale to Royale's fake-bloom preset.

### The built-in shader pipeline (Pixel 10 budget)

```
video ─P0 linearize→ 640×360 ─P1 h-beam→ 1920×360 ─┐
              └─blur→ 320×180 glow ─blur→ 80×45 halo ┴─FINAL→ 2424×1080 display
```

- **P0** converts the video to linear light and resamples it into the CRT's own line grid with a Gaussian filter (as in Royale's first pass). It also tone-maps HDR10 and HLG streams down to SDR.
- **P1** applies the horizontal beam spot and red/blue misconvergence.
- **Glow and halo** are two blur levels: a narrow one for glass diffusion and bloom, and a wide one for halation.
- **FINAL** does the rest in one pass:
  - **Scanlines:** a Royale-style energy-conserving Gaussian beam whose width grows with each colour channel's brightness, integrated over each pixel's height (erf) so the lines stay free of moiré under curvature.
  - **Halation**, then a **screen-space phosphor mask** with brightness compensation, then **diffusion and bloom**.
  - **Curvature:** a barrel warp with rounded, anti-aliased corners.
  - **Output:** a soft highlight roll-off, gamma 2.2, and dithering so dark gradients don't band on the OLED.

Only the final pass runs at full resolution, and it writes 8-bit output straight to the screen. On a tile-based GPU that means about one full-screen memory write per frame. Rough estimates, which I haven't measured on a device:

- **Compute:** about 0.5 GFLOP per frame. That's about 1–2% of the GPU's roughly 1.5 TFLOPS at 24–60 fps.
- **Memory traffic:** about 25 MB per frame, or under 2 GB/s.

**Line snapping:** 480 lines on a 1080-pixel panel means 2.25 pixels per line, and that produces visibly uneven scanlines. Presets therefore snap to a whole number of pixels per line: **360 lines × 3 px** on the Pixel 10, or 427 on a Pixel 10 Pro. Compare them in `docs/scanline-snapping.png`.

**Thermal fallback:** at `THERMAL_STATUS_MODERATE` the app switches automatically to a lite path. That path drops the halation passes, the erf integration and the misconvergence. Full quality returns when the phone cools.

To tune the shaders on a computer, run `python3 tools/harness.py frame.png trinitron out.png`. It needs Mesa EGL, numpy and opencv, and it renders the real shader files at Pixel 10 resolution.

---

## 5. What you'll miss out on

### Shader fidelity compared with desktop CRT-Royale

- **The Royale presets run Royale's own code**, converted mechanically so it compiles on GLES (see section 4). What you lose compared with desktop RetroArch:
  - **Interlacing.** It's switched off, which is deliberate for video.
  - **Phone resolution.** A 1080-pixel-tall panel and roughly 3-pixel phosphor triads limit what Royale can draw (see below).
  - **The slang version.** Royale's newer slang/Vulkan version and community variants, such as crt-royale-kurozumi, aren't included.
- **The built-in presets are a lighter re-implementation.** They keep Royale's core models: linear-light processing, the brightness-dependent energy-conserving beam, halation, diffusion, mask brightness compensation and bloom. They fold them into 6 passes. Here is what changes compared with Royale:
  - **Mask from photos vs. procedural mask.** Royale resamples phosphor-mask textures with Lanczos filtering, *on the tube surface*, so the mask curves with the glass. Here the mask is procedural and drawn in **screen space**, so its stripes stay straight at the curved edges. On a 1080-pixel panel a curved mask would cause bad moiré, so this is the right trade, but it is less physically correct.
  - **Bloom.** Royale computes bloom from the real light overflow at full resolution. Here bloom is estimated from a low-resolution blur, so small specular highlights don't bleed quite as precisely.
  - **Geometry.** Royale's geometry pass models sphere or cylinder tubes, tilt and multi-sample anti-aliasing. Here it's one barrel warp.
  - **Not included:** interlacing (no 480i combing or flicker, which is arguably good for film), phosphor afterglow (CRT-Guest-Advanced has it), NTSC composite artefacts (dot crawl, rainbows, chroma bleed), and bezel or glass reflections (Mega Bezel).
- **The panel is the real limit, not the GPU.**
  - **Resolution.** A 1080-pixel-tall screen can show about 360 clean scanlines. The finest RGB mask possible is 3 pixels per triad, so each "phosphor" is a single pixel. A 4K desktop monitor has twice the pixels to draw beam shape and phosphor structure.
  - **Subpixels.** The Pixel's OLED is most likely not an RGB-stripe layout, so single-pixel coloured stripes don't land on matching subpixels. It looks right at viewing distance but shows colour fringing up close. The 2- or 3-pixel mask sizes in Tune look cleaner but coarser.
  - **Brightness.** A real mask blocks about two-thirds of the light, and CRTs make up for it with very bright phosphor dots. This app compensates with gain, bloom and max screen brightness, but highlights still have less punch than a good CRT. It renders in SDR and doesn't use the panel's HDR headroom; that would be the next upgrade.
  - **Motion.** OLED holds each frame for its full duration, whereas a CRT flashes each frame briefly. A CRT's motion clarity can't be reproduced. Black-frame insertion at 120 Hz could approximate it for 60 fps content, at the cost of flicker and half the brightness. It isn't implemented.

### Being a Stremio external player

- **Fewer Stremio features.** You lose in-player stream and addon switching, next-episode autoplay, and Stremio's subtitle addons. You only get subtitles that are inside the file or that Stremio passes in the intent.
- **Continue Watching may not update.** The app returns its position in the formats MX Player and VLC use, but whether Stremio reads them isn't documented.
- **One extra tap.** CRT Player isn't one of Stremio's named players, so it goes through "Let Android choose".
- **Torrent streams can stall.** They come from Stremio's local server (`127.0.0.1:11470`). If Android throttles Stremio in the background, playback stalls.
- **Some audio plays silently.** The Pixel's built-in decoders don't handle **DTS, DTS-HD or TrueHD**. The app warns you when this happens. The fix is Media3's FFmpeg audio extension, which needs an NDK build; the app is already set up to use it.
- **Dolby Vision.** Profile 5 won't display correctly. Profile 8 plays its HDR10 base layer.
- **HDR is tone-mapped to SDR.** A CRT is an SDR device anyway, but the shader's mapping is an approximation.

### Local media

Files open through the system picker only. There's no library view, no remembered positions for local files, no playlists, no picture-in-picture and no background audio.

### Battery, heat and performance

- **The built-in shaders are cheap by design**, and the GPU only wakes once per video frame. A 24 fps film costs 24 GPU frames a second, not 120. **CRT-Royale is considerably heavier**, with five full-resolution passes per frame. Expect more heat and drain from it; "Royale fast" and the built-in presets are the battery-friendly options.
- **The biggest battery cost is the "max screen brightness" option**, which is on by default to offset mask dimming. Turn it off in Tune for long sessions. After that, the main costs are network streaming and decoding.
- **Heat.** Tensor G5's GPU is roughly Adreno 740 class. If the phone heats up during a long 4K HDR stream, the lite mode takes over automatically. I haven't measured battery drain or temperatures on a real Pixel 10, so treat these figures as estimates.

### Licensing

- **This app includes CRT-Royale's code and mask images**, © 2014 TroggleMonkey. They are licensed **GPL-2.0-or-later**: every source header says "version 2 of the License, or any later version", and `third_party/crt-royale/LICENSE.TXT` is the GPLv2. The two blur passes are from the same libretro collection.
- The whole app is licensed **GPL-3.0-or-later** (see `LICENSE`). That's allowed because Royale's "or any later version" covers GPLv3, and GPLv3 is compatible with Media3's Apache-2.0. Royale's copyright notices are kept in every converted file, and the unmodified originals plus the conversion scripts are in the repo, which covers the GPL's source requirement. The built-in shadow-mask pattern follows Timothy Lottes' public-domain shader.
- **What that means for you:**
  - Using it yourself carries no obligations.
  - If you **distribute** the APK, even for free, you must provide the source under the GPL.
  - You can't ship it as closed source or combine it with GPL-incompatible code.
- **Trademarks.** "Trinitron" and "PVM" are Sony trademarks used here only as descriptions. Rename the presets if you publish the app.
