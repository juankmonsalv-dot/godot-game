#!/usr/bin/env bash
# Installs an x86_64 build on an Android emulator, opens it, and updates it from the notice on the
# main menu. Fails if it crashes, logs script errors or ends up on the old version. Used by
# app.yml on a GitHub runner (needs KVM and the Android SDK).
#
#     smoke_android.sh app.apk update_dir   # update_dir: version.json + a newer ProyectoOleada.apk
set -euo pipefail

apk="$1"
updates="$2"
package=io.github.juankmonsalvdot.oleada
image="system-images;android-34;google_apis;x86_64"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
# The runner's XDG_CONFIG_HOME makes avdmanager and the emulator look in different folders.
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p "$ANDROID_AVD_HOME"

sudo chmod 666 /dev/kvm
(yes || true) | sdkmanager --install emulator "$image" > /dev/null
echo no | avdmanager create avd -n smoke -k "$image" -d pixel_6 --force > /dev/null
emulator -avd smoke -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect > emulator.log 2>&1 &
sleep 5
kill -0 $! 2> /dev/null || { cat emulator.log; echo "::error::The emulator did not start"; exit 1; }
timeout 300 adb wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done' \
	|| { tail -30 emulator.log; echo "::error::The emulator did not finish booting"; exit 1; }

python3 -c "import PIL" 2> /dev/null || pip install --quiet --break-system-packages pillow

# Saves a capture and leaves a small copy in the log, for agents that can read logs but not
# download artifacts:  sed -n '/SCREENSHOT-BEGIN name/,/SCREENSHOT-END/p' | base64 -d
capture() {
	adb exec-out screencap -p > "$1.png"
	python3 - "$1" <<'PY'
import base64, io, sys
from PIL import Image
image = Image.open(sys.argv[1] + ".png").convert("RGB")
image.thumbnail((960, 960))
data = io.BytesIO()
image.save(data, "JPEG", quality=70)
print(f"SCREENSHOT-BEGIN {sys.argv[1]}", base64.encodebytes(data.getvalue()).decode() + "SCREENSHOT-END", sep="\n")
PY
}

version() {
	adb shell dumpsys package "$package" | grep -o 'versionCode=[0-9]*' | head -1
}

python3 -m http.server 8000 -d "$updates" > server.log 2>&1 &
adb install "$apk"
before=$(version)
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell appops set "$package" REQUEST_INSTALL_PACKAGES allow
# Just after booting, the system still changes its configuration and restarts the open activity.
# Godot 4.3 crashes when that happens while it is loading, so let the system settle first.
sleep 45
adb logcat -c
# Not "monkey": it gives up when any other app of the emulator image crashes while booting.
adb shell am start -W -n "$package/com.godot.game.GodotApp"
sleep 40
capture menu
adb shell pidof "$package" > /dev/null || {
	adb logcat -b events -d | grep -E "wm_relaunch|configuration_changed|am_crash|am_proc_died" | tail -20
	adb logcat -d | grep -E "Fatal signal|Abort message|Cmdline|#[0-9][0-9] pc" | head -40
	echo "::error::The app is not running"
	exit 1
}

# The notice is centred, 54 of the 900 units of height above the bottom edge.
read -r short long < <(adb shell wm size | tail -1 | grep -o '[0-9]*x[0-9]*' | tr x ' ')
adb shell input tap $((long / 2)) $((short - short * 54 / 900))
spot=""
for _ in $(seq 12); do
	sleep 5
	adb shell "rm -f /sdcard/ui.xml; uiautomator dump /sdcard/ui.xml" > /dev/null 2>&1 || true
	spot=$(adb shell "cat /sdcard/ui.xml 2> /dev/null" | python3 -c '
import re, sys
found = re.search(r"text=\"(?:Update|Install)\"[^>]*?bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", sys.stdin.read())
if found:
    a, b, c, d = map(int, found.groups())
    print((a + c) // 2, (b + d) // 2)')
	[ -z "$spot" ] || break
done
capture installer
[ -z "$spot" ] || adb shell input tap $spot
sleep 20
after=$(version)
adb logcat -d > logcat.txt
cat server.log
grep -E "godot|AndroidRuntime|GodotIO|PackageInstaller|InstallStart" logcat.txt | grep -v "SceneShaderGLES3\|UNIFORM" | tail -40 || true
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" logcat.txt; then
	echo "::error::The app logged errors"
	exit 1
fi
echo "Before: $before · after: $after"
[ "$before" != "$after" ] || { echo "::error::The update was not installed"; exit 1; }
adb emu kill > /dev/null || true
