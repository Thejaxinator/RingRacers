# Dr. Robotnik's Ring Racers — iOS Port (arm64)

This guide covers building, packaging, and installing the unsigned iOS (`arm64`, iOS 15.0+) port of **Dr. Robotnik's Ring Racers**.

## Architecture Highlights
- **Renderer**: Software renderer blitted through `Gl2Rhi` adapted for **OpenGL ES 2.0** (`SRB2_RHI_GLES2`) with automatic GLSL 120 → GLSL ES 100 shader translation and iOS UIKit default FBO (`default_fbo_`) preservation. Legacy desktop OpenGL (`HWRENDER`) and Discord RPC (`SRB2_CONFIG_ENABLE_DISCORDRPC`) are disabled cleanly behind `IOS` / `SRB2_IOS` guards.
- **Static Dependencies**: All third-party libraries (`SDL3`, `curl`, `zlib`, `libpng`, `opus`) are statically linked via `vcpkg` using the `arm64-ios` triplet—no external `.dylib` loading at runtime.
- **Audio & Lifecycle**: `AVAudioSession` (`AVAudioSessionCategoryPlayback`) is configured before SDL3 audio startup with interruption/route-change observers. SDL3 iOS lifecycle events (`SDL_EVENT_WILL_ENTER_BACKGROUND`, `SDL_EVENT_DID_ENTER_FOREGROUND`, `SDL_EVENT_LOW_MEMORY`, `SDL_EVENT_TERMINATING`) pause rendering/audio and flush configs safely.
- **Controls**: Full MFi / Bluetooth controller support via SDL3 Gamepad + `GameController.framework`, plus a native UIKit pass-through touch overlay tailored to Ring Racers (`GO`, `DRIFT`, `ITEM`, `BRAKE`, `RING`, `LOOK`, `MENU`, `CHAT`, `KB`, and analog/D-pad steering) that respects safe-area insets and auto-hides whenever a physical controller is connected.

## Build Prerequisites (macOS)
- macOS with **Xcode 15+** and the iOS (`iphoneos`) SDK installed
- **CMake 3.28+**, **Ninja**, and **pkg-config** (`brew install cmake ninja pkg-config`)
- **vcpkg** with `VCPKG_ROOT` set in your environment

## Building Locally (Unsigned `.ipa`)

### Option A: Xcode Generator (Recommended for `.app` Bundle)
```bash
cmake --preset xcode-arm64_ios_vcpkg-release
cmake --build --preset xcode-arm64_ios_vcpkg-release -- \
  -sdk iphoneos -arch arm64 \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
```

### Option B: Ninja Generator
```bash
cmake --preset ninja-arm64_ios_vcpkg-release
cmake --build --preset ninja-arm64_ios_vcpkg-release
```

### Packaging into `RingRacers-iOS.ipa`
```bash
mkdir -p ipa_staging/Payload
cp -R build/xcode-arm64_ios_vcpkg-release/RelWithDebInfo-iphoneos/RingRacers.app ipa_staging/Payload/
(cd ipa_staging && zip -r -9 ../RingRacers-iOS.ipa Payload)
```

## CI/CD (GitHub Actions)
The included workflow (`.github/workflows/ios-build.yml`) runs on `macos-latest`, caches `vcpkg` `arm64-ios` binaries, compiles `RingRacers.app` with `CODE_SIGNING_ALLOWED=NO`, and uploads `RingRacers-iOS.ipa` as a downloadable build artifact.

## Installing Game Assets via the iOS Files App
Copyrighted game assets are **not** bundled inside the `.ipa`. Both `srb2home` and `srb2waddir` map directly to the app's `Documents/` directory (`UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` are enabled).

1. Sideload `RingRacers-iOS.ipa` using AltStore, SideStore, Sideloadly, or TrollStore.
2. Launch **Ring Racers** once so iOS creates its `Documents/` folder (a prompt will confirm that `bios.pk3` is missing).
3. Open the **iOS Files app** → **On My iPhone** (or **On My iPad**) → **Ring Racers**.
4. Copy the official Dr. Robotnik's Ring Racers assets (`bios.pk3`, `patch.pk3`, and the entire `data/` folder) into the **Ring Racers** folder.
5. Optional: Place custom mods/tracks in **Ring Racers → addons/**.
6. Relaunch **Ring Racers**.
