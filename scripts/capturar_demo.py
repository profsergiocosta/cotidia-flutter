"""Capturas da interface Android real via ADB; executado somente no emulador CI."""
import pathlib
import re
import subprocess
import time
import xml.etree.ElementTree as ET

OUT = pathlib.Path("demo-output/screenshots")
OUT.mkdir(parents=True, exist_ok=True)

def adb(*args):
    return subprocess.check_output(["adb", *args])

def xml_ui():
    adb("shell", "uiautomator", "dump", "/sdcard/cotidia-demo.xml")
    return ET.fromstring(adb("shell", "cat", "/sdcard/cotidia-demo.xml").decode())

def find(label, *, bottom=False, prefix=False):
    for attempt in range(4):
        try:
            root = xml_ui()
            found = []
            for node in root.iter("node"):
                labels = [node.get("text", ""), node.get("content-desc", "")]
                matches = any(any((line.startswith(label) if prefix else line == label)
                                  for line in x.splitlines()) for x in labels)
                if not matches:
                    continue
                b = [int(n) for n in re.findall(r"\d+", node.get("bounds", ""))]
                if len(b) == 4 and b[2] > b[0] and b[3] > b[1]:
                    found.append(((b[0]+b[2])//2, (b[1]+b[3])//2))
            if found:
                return (max if bottom else min)(found, key=lambda v: v[1])
        except (ET.ParseError, subprocess.CalledProcessError):
            pass
        time.sleep(2)
    raise RuntimeError(f"Controle não encontrado: {label!r}")

def tap(label, *, bottom=False, prefix=False):
    x,y=find(label,bottom=bottom,prefix=prefix)
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(1.8)

def shot(name):
    time.sleep(1.2)
    raw=adb("exec-out", "screencap", "-p")
    if not raw.startswith(b"\x89PNG"):
        raise RuntimeError("Captura não é PNG")
    (OUT / f"{name}.png").write_bytes(raw)
    print("Capturado:",name,flush=True)

def back():
    adb("shell","input","keyevent","4")
    time.sleep(1.5)

adb("shell","settings","put","system","font_scale","1.0")
adb("shell","cmd","uimode","night","no")
adb("shell","am","start","-n","org.lambdageo.cotidia/.MainActivity")
time.sleep(10)
find("Hábitos de hoje")
shot("inicio")
tap("Biblioteca", bottom=True)
find("Itens", prefix=True)
shot("biblioteca")
try:
    tap("Filtros")
    tap("Livro")
    tap("Artigo")
    shot("filtros")
except RuntimeError as exc:
    print("Captura opcional de filtros:", exc, flush=True)
finally:
    # Reinicia o acervo fictício para não alterar os filtros da demonstração.
    adb("shell","am","force-stop","org.lambdageo.cotidia")
    adb("shell","am","start","-n","org.lambdageo.cotidia/.MainActivity")
    time.sleep(8)
    tap("Biblioteca", bottom=True)
tap("Coleções", prefix=True)
shot("colecoes")
tap("Produções", prefix=True)
shot("producoes")
tap("Caderno", bottom=True)
tap("Anotações", prefix=True)
shot("anotacoes")
tap("Cartões", prefix=True)
shot("cartoes")
tap("Revisar hoje (", prefix=True)
find("Mostrar resposta", prefix=True)
shot("revisao")
back()
# A confirmação de encerramento pode aparecer; voltar à tela principal por
# meio de uma nova execução é seguro porque o banco de demonstração é em memória.
adb("shell","am","force-stop","org.lambdageo.cotidia")
adb("shell","am","start","-n","org.lambdageo.cotidia/.MainActivity")
time.sleep(8)
tap("Progresso", bottom=True)
shot("progresso")
try:
    tap("Mais opções")
    tap("Importar e exportar", prefix=True)
    shot("backup")
    back()
    tap("Mais opções")
    tap("Sobre o Cotidia", prefix=True)
    shot("sobre")
except RuntimeError as exc:
    print("Captura opcional de menu:", exc, flush=True)
finally:
    adb("shell","am","force-stop","org.lambdageo.cotidia")
    adb("shell","am","start","-n","org.lambdageo.cotidia/.MainActivity")
    time.sleep(8)
tap("Biblioteca", bottom=True)
tap("Itens", prefix=True)
# Estas duas telas são complementares. Caso o rótulo acessível mude, o
# material já capturado permanece disponível e o vídeo pode ser montado.
try:
    tap("Introdução à programação", prefix=True)
    find("Começar", prefix=True)
    shot("item")
    tap("Começar", prefix=True)
    time.sleep(2)
    shot("cronometro")
except RuntimeError as exc:
    print("Captura opcional do detalhe/cronômetro:", exc, flush=True)
print("Captura concluída", flush=True)
