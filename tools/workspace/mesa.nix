# Software OpenGL (llvmpipe) for headless UI tests.
# Built minimal (llvmpipe-only, no Vulkan/OpenCL/GPU drivers) against
# rustc.llvmPackages so /nix/store shares a single LLVM instead of pulling
# a second libLLVM closure (~578 MB) plus unused GPU drivers (~262 MB).
{
  pkgs ? import <nixpkgs> { },
}:
(
  (pkgs.mesa.override {
    llvmPackages = pkgs.rustc.llvmPackages;
    galliumDrivers = [ "llvmpipe" ];
    vulkanDrivers = [ ];
    vulkanLayers = [ ];
    eglPlatforms = [ "x11" ];
    enablePatentEncumberedCodecs = false;
    withValgrind = false;
  }).overrideAttrs
  (old: {
    outputs = [ "out" ];
    separateDebugInfo = false;
    buildInputs = builtins.filter (
      p:
      let
        name = pkgs.lib.toLower (p.pname or p.name or "");
      in
      !(builtins.elem name [
        "libva"
        "libva-minimal"
        "mesa-libclc"
        "spirv-llvm-translator"
      ])
    ) old.buildInputs;
    mesonFlags =
      (builtins.filter (
        f:
        !(pkgs.lib.hasPrefix "-Dgallium-rusticl" f)
        && !(pkgs.lib.hasPrefix "-Dteflon" f)
        && !(pkgs.lib.hasPrefix "-Dtools=" f)
        && !(pkgs.lib.hasPrefix "-Dinstall-mesa-clc" f)
        && !(pkgs.lib.hasPrefix "-Dinstall-precomp-compiler" f)
        && !(pkgs.lib.hasPrefix "-Dintel-rt" f)
      ) old.mesonFlags)
      ++ [
        "-Dgallium-rusticl=false"
        "-Dgallium-va=disabled"
        "-Dteflon=false"
        "-Dintel-rt=disabled"
      ];
    postInstall = "";
    postFixup = ''
      for js in $out/share/glvnd/egl_vendor.d/*.json; do
        substituteInPlace "$js" --replace-fail '"libEGL_' '"'"$out/lib/libEGL_"
      done
      rm -f $out/lib/pkgconfig/dri.pc
      for header in ${toString pkgs.mesa-gl-headers.headers}; do
        rm -f $out/$header
      done
      find $out -type d -empty -delete
    '';
  })
)
