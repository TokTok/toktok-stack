{
  pkgs ? import <nixpkgs> { },
}:
pkgs.python3.withPackages (ps: [
  # Nixpkgs has a Kivy 3.0 snapshot, but the client is written
  # for 2.3, which builds on Python 3.14 after one fix.
  (ps.kivy.overridePythonAttrs {
    version = "2.3.2";
    src = pkgs.fetchFromGitHub {
      owner = "kivy";
      repo = "kivy";
      rev = "2.3.2";
      hash = "sha256-NUgKBUABQg1UUZgdRnaLwkVVVuPkIcuVzYsAORLID0M=";
    };
    postPatch = ''
      substituteInPlace pyproject.toml --replace-fail "setuptools~=69.2.0" "setuptools" --replace-fail "wheel~=0.44.0" "wheel" --replace-fail "packaging>=24.0,<26" "packaging" --replace-fail "cython>=0.29.1,<=3.0.11" "cython"
      substituteInPlace kivy/graphics/instructions.pyx --replace-fail "keys = self.state_stacks.keys()" "keys = list(self.state_stacks.keys())"
      substituteInPlace kivy/lib/mtdev.py --replace-fail "LoadLibrary('libmtdev.so.1')" "LoadLibrary('${pkgs.lib.getLib pkgs.mtdev}/lib/libmtdev.so.1')"
    '';
  })
  ps.pillow
  ps.segno
  ((ps.sounddevice.override { numpy = null; }).overridePythonAttrs {
    dependencies = [
      ps.cffi
      pkgs.portaudio
    ];
  })
])
