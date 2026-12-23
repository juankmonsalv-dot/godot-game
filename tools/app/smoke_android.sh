#!/usr/bin/env bash
# Installs an x86_64 build on an Android emulator, opens it and fails if it crashes or logs
# script errors. Used by app.yml on a GitHub runner (needs KVM and the Android SDK).
set -euo pipefail

apk="$1"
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

adb install "$apk"
adb logcat -c
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1 > /dev/null
sleep 45
adb exec-out screencap -p > screenshot.png
# Small copy inside the log, for agents that can read logs but not download artifacts:
#   sed -n '/SCREENSHOT-BEGIN/,/SCREENSHOT-END/p' | base64 -d
python3 -c "import PIL" 2> /dev/null || pip install --quiet --break-system-packages pillow
python3 - <<'PY'
import base64, io
from PIL import Image
image = Image.open("screenshot.png").convert("RGB")
image.thumbnail((960, 960))
data = io.BytesIO()
image.save(data, "JPEG", quality=70)
print("SCREENSHOT-BEGIN", base64.encodebytes(data.getvalue()).decode() + "SCREENSHOT-END", sep="\n")
PY
adb logcat -d > logcat.txt
grep -E "godot|AndroidRuntime" logcat.txt | tail -40 || true
adb shell pidof "$package" > /dev/null || { echo "::error::The app is not running"; exit 1; }
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" logcat.txt; then
	echo "::error::The app logged errors"
	exit 1
fi
adb emu kill > /dev/null || true
