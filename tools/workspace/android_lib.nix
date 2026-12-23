# Generic Android NDK C/C++ toolchains, SDK/APK tools, and shared C libraries
# for Bazel. Independent of any specific language runtime, client, or UI toolkit.
{
  nixpkgs ? <nixpkgs>,
}:
let
  androidApi = "26";
  ndkVersion = "30.0.16248370";

  pkgs = import nixpkgs {
    config.allowUnfree = true;
    config.android_sdk.accept_license = true;
  };
  inherit (pkgs.lib) getDev getLib;

  # Shared Android SDK/NDK composition helper for toolchains (Flutter, p4a, APK packaging).
  composeSdk =
    {
      platformVersions,
      buildToolsVersions,
      includeNDK ? true,
      cmdLineToolsVersion ? null,
    }:
    let
      comp = pkgs.androidenv.composeAndroidPackages (
        {
          inherit buildToolsVersions includeNDK platformVersions;
        }
        // pkgs.lib.optionalAttrs includeNDK { ndkVersions = [ ndkVersion ]; }
        // pkgs.lib.optionalAttrs (cmdLineToolsVersion != null) { inherit cmdLineToolsVersion; }
      );
    in
    {
      sdkRoot = "${comp.androidsdk}/libexec/android-sdk";
      ndkRoot = "${comp.androidsdk}/libexec/android-sdk/ndk/${ndkVersion}";
    };

  # Generic Android SDK and host CLI tools for APK packaging.
  apkSdk = composeSdk {
    buildToolsVersions = [ "37.0.0" ];
    platformVersions = [ "37.0" ];
    includeNDK = false;
  };
  sdk = pkgs.linkFarm "android-sdk-tools" {
    sdk = apkSdk.sdkRoot;
    "bin/java" = "${pkgs.jdk21_headless}/bin/java";
    "bin/javac" = "${pkgs.jdk21_headless}/bin/javac";
    "bin/readelf" = "${pkgs.stdenv.cc.bintools}/bin/readelf";
    "bin/gawk" = "${pkgs.gawk}/bin/gawk";
    "bin/unzip" = "${pkgs.unzip}/bin/unzip";
    "bin/zip" = "${pkgs.zip}/bin/zip";
  };

  archConfigs = {
    aarch64 = {
      crossAttr = "aarch64-android-prebuilt";
      ndkTarget = "aarch64-linux-android${androidApi}";
      march = "armv8-a";
    };
    armv7a = {
      crossAttr = "armv7a-android-prebuilt";
      ndkTarget = "armv7a-linux-androideabi${androidApi}";
      march = "armv7-a";
    };
  };

  forArch =
    androidArch:
    let
      archConfig = archConfigs.${androidArch};
      # Keep crossOverlays identical to third_party/hatter/nix/lib.nix so cross
      # C libraries and toolchains share Nix store hashes across builds.
      androidPkgs = import nixpkgs {
        crossSystem = pkgs.lib.systems.examples.${archConfig.crossAttr} // {
          androidSdkVersion = androidApi;
          androidNdkVersion = builtins.head (pkgs.lib.splitString "." ndkVersion);
        };
        config.allowUnfree = true;
        config.android_sdk.accept_license = true;
        crossOverlays = [
          (final: prev: {
            stdenv = prev.overrideCC prev.stdenv (
              prev.stdenv.cc.override (old: {
                extraBuildCommands =
                  (old.extraBuildCommands or "")
                  + ''
                    echo "-target ${archConfig.ndkTarget}" >>$out/nix-support/cc-cflags
                    sed -i 's/ -D__ANDROID_API__=[0-9]*//g' $out/nix-support/cc-cflags
                  '';
              })
            );
          })
        ];
      };
      inherit (androidPkgs.stdenv.cc) targetPrefix;

      # Bazel calls clang with -no-canonical-prefixes (so clang needs an
      # explicit -resource-dir), expects `strip` beside objcopy, passes
      # `-march=generic` from .bazelrc, and links `-lstdc++` (which NDK maps to
      # dynamic `libc++_shared.so`; rewrite to static `libc++.a` so single-DSO
      # APKs don't require bundling libc++_shared.so).
      cc = androidPkgs.stdenv.cc.override (old: {
        extraBuildCommands =
          (old.extraBuildCommands or "")
          + ''
            resources=$($out/bin/${targetPrefix}cc -print-resource-dir)
            echo "-resource-dir=$resources -Wno-unknown-warning-option -Wno-unused-macros" >> $out/nix-support/cc-cflags
            ln -s $(readlink -f $out/bin/${targetPrefix}objcopy) $out/bin/${targetPrefix}strip
            echo 'params=("''${params[@]/#-march=generic/-march=${archConfig.march}}")' >> $out/nix-support/cc-wrapper-hook
            echo 'params=("''${params[@]/#-lstdc++/-l:libc++.a}")' >> $out/nix-support/cc-wrapper-hook
          '';
      });

      # Static libcrypto for SQLCipher and web push; kernel TLS doesn't build
      # on Android.
      openssl = (androidPkgs.openssl.override { static = true; }).overrideAttrs (
        old:
        {
          configureFlags = (old.configureFlags or [ ]) ++ [
            "no-ktls"
            "no-tests"
          ];
        }
        // androidPkgs.lib.optionalAttrs androidPkgs.stdenv.hostPlatform.isAarch64 {
          # Nixpkgs picks linux-generic64 here, which lacks AES instructions.
          configureScript = "./Configure linux-aarch64";
        }
      );

      libs = pkgs.buildEnv {
        name = "android-libs-${androidArch}";
        paths = [
          (getLib openssl)
          (getDev openssl)
        ];
        pathsToLink = [
          "/include"
          "/lib"
        ];
        postBuild = ''
          libcxx=$(readlink -f $(${cc}/bin/${targetPrefix}cc -print-file-name=libc++_shared.so))
          ln -s "$libcxx" $out/lib/libc++_shared.so
          mkdir -p $out/lib/api28
          ln -s "$(dirname "$libcxx")/28/libaaudio.so" $out/lib/api28/libaaudio.so
        '';
      };
      # 16 KB-aligned libgmp.so and libffi.so bundled beside Haskell .so libs.
      withBigPages =
        drv:
        drv.overrideAttrs (old: {
          configureFlags = (old.configureFlags or [ ]) ++ [ "LDFLAGS=-Wl,-z,max-page-size=16384" ];
        });
      ghc_runtime_libs = pkgs.linkFarm "android-haskell-runtime-libs-${androidArch}" {
        "haskell-runtime-libs/libgmp.so" = "${withBigPages androidPkgs.gmp}/lib/libgmp.so";
        "haskell-runtime-libs/libffi.so" = "${withBigPages androidPkgs.libffi}/lib/libffi.so";
      };
    in
    {
      inherit
        androidPkgs
        cc
        ghc_runtime_libs
        libs
        openssl
        ;
    };
in
{
  inherit
    composeSdk
    ndkVersion
    pkgs
    sdk
    ;
  arm64 = forArch "aarch64";
  armv7 = forArch "armv7a";
}
