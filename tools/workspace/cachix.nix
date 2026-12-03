# Nix packages for the CI image that cache.nixos.org doesn't have. The cachix
# job in docker.yml builds them on master and uploads them to toktok.cachix.org.
let
  # The nixpkgs MODULE.bazel pins.
  nixpkgsRev = builtins.head (
    builtins.match ''.*nix_repo\.github\([^)]*commit = "([0-9a-f]+)".*'' (
      builtins.readFile ../../MODULE.bazel
    )
  );
  pkgs =
    import (builtins.fetchTarball "https://github.com/NixOS/nixpkgs/archive/${nixpkgsRev}.tar.gz")
      { };
in
{
  ghc = (import ../../ghc.nix { inherit pkgs; }).ghc;
  c2hs = import ./c2hs.nix { inherit pkgs; };
  python3-kivy = import ./python3_kivy.nix { inherit pkgs; };
  msan-clang = import ./msan_clang.nix { inherit pkgs; };
  msan-python = import ./msan_python.nix { inherit pkgs; };
}
