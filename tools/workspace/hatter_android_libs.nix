# Material Components and AndroidX AAR/JAR deps required by Hatter's Java UI.
# Ordered so later resources replace earlier ones.
let
  pkgs = import <nixpkgs> { };
  farm = pkgs.linkFarm "hatter-android-libraries-farm" (
    pkgs.lib.imap1 (i: l: {
      name = "${pkgs.lib.fixedWidthNumber 3 i}-${baseNameOf l.url}";
      path = pkgs.fetchurl { inherit (l) url sha256; };
    }) (import ../../third_party/hatter/nix/android-libs.nix)
  );
in
pkgs.linkFarm "hatter-android-libraries" { libraries = farm; }
