# libpurple 2.14.14 (minimal headless build with GStreamer 1.0 media/vv support).
{
  pkgs ? import <nixpkgs> { },
}:
pkgs.stdenv.mkDerivation rec {
  pname = "libpurple";
  version = "2.14.14";
  src = pkgs.fetchurl {
    url = "mirror://sourceforge/pidgin/pidgin-${version}.tar.bz2";
    sha256 = "0ffc9994def10260f98a55cd132deefa8dc4a9835451cc0e982747bd458e2356";
  };
  # Fix two missing gst_object_unref calls after gst_bin_get_by_name in 2.14.14.
  postPatch = ''
    substituteInPlace libpurple/media/backend-fs2.c \
      --replace-fail 'g_object_set(volume, "mute", active, NULL);' \
                     'g_object_set(volume, "mute", active, NULL); gst_object_unref(volume);' \
      --replace-fail 'g_object_set(volume, "volume", level/10.0, NULL);' \
                     'g_object_set(volume, "volume", level/10.0, NULL); gst_object_unref(volume);'
  '';
  nativeBuildInputs = [ pkgs.pkg-config ];
  buildInputs = [
    pkgs.farstream
    pkgs.glib
    pkgs.gst_all_1.gst-plugins-base
    pkgs.gst_all_1.gstreamer
    pkgs.libxml2
  ];
  configureFlags = [
    "--disable-gtkui"
    "--disable-consoleui"
    "--disable-screensaver"
    "--disable-sm"
    "--disable-gtkspell"
    "--disable-gevolution"
    "--enable-gstreamer"
    "--with-gstreamer=1.0"
    "--enable-vv"
    "--disable-idn"
    "--disable-meanwhile"
    "--disable-avahi"
    "--disable-dbus"
    "--disable-perl"
    "--disable-tcl"
    "--disable-nss"
    "--disable-gnutls"
    "--disable-nls"
    "--disable-cyrus-sasl"
    "--disable-schemas-install"
    "--with-dynamic-prpls="
    "--with-static-prpls="
  ];
  env.NIX_CFLAGS_COMPILE = "-Wno-error=incompatible-pointer-types -Wno-error=int-conversion";
  enableParallelBuilding = true;
}
