# Python for --config=msan. An msan-built extension (py_toxcore_c's pytox) needs
# an msan-built interpreter: it gets the msan runtime from it, and msan has to
# see what Python writes into the buffers it passes to C.
{
  pkgs ? import <nixpkgs> { },
}:
let
  msanClang = import ./msan_clang.nix { inherit pkgs; };
  stdenv = pkgs.overrideCC pkgs.stdenv msanClang;

  # Fortified calls (e.g. memset to __memset_chk) go to glibc, where msan
  # doesn't see what they write.
  noFortify =
    old:
    (old.hardeningDisable or [ ])
    ++ [
      "fortify"
      "fortify3"
    ];

  # A C library built with msan, for the modules the tests need. The flags go
  # into the compiler, not NIX_CFLAGS_COMPILE, which also reaches the compiler
  # that builds the build's own tools.
  msanLibStdenv = pkgs.overrideCC pkgs.stdenv (
    msanClang.override (old: {
      extraBuildCommands =
        old.extraBuildCommands
        + ''
          echo "-fsanitize=memory -fsanitize-memory-track-origins=2" >> $out/nix-support/cc-cflags
        '';
    })
  );
  msanLib =
    drv:
    (drv.override { stdenv = msanLibStdenv; }).overrideAttrs (old: {
      hardeningDisable = noFortify old;
      doCheck = false;
    });
in
# Only the optional modules whose libraries we build with msan here: the others
# wrap libraries (OpenSSL, ...) that aren't, and importing one already reports
# false positives.
(pkgs.python3.override {
  inherit stdenv;
  withMinimalDeps = true;
  withSqlite = true;
  sqlite = msanLib pkgs.sqlite;
  # The minimal build only allows a short list of references; our clang's
  # output also refers to libgcc.
  allowedReferenceNames = [ ];
}).overrideAttrs
  (old: {
    buildInputs = old.buildInputs ++ [ (msanLib pkgs.zlib) ];
    configureFlags = (old.configureFlags or [ ]) ++ [ "--with-memory-sanitizer" ];
    hardeningDisable = noFortify old;
  })
