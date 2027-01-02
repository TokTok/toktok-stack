let
  pkgs = import <nixpkgs> { };
  fontsConf = pkgs.writeText "fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <dir prefix="relative">fonts</dir>
      <cachedir prefix="xdg">fontconfig</cachedir>
      <match target="font">
        <edit name="antialias" mode="assign"><bool>true</bool></edit>
        <edit name="hinting" mode="assign"><bool>true</bool></edit>
        <edit name="hintstyle" mode="assign"><const>hintslight</const></edit>
        <edit name="rgba" mode="assign"><const>none</const></edit>
      </match>
      <alias>
        <family>sans-serif</family>
        <prefer><family>DejaVu Sans</family></prefer>
      </alias>
      <alias>
        <family>serif</family>
        <prefer><family>DejaVu Serif</family></prefer>
      </alias>
      <alias>
        <family>monospace</family>
        <prefer><family>DejaVu Sans Mono</family></prefer>
      </alias>
    </fontconfig>
  '';
in
pkgs.runCommand "test-fonts" { } ''
  mkdir -p "$out/etc/fonts"
  cp ${fontsConf} "$out/etc/fonts.conf"
  cp -L ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSans.ttf "$out/etc/fonts/"
  cp -L ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSans-Bold.ttf "$out/etc/fonts/"
  cp -L ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSans-Oblique.ttf "$out/etc/fonts/"
  cp -L ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSans-BoldOblique.ttf "$out/etc/fonts/"
  cp -L ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSansMono.ttf "$out/etc/fonts/"
  cp -L ${pkgs.dejavu_fonts}/share/fonts/truetype/DejaVuSerif.ttf "$out/etc/fonts/"
''
