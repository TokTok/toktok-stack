{
  pkgs ? import <nixpkgs> { },
}:
pkgs.haskell.lib.compose.justStaticExecutables pkgs.haskellPackages.c2hs
