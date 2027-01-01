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
# Três destinos visíveis no compartilhamento; o launcher continua único.
import xml.etree.ElementTree as ET
ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)
a = lambda name: f'{{{ns}}}{name}'
root = ET.fromstring(s, parser=ET.XMLParser(target=ET.TreeBuilder(insert_comments=True)))
app = root.find('application')
for permission in ['android.permission.POST_NOTIFICATIONS', 'android.permission.INTERNET', 'android.permission.CAMERA']:
    if not any(x.get(a('name')) == permission for x in root.findall('uses-permission')):
        root.insert(list(root).index(app), ET.Element('uses-permission', {a('name'): permission}))
if not any(x.get(a('name')) == 'android.hardware.camera' for x in root.findall('uses-feature')):
    root.insert(list(root).index(app), ET.Element('uses-feature', {a('name'): 'android.hardware.camera', a('required'): 'false'}))
main = next(x for x in app.findall('activity') if x.get(a('name')) == '.MainActivity')
actions = ['android.intent.action.SEND', 'android.intent.action.PROCESS_TEXT']
for intent_filter in main.findall('intent-filter'):
    if any(x.get(a('name')) in actions for x in intent_filter.findall('action')):
        main.remove(intent_filter)
for name, label in [('.ShareCardActivity', 'Cotidia — Cartão'), ('.ShareNoteActivity', 'Cotidia — Anotação'), ('.ShareItemActivity', 'Cotidia — Item')]:
    for old in app.findall('activity'):
        if old.get(a('name')) == name:
            app.remove(old)
    activity = ET.SubElement(app, 'activity', {
        a('name'): name, a('label'): label, a('exported'): 'true',
        a('theme'): '@android:style/Theme.NoDisplay', a('excludeFromRecents'): 'true',
    })
    for action in actions:
        intent_filter = ET.SubElement(activity, 'intent-filter')
        ET.SubElement(intent_filter, 'action', {a('name'): action})
        ET.SubElement(intent_filter, 'category', {a('name'): 'android.intent.category.DEFAULT'})
        ET.SubElement(intent_filter, 'data', {a('mimeType'): 'text/plain'})
ET.indent(root, space='    ')
s = ET.tostring(root, encoding='unicode') + '\n'
p.write_text(s)
PYICON
flutter pub get
dart run build_runner build
