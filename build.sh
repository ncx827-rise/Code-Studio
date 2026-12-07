#!/usr/bin/env bash
# Code Studio 第一个 APK：手动编译脚本（无需 Gradle）
# 需要：JDK 17、Android SDK（platforms;android-34 与 build-tools;34.0.0）
# v2：自动修复手机上传时常见的文件夹拼写/位置错误（assests→assets、srs→src 等）
set -euo pipefail
cd "$(dirname "$0")"

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
BT="$SDK/build-tools/34.0.0"
ANDROID_JAR="$SDK/platforms/android-34/android.jar"
OUT="build"
APP_NAME="TodoList"

echo "== 0/6 检查并修复文件位置 =="
# assets：拼写错误或 index.html 传到根目录时自动修复
if [ ! -f assets/index.html ]; then
  for d in assests asset Assets ASSETS; do
    if [ -f "$d/index.html" ]; then
      echo "发现 $d/index.html，自动修复为 assets/index.html"
      mkdir -p assets && cp "$d/index.html" assets/index.html
      break
    fi
  done
fi
if [ ! -f assets/index.html ] && [ -f index.html ]; then
  echo "发现根目录的 index.html，自动移到 assets/"
  mkdir -p assets && cp index.html assets/index.html
fi
if [ ! -f assets/index.html ]; then
  echo "错误：找不到 assets/index.html。请把 index.html 上传到 assets 文件夹后重新运行。"
  exit 1
fi
# src：拼写错误或 MainActivity.java 位置不对时自动修复
if ! find src -name '*.java' 2>/dev/null | grep -q .; then
  for d in srs scr Src SRC; do
    if [ -d "$d" ]; then
      echo "发现 $d 文件夹，自动修复为 src"
      mkdir -p src && cp -r "$d/." src/
      break
    fi
  done
fi
if ! find src -name '*.java' 2>/dev/null | grep -q .; then
  FOUND_JAVA="$(find . -path ./build -prune -o -name 'MainActivity.java' -print 2>/dev/null | head -1)"
  if [ -n "$FOUND_JAVA" ]; then
    echo "发现 $FOUND_JAVA，自动移到 src/com/codestudio/todo/"
    mkdir -p src/com/codestudio/todo && cp "$FOUND_JAVA" src/com/codestudio/todo/MainActivity.java
  fi
fi
if ! find src -name '*.java' 2>/dev/null | grep -q .; then
  echo "错误：src 文件夹里找不到 MainActivity.java。请检查 src/com/codestudio/todo/MainActivity.java 是否存在。"
  exit 1
fi
# res：文件传到根目录时自动归位
mkdir -p res/values res/mipmap-anydpi-v26
for f in strings.xml colors.xml; do
  if [ ! -f "res/values/$f" ] && [ -f "$f" ]; then
    echo "发现根目录的 $f，自动移到 res/values/"
    cp "$f" "res/values/$f"
  fi
done
if [ ! -f res/mipmap-anydpi-v26/ic_launcher.xml ] && [ -f ic_launcher.xml ]; then
  echo "发现根目录的 ic_launcher.xml，自动移到 res/mipmap-anydpi-v26/"
  cp ic_launcher.xml res/mipmap-anydpi-v26/ic_launcher.xml
fi
echo "文件位置检查通过：assets/index.html、src、res 都在正确位置"

echo "== 1/6 生成图标 =="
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

echo "== 2/6 编译资源 =="
rm -rf "$OUT"
mkdir -p "$OUT/gen" "$OUT/classes" "$OUT/dex"
"$BT/aapt2" compile --dir res -o "$OUT/compiled.zip"
"$BT/aapt2" link -o "$OUT/unsigned.apk" -I "$ANDROID_JAR" \
  --manifest AndroidManifest.xml -A assets --java "$OUT/gen" "$OUT/compiled.zip"

echo "== 3/6 编译 Java 代码 =="
find src "$OUT/gen" -name '*.java' > "$OUT/sources.txt"
javac -source 8 -target 8 -cp "$ANDROID_JAR" -d "$OUT/classes" @"$OUT/sources.txt" 2>/dev/null || \
javac -cp "$ANDROID_JAR" -d "$OUT/classes" @"$OUT/sources.txt"

echo "== 4/6 生成 dex 并打包 =="
"$BT/d8" --lib "$ANDROID_JAR" --output "$OUT/dex" $(find "$OUT/classes" -name '*.class')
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
