# CMake Toolchain File for iOS arm64 (iphoneos, minimum iOS 15.0)
# Designed to be chainloaded by vcpkg via VCPKG_CHAINLOAD_TOOLCHAIN_FILE
# or used standalone with -DCMAKE_TOOLCHAIN_FILE=cmake/ios-arm64.toolchain.cmake

set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_OSX_SYSROOT iphoneos CACHE STRING "iOS SDK sysroot")
set(CMAKE_OSX_ARCHITECTURES "arm64" CACHE STRING "iOS target architecture")
set(CMAKE_OSX_DEPLOYMENT_TARGET "15.0" CACHE STRING "Minimum iOS deployment target")

set(IOS TRUE)
set(APPLE TRUE)

# Static dependency resolution for iOS (no external .dylib loading at runtime)
set(BUILD_SHARED_LIBS OFF CACHE BOOL "Build static libraries on iOS")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

# Disable code signing for unsigned sideloading .ipa builds
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED "NO" CACHE STRING "")
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED "NO" CACHE STRING "")
set(CMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "" CACHE STRING "")
set(CMAKE_XCODE_ATTRIBUTE_ENABLE_BITCODE "NO" CACHE STRING "")

# Ensure Clang targets arm64-apple-ios15.0 with NEON/ARM64 optimizations
set(CMAKE_C_FLAGS_INIT "-arch arm64 -mios-version-min=${CMAKE_OSX_DEPLOYMENT_TARGET} -fobjc-arc")
set(CMAKE_CXX_FLAGS_INIT "-arch arm64 -mios-version-min=${CMAKE_OSX_DEPLOYMENT_TARGET}")
set(CMAKE_OBJC_FLAGS_INIT "-arch arm64 -mios-version-min=${CMAKE_OSX_DEPLOYMENT_TARGET} -fobjc-arc")
set(CMAKE_OBJCXX_FLAGS_INIT "-arch arm64 -mios-version-min=${CMAKE_OSX_DEPLOYMENT_TARGET} -fobjc-arc")
