#!/usr/bin/env bash
#
# Run a Windows program with wine, for a test or a build action. Scripts and
# programs built for this machine run as they are.

# --- begin runfiles.bash initialization v4 ---
# Copy-pasted from the Bazel Bash runfiles library v4.
set -uo pipefail
set +e
f=bazel_tools/tools/bash/runfiles/runfiles.bash
_rf_p=
_rf_a=
if [ "${AWK:-}" != "" ] || [ "${RULES_SHELL_RUNFILES_USE_AWK:-}" != 0 ]; then _rf_a=1; fi
_rf_d() { [ -f "$1/$f" ] && _rf_p="$1/$f"; }
_rf_m() {
  [ -f "$1" ] || return 1
  if [ "$_rf_a" != "" ]; then
    # shellcheck disable=SC2016
    _rf_p=$("${AWK:-awk}" -v k="$f " 'index($0,k)==1{print substr($0,length(k)+1);m=1;exit}END{exit !m}' <"$1" 2>/dev/null)
    case $? in 0) return ;; 1) return 1 ;; esac
  fi
  while IFS= read -r _rf_l || [ "$_rf_l" != "" ]; do
    case "$_rf_l" in "$f "*)
      _rf_p="${_rf_l#"$f "}"
      return
      ;;
    esac
  done <"$1"
  return 1
}
_rf_d "${RUNFILES_DIR:-/dev/null}" || _rf_m "${RUNFILES_MANIFEST_FILE:-/dev/null}" ||
  _rf_d "$0.runfiles" || _rf_m "$0.runfiles_manifest" || _rf_m "$0.exe.runfiles_manifest" ||
  {
    echo >&2 "ERROR: cannot find $f"
    exit 1
  }
# shellcheck disable=SC1090
. "$_rf_p" || {
  echo >&2 "ERROR: cannot source $_rf_p"
  exit 1
}
f=
unset -f _rf_d _rf_m
unset _rf_l _rf_p _rf_a
set -e
# --- end runfiles.bash initialization v4 ---

wine="$(rlocation wine/bin/wine)"
wineserver="$(rlocation wine/bin/wineserver)"

if [ "$(head -c 2 "$1")" != "MZ" ]; then
  exec "$@"
fi

# Each run gets its own wine prefix, made of links to the files of :prefix.
# Making a new one takes longer than most tests. Wine writes the registry, so
# that's copied.
#
# `cp -as` needs an absolute path, and in a build action the runfiles are
# relative.
base="$(cd "$(dirname "$(rlocation _main/tools/wine/prefix/system.reg)")" && pwd)"
tmp="${TEST_TMPDIR:-$(mktemp -d)}"
export WINEPREFIX="$tmp/wine"
# Wine crashes without a home directory, and build actions don't have one.
export HOME="${HOME:-$tmp}"
mkdir -p "$WINEPREFIX/dosdevices"
cp -as "$base/drive_c" "$WINEPREFIX/"
chmod u+w "$WINEPREFIX/drive_c"
mkdir -p "$WINEPREFIX/drive_c/users/wine/AppData/Local/Temp"
cp "$base"/*.reg "$base/.update-timestamp" "$WINEPREFIX/"
chmod u+w "$WINEPREFIX"/*.reg "$WINEPREFIX/.update-timestamp"
ln -s ../drive_c "$WINEPREFIX/dosdevices/c:"
# Map the parent of $PWD to W: so long Bazel sandbox paths stay under Windows'
# 260-char MAX_PATH (e.g. W:\_main\...) while sibling runfiles stay reachable.
if [ "$PWD" = "/" ]; then
  ln -s / "$WINEPREFIX/dosdevices/w:"
else
  ln -s "$(dirname "$PWD")" "$WINEPREFIX/dosdevices/w:"
fi
ln -s / "$WINEPREFIX/dosdevices/z:"

# Windows looks for a path without a drive on the current one, which is W:. Name
# the drive in the paths that Bazel gives to tests.
for name in "${!TEST_@}" "${!RUNFILES_@}" "${!XML_OUTPUT_@}"; do
  if [[ "${!name}" == /* ]]; then
    export "$name=Z:${!name}"
  fi
done

# The programs don't need Mono or Gecko, so wine doesn't install them.
export WINEDEBUG="${WINEDEBUG:--all}"
export WINEDLLOVERRIDES="mscoree,mshtml="

status=0
"$wine" "$@" || status=$?
# Stop the services wine started for the prefix.
"$wineserver" -k
exit "$status"
