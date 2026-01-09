Pod::Spec.new do |s|
  s.name         = "MPVKit"
  s.version      = "0.0.1"
  s.summary      = "MPVKit for iOS"
  s.description  = <<-DESC
                   MPVKit integration for Nuvio Streaming.
                   DESC
  s.homepage     = "https://github.com/mpvkit/MPVKit"
  s.license      = "LGPL"
  s.author       = { "Author" => "your@email.com" }
  s.platform     = :ios, "13.0"
  s.source       = { :path => "." }

  s.source_files  = "Sources/**/*.{h,m,swift}"
  s.exclude_files = "Sources/BuildScripts/**/*"

  s.swift_version = "5.0"

  s.dependency "React-Core"
  
  s.static_framework = true

  # MPVKit depends on several frameworks that are downloaded via 'make build'
  # and placed in dist/release (or inside xcframework subdirectory).
  # We assume the user has run `make build platform=ios`
  s.vendored_frameworks = "dist/release/xcframework/*.xcframework"

  # libmpv is built with libass enabled, but the resulting Libmpv.xcframework
  # does not embed libass symbols inside the binary. We must link libass (and
  # its dependencies) explicitly for both device and simulator builds.
  #
  # These are produced by `make build` under dist/<libname>/(ios|isimulator)/...
  s.pod_target_xcconfig = {
    # Headers (arch-independent enough for our usage)
    'HEADER_SEARCH_PATHS' => '$(inherited) ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libass/ios/thin/arm64/include" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfreetype/ios/thin/arm64/include" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfribidi/ios/thin/arm64/include" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libharfbuzz/ios/thin/arm64/include" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libunibreak/ios/thin/arm64/include"',

    # Libraries (device)
    'LIBRARY_SEARCH_PATHS[sdk=iphoneos*]' => '$(inherited) ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libass/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/lcms2/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libdav1d/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libplacebo/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libshaderc/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libdovi/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libuavs3d/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libuchardet/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libluajit/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfreetype/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfribidi/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libharfbuzz/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libunibreak/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/release/FFmpeg/lib/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libbluray/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/vulkan/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/gmp/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/gnutls/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/nettle/ios/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/openssl/ios/thin/arm64/lib"',

    # Libraries (simulator: arm64 + x86_64)
    'LIBRARY_SEARCH_PATHS[sdk=iphonesimulator*]' => '$(inherited) ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libass/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libass/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/lcms2/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/lcms2/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libdav1d/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libdav1d/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libplacebo/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libplacebo/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libshaderc/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libshaderc/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libdovi/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libdovi/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libuavs3d/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libuavs3d/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libuchardet/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libuchardet/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libluajit/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libluajit/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfreetype/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfreetype/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfribidi/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libfribidi/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libharfbuzz/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libharfbuzz/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libunibreak/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libunibreak/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/release/FFmpeg/lib/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/release/FFmpeg/lib/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libbluray/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/libbluray/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/vulkan/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/vulkan/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/gmp/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/gmp/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/gnutls/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/gnutls/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/nettle/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/nettle/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/openssl/isimulator/thin/arm64/lib" ' \
      '"$(PODS_TARGET_SRCROOT)/dist/openssl/isimulator/thin/x86_64/lib"'
  }

  # CocoaPods adds `-lass -lfreetype ...` to the *user* target link step via
  # `s.libraries`, so we must also make sure the user target can locate these
  # libraries (otherwise you get: `ld: library 'ass' not found`).
  #
  # In your repo, the development pod lives at: $(PODS_ROOT)/../../MPVKit
  s.user_target_xcconfig = {
    'LIBRARY_SEARCH_PATHS[sdk=iphoneos*]' => '$(inherited) ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libass/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/lcms2/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libdav1d/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libplacebo/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libshaderc/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libdovi/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libuavs3d/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libuchardet/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libluajit/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libfreetype/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libfribidi/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libharfbuzz/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libunibreak/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/release/FFmpeg/lib/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libbluray/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/vulkan/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/gmp/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/gnutls/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/nettle/ios/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/openssl/ios/thin/arm64/lib"',
    'LIBRARY_SEARCH_PATHS[sdk=iphonesimulator*]' => '$(inherited) ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libass/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libass/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/lcms2/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/lcms2/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libdav1d/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libdav1d/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libplacebo/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libplacebo/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libshaderc/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libshaderc/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libdovi/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libdovi/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libuavs3d/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libuavs3d/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libuchardet/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libuchardet/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libluajit/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libluajit/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libfreetype/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libfreetype/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libfribidi/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libfribidi/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libharfbuzz/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libharfbuzz/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libunibreak/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libunibreak/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/release/FFmpeg/lib/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/release/FFmpeg/lib/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libbluray/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/libbluray/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/vulkan/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/vulkan/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/gmp/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/gmp/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/gnutls/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/gnutls/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/nettle/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/nettle/isimulator/thin/x86_64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/openssl/isimulator/thin/arm64/lib" ' \
      '"$(PODS_ROOT)/../../MPVKit/dist/openssl/isimulator/thin/x86_64/lib"'
  }
  
  s.frameworks = "AVFoundation", "CoreAudio", "AudioToolbox", "CoreVideo", "CoreFoundation", "CoreMedia", "Metal", "VideoToolbox"
  # libmpv links against FFmpeg and its crypto stack in this build.
  s.libraries = "ass", "freetype", "fribidi", "harfbuzz", "unibreak", "bluray", "lcms2", "dav1d", "placebo", "shaderc_combined", "dovi", "uavs3d", "uchardet", "luajit", "MoltenVK", "avcodec", "avdevice", "avfilter", "avformat", "avutil", "swresample", "swscale", "gnutls", "nettle", "hogweed", "gmp", "ssl", "crypto", "bz2", "iconv", "expat", "resolv", "xml2", "z", "c++"
end
