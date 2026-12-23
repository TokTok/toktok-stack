# Fil-C 0.687 toolchains for --config=filc (Linux x86_64) and
# --config=filc-arm64 (cross-compiling Linux aarch64 from x86_64).
# Uses the official prebuilt pizlonator/fil-c release tarballs so it requires
# zero LLVM builds and no extra Cachix configuration.
{
  pkgs ? import <nixpkgs> { },
}:
let
  version = "0.687";
  srcX86_64 = pkgs.fetchurl {
    url = "https://github.com/pizlonator/fil-c/releases/download/v${version}/filc-${version}-linux-x86_64.tar.xz";
    sha256 = "18cd530h6nx7b7hkl9lfhkaf36bbiknsyygfc6r7m93q3x03idda";
  };
  srcArm64 = pkgs.fetchurl {
    url = "https://github.com/pizlonator/fil-c/releases/download/v${version}/filc-${version}-linux-aarch64.tar.xz";
    sha256 = "1h6b1d28jysi7mb0bkzzjsp731g7xgm1s50jfwygjr0n0ncpfczi";
  };
  llvmBintools = pkgs.rustc.llvmPackages.bintools-unwrapped;
  lld = pkgs.rustc.llvmPackages.lld;
  dynLinker = pkgs.lib.strings.trim (
    builtins.readFile "${pkgs.stdenv.cc}/nix-support/dynamic-linker"
  );

  wrapperSrc = pkgs.lib.removePrefix "#!/usr/bin/env python3\n" (
    builtins.readFile ./filc_cc_wrapper.py
  );

  runtimeElfPaths = [
    "pizfix/lib/libc.so"
    "pizfix/lib/libpizlo.so"
    "pizfix/lib/libc++.so.1.0"
    "pizfix/lib/libc++abi.so.1.0"
    "pizfix/lib_test/libpizlo.so"
    "pizfix/lib_test_gcverify/libpizlo.so"
    "pizfix/lib_gcverify/libpizlo.so"
    "pizfix/bin/minilute"
  ];

  mkFilc =
    {
      pname,
      target ? null,
      targetSrc ? null,
      kernelHeaders,
      patchRuntime ? false,
      hostMinilute ? null,
      targetAs ? null,
    }:
    let
      prefix = pkgs.lib.optionalString (target != null) "${target}-";

      sarcasm = pkgs.replaceVars ./filc_sarcasm.luau {
        minilute = hostMinilute;
        assembler = targetAs;
      };

      filcTree = pkgs.stdenvNoCC.mkDerivation {
        pname = "${pname}-tree";
        inherit version;
        src = srcX86_64;

        nativeBuildInputs = [
          pkgs.patchelf
          pkgs.xz
        ];

        dontConfigure = true;
        dontBuild = true;
        dontStrip = true;
        dontPatchELF = true;

        installPhase =
          ''
            mkdir -p $out/filc
          ''
          + (
            if targetSrc == null then
              ''
                cp -a . $out/filc/
              ''
            else
              ''
                mkdir -p target_work $out/filc/build
                tar -xJf "${targetSrc}" --strip-components=1 -C target_work
                cp -a build/bin $out/filc/build/bin
                cp -a target_work/build/include target_work/build/lib $out/filc/build/
                cp -a target_work/pizfix $out/filc/pizfix
              ''
          )
          + ''
            patchelf \
              --set-interpreter "${dynLinker}" \
              --set-rpath "${pkgs.glibc}/lib" \
              "$out/filc/build/bin/clang-20"
          ''
          + pkgs.lib.optionalString patchRuntime ''
            rpath="$out/filc/pizfix/lib64:$out/filc/pizfix/lib"
            for f in ${pkgs.lib.escapeShellArgs runtimeElfPaths}; do
              [ -f "$out/filc/$f" ] && patchelf --set-rpath "$rpath" "$out/filc/$f"
            done
            if [ -f "$out/filc/pizfix/bin/minilute" ]; then
              patchelf --set-interpreter "$out/filc/pizfix/lib/ld-fil1-x86_64.so" "$out/filc/pizfix/bin/minilute"
            fi
            if [ -f "$out/filc/pizfix/bin/sarcasm" ]; then
              sed -i "1s|.*|#!$out/filc/pizfix/bin/minilute|" "$out/filc/pizfix/bin/sarcasm"
            fi
          ''
          + pkgs.lib.optionalString (hostMinilute != null) ''
            if [ -f "$out/filc/pizfix/bin/sarcasm" ]; then
              install -m755 ${sarcasm} "$out/filc/pizfix/bin/sarcasm"
            fi
          ''
          + ''
            mkdir -p "$out/filc/pizfix/os-include"
            for dir in linux asm asm-generic; do
              ln -s "${kernelHeaders}/include/$dir" "$out/filc/pizfix/os-include/$dir"
            done
          '';
      };

      wrapperConfig = pkgs.writeText "filc_cc.json" (
        builtins.toJSON {
          inherit target;
          filc_root = "${filcTree}/filc";
          lld_bin = "${lld}/bin/ld.lld";
        }
      );

      ccBin = pkgs.writeTextFile {
        name = "${pname}-cc";
        executable = true;
        destination = "/bin/${prefix}cc";
        text = "#!${pkgs.python3}/bin/python3\n" + wrapperSrc;
      };

      toolLinks = pkgs.linkFarm "${pname}-tools" (
        {
          "bin/filc_cc.json" = wrapperConfig;
          "bin/${prefix}ld" = "${lld}/bin/ld.lld";
        }
        // builtins.listToAttrs (
          map
            (alias: {
              name = "bin/${prefix}${alias}";
              value = "${ccBin}/bin/${prefix}cc";
            })
            [
              "clang"
              "clang++"
              "c++"
            ]
        )
        // builtins.listToAttrs (
          map
            (tool: {
              name = "bin/${prefix}${tool}";
              value = "${llvmBintools}/bin/llvm-${tool}";
            })
            [
              "ar"
              "nm"
              "objcopy"
              "objdump"
              "ranlib"
              "strip"
            ]
        )
      );
    in
    pkgs.symlinkJoin {
      name = "${pname}-${version}";
      paths = [
        filcTree
        ccBin
        toolLinks
      ];
      passthru = {
        isClang = true;
        targetPrefix = prefix;
      };
    };
in
rec {
  x86_64 = mkFilc {
    pname = "filc-cc";
    kernelHeaders = pkgs.linuxHeaders;
    patchRuntime = true;
  };

  arm64 = mkFilc {
    pname = "filc-arm64-cc";
    target = "aarch64-unknown-linux-gnu";
    targetSrc = srcArm64;
    kernelHeaders = pkgs.pkgsCross.aarch64-multiplatform.linuxHeaders;
    hostMinilute = "${x86_64}/filc/pizfix/bin/minilute";
    targetAs = "${pkgs.pkgsCross.aarch64-multiplatform.buildPackages.binutils-unwrapped}/bin/aarch64-unknown-linux-gnu-as";
  };
}
