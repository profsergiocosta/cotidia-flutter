#!/usr/bin/env bash
# Gera a camada Android padrão sem sobrescrever os arquivos Dart existentes.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v flutter >/dev/null || { echo "Instale o Flutter SDK estável (Dart >= 3.10)." >&2; exit 1; }
if [ ! -d android ]; then
  temp="$(mktemp -d)"
  trap 'rm -rf "$temp"' EXIT
  flutter create --no-pub --platforms=android --org org.lambdageo --project-name cotidia "$temp/cotidia"
  cp -R "$temp/cotidia/android" .
  python3 - <<'PY'
from pathlib import Path
p = Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text().replace('android:label="cotidia"', 'android:label="Cotidia" android:allowBackup="false"')
p.write_text(s)
PY
fi
mkdir -p android/app/src/main/res/drawable
cp assets/android/cotidia_launcher.xml assets/android/cotidia_notification.xml android/app/src/main/res/drawable/
cp assets/android/MainActivity.kt android/app/src/main/kotlin/org/lambdageo/cotidia/MainActivity.kt
python3 - <<'PYICON'
from pathlib import Path
p = Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text().replace('android:icon="@mipmap/ic_launcher"', 'android:icon="@drawable/cotidia_launcher"')
if 'android.permission.POST_NOTIFICATIONS' not in s:
    s = s.replace('    <application', '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />\n    <application', 1)
if 'android.intent.action.SEND"' not in s:
    s = s.replace('</activity>', """
            <intent-filter>
                <action android:name="android.intent.action.SEND" />
                <category android:name="android.intent.category.DEFAULT" />
                <data android:mimeType="text/plain" />
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.PROCESS_TEXT" />
                <category android:name="android.intent.category.DEFAULT" />
                <data android:mimeType="text/plain" />
            </intent-filter>
        </activity>""", 1)
p.write_text(s)
PYICON
flutter pub get
dart run build_runner build
