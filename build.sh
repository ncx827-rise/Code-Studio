#!/usr/bin/env bash
# Code Studio 第一个 APK：手动编译脚本（无需 Gradle）
# 需要：JDK 17、Android SDK（platforms;android-34 与 build-tools;34.0.0）
set -euo pipefail
cd "$(dirname "$0")"

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
BT="$SDK/build-tools/34.0.0"
ANDROID_JAR="$SDK/platforms/android-34/android.jar"
OUT="build"
APP_NAME="TodoList"

echo "== 0/6 生成图标 =="
# 只需一张 icon-512.png，自动生成各尺寸图标（GitHub 云端同样适用）
for pair in "mdpi 48" "hdpi 72" "xhdpi 96" "xxhdpi 144" "xxxhdpi 192"; do
  set -- $pair
  mkdir -p "res/mipmap-$1"
  if command -v convert >/dev/null 2>&1; then
    convert icon-512.png -resize "${2}x${2}" "res/mipmap-$1/ic_launcher.png"
  else
    cp icon-512.png "res/mipmap-$1/ic_launcher.png"
  fi
done
mkdir -p res/mipmap-xxxhdpi
if command -v convert >/dev/null 2>&1; then
  convert icon-512.png -resize 432x432 res/mipmap-xxxhdpi/ic_launcher_foreground.png
else
  cp icon-512.png res/mipmap-xxxhdpi/ic_launcher_foreground.png
fi

echo "== 1/6 编译资源 =="
rm -rf "$OUT"
mkdir -p "$OUT/gen" "$OUT/classes" "$OUT/dex"
"$BT/aapt2" compile --dir res -o "$OUT/compiled.zip"
"$BT/aapt2" link -o "$OUT/unsigned.apk" -I "$ANDROID_JAR" \
  --manifest AndroidManifest.xml -A assets --java "$OUT/gen" "$OUT/compiled.zip"

echo "== 2/6 编译 Java 代码 =="
find src "$OUT/gen" -name '*.java' > "$OUT/sources.txt"
javac -source 8 -target 8 -cp "$ANDROID_JAR" -d "$OUT/classes" @"$OUT/sources.txt" 2>/dev/null || \
javac -cp "$ANDROID_JAR" -d "$OUT/classes" @"$OUT/sources.txt"

echo "== 3/6 生成 dex =="
"$BT/d8" --lib "$ANDROID_JAR" --output "$OUT/dex" $(find "$OUT/classes" -name '*.class')

echo "== 4/6 打包 =="
cp "$OUT/unsigned.apk" "$OUT/base.apk"
python3 -c "import zipfile; z=zipfile.ZipFile('$OUT/base.apk','a',zipfile.ZIP_DEFLATED); z.write('$OUT/dex/classes.dex','classes.dex'); z.close()"
"$BT/zipalign" -f 4 "$OUT/base.apk" "$OUT/aligned.apk"

echo "== 5/6 签名 =="
if [ ! -f debug.keystore ]; then
  keytool -genkeypair -keystore debug.keystore -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass android -keypass android -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks debug.keystore --ks-pass pass:android --key-pass pass:android \
  --out "$APP_NAME.apk" "$OUT/aligned.apk"

echo "== 6/6 验证 =="
"$BT/apksigner" verify --print-certs "$APP_NAME.apk" | head -3 || true
"$BT/aapt2" dump badging "$APP_NAME.apk" | head -4 || true
echo "完成：$APP_NAME.apk"
ls -lh "$APP_NAME.apk"
