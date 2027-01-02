#!/bin/sh
# Usage: bazel run TARGET -- OUT.apk
#
# Signs with KEYSTORE and KEYSTORE_PASS, or with the debug key of Android.
set -eu
if [ $# -lt 1 ]; then
  echo "Usage: $0 OUT.apk" >&2
  exit 1
fi
case "$1" in
  /*) out="$1" ;;
  *) out="${BUILD_WORKING_DIRECTORY:-$PWD}/$1" ;;
esac
apksigner=""
for candidate in "%{sdk}"/build-tools/*/apksigner; do
  if [ -x "$candidate" ]; then
    apksigner="$candidate"
  fi
done
if [ -z "$apksigner" ]; then
  echo "Error: apksigner not found under %{sdk}/build-tools" >&2
  exit 1
fi
PATH="$PWD/%{tools}:$PATH" "$apksigner" -J-enable-native-access=ALL-UNNAMED sign \
  --ks "${KEYSTORE:-$HOME/.android/debug.keystore}" --ks-pass "pass:${KEYSTORE_PASS:-android}" \
  --out "$out" "%{apk}"
