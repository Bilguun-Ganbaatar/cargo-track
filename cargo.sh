#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}/platform-tools:$PATH"
device="${DEVICE:-}"
start_android(){
  adb start-server
  if [ -z "$device" ]; then
    device=$(adb devices | awk '/^emulator-[0-9]+[[:space:]]/ {print $1; exit}')
    if [ -z "$device" ]; then flutter emulators --launch "${AVD:-Pixel_6}"; fi
  fi
  for ((i=0;i<100;i++)); do
    if [ -z "$device" ]; then device=$(adb devices | awk '/^emulator-[0-9]+[[:space:]]/ {print $1;exit}'); fi
    if [ -n "$device" ] && [ "$(adb -s "$device" shell getprop sys.boot_completed 2>/dev/null|tr -d '\r\n'||true)" = "1" ]; then return; fi
    sleep 2
  done
  echo "Android ассангүй. flutter devices командаар шалгана уу."
  exit 1
}
case "${1:-}" in
test)
  flutter pub get
  flutter analyze --no-pub
  flutter test --no-pub
  ;;
demo|rules)
  studio="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  if [ -x "$studio/bin/java" ]; then export JAVA_HOME="$studio"; export PATH="$studio/bin:$PATH"; fi
  node -e 'if(+process.versions.node.split(".")[0]<22)throw Error("Node 22+ required")'
  tools="$HOME/.cache/cargo-day2"
  if [ ! -x "$tools/node_modules/.bin/firebase" ]; then
    npm install --prefix "$tools" --no-fund --no-audit firebase-tools@16.0.1
  fi
  job="node tool/demo.mjs check"
  if [ "$1" = demo ]; then
    flutter pub get
    start_android
    [[ "$device" == emulator-* ]] || { echo "Android Emulator сонгоно уу"; exit 1; }
    export DEVICE="$device"
    job='node tool/demo.mjs && bash cargo.sh local'
  fi
  "$tools/node_modules/.bin/firebase" emulators:exec --only auth,firestore --project demo-cargotrack "$job"
  ;;
local)
  flutter run -d "${DEVICE:?}" --dart-define=DEMO=true
  ;;
shot)
  case "${2:-}" in
    login|form|customer|admin|weight|details) ;;
    *) echo "bash cargo.sh shot login|form|customer|admin|weight|details"; exit 1;;
  esac
  mkdir -p screenshots
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  adb -s "${DEVICE:-emulator-5554}" exec-out screencap -p > "$tmp"
  file "$tmp" | grep -q "PNG image" || exit 1
  cp "$tmp" "screenshots/$2.png"
  echo "screenshots/$2.png"
  ;;
run|apk)
  flutter pub get
  node tool/config.mjs
  if [ "$1" = run ]; then
    start_android
    flutter run -d "$device" --dart-define-from-file=.dart_tool/cargo.json
  else
    flutter build apk --release --dart-define-from-file=.dart_tool/cargo.json
    cp build/app/outputs/flutter-apk/app-release.apk "$HOME/Downloads/CargoTrack-22B1NUM6552.apk"
    echo "Downloads/CargoTrack-22B1NUM6552.apk"
  fi
  ;;
*) echo "bash cargo.sh test | demo | rules | run | apk | shot"; exit 1;;
esac
