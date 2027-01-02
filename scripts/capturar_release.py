"""Capturas reais da UI com acervo em memória, por perfil de tela.
Executar somente no emulador CI; não modifica um dispositivo pessoal.
"""
import argparse
import pathlib
import re
import struct
import subprocess
import time
import xml.etree.ElementTree as ET

PROFILES = {
    "mobile": (1080, 1920, 420),
    "tablet-7": (1080, 1920, 240),
    "tablet-10": (1920, 1080, 160),
}
PACKAGE = "org.lambdageo.cotidia"
ACTIVITY = PACKAGE + "/.MainActivity"
args = argparse.ArgumentParser()
args.add_argument("perfil", choices=PROFILES)
perfil = args.parse_args().perfil
width, height, density = PROFILES[perfil]
out = pathlib.Path("release-captures") / perfil
out.mkdir(parents=True, exist_ok=True)

def adb(*cmd):
    return subprocess.check_output(["adb", *cmd], timeout=55)

def shell(*cmd):
    return adb("shell", *cmd)

def dump():
    shell("uiautomator", "dump", "/sdcard/cotidia-release-ui.xml")
    return ET.fromstring(shell("cat", "/sdcard/cotidia-release-ui.xml").decode())

def find(label, prefix=False, nav=False, attempts=4, contains=False):
    for _ in range(attempts):
        try:
            found = []
            for n in dump().iter("node"):
                labels = [n.get("text", ""), n.get("content-desc", "")]
                if not any(any(label in v if contains else v.startswith(label) if prefix else v == label
                               for v in a.splitlines()) for a in labels):
                    continue
                b = list(map(int, re.findall(r"\d+", n.get("bounds", ""))))
                if len(b) == 4 and b[2] > b[0] and b[3] > b[1]:
                    found.append(((b[0]+b[2])//2, (b[1]+b[3])//2))
            if found:
                if nav and perfil != "mobile":
                    return min(found, key=lambda p: p[0])
                if nav:
                    return max(found, key=lambda p: p[1])
                return min(found, key=lambda p: p[1])
        except (ET.ParseError, subprocess.CalledProcessError, subprocess.TimeoutExpired):
            pass
        time.sleep(1.5)
    raise RuntimeError(f"Controle não encontrado: {label!r}")

def tap(label, prefix=False, nav=False, attempts=4, contains=False):
    x, y = find(label, prefix=prefix, nav=nav, attempts=attempts, contains=contains)
    shell("input", "tap", str(x), str(y))
    time.sleep(1.5)

def swipe():
    shell("input", "swipe", str(width//2), str(height*4//5),
          str(width//2), str(height//3), "450")
    time.sleep(1)

def shot(name):
    time.sleep(1.3)
    raw = adb("exec-out", "screencap", "-p")
    if not raw.startswith(b"\x89PNG\r\n\x1a\n"):
        raise RuntimeError("Captura não é PNG")
    dims = struct.unpack(">II", raw[16:24])
    if dims != (width, height):
        raise RuntimeError(f"Resolução inesperada: {dims}; esperada {(width, height)}")
    (out / (name + ".png")).write_bytes(raw)
    print(f"Capturado {perfil}/{name}.png", flush=True)

def restart():
    shell("am", "force-stop", PACKAGE)
    shell("am", "start", "-W", "-n", ACTIVITY)
    time.sleep(7)
    find("Hoje", prefix=True, attempts=6)

def nav(label):
    tap(label, nav=True)

def biblioteca():
    restart()
    nav("Biblioteca")
    find("Itens", prefix=True)

def abrir_item(labels=("Introdução à programação", "Programação funcional")):
    for i in range(3):
        for label in labels:
            try:
                tap(label, contains=True, attempts=1)
                find("Resumo", prefix=True, attempts=2)
                return
            except RuntimeError:
                pass
        if i < 2:
            swipe()
    raise RuntimeError("Não foi possível encontrar um item no acervo fictício")

shell("settings", "put", "system", "accelerometer_rotation", "0")
shell("settings", "put", "system", "user_rotation", "0")
shell("wm", "size", f"{width}x{height}")
shell("wm", "density", str(density))
shell("settings", "put", "system", "font_scale", "1.0")
shell("cmd", "uimode", "night", "no")
shell("pm", "grant", PACKAGE, "android.permission.POST_NOTIFICATIONS")
restart()
shot("inicio")
nav("Biblioteca")
find("Itens", prefix=True)
shot("biblioteca")
if perfil == "mobile":
    tap("Filtros")
    tap("Livro")
    tap("Artigo")
    shot("filtros")
    # O painel de filtros pode ser fechado sem reiniciar o processo Flutter.
    shell("input", "keyevent", "4")
    find("Itens", prefix=True)
abrir_item()
shot("item")
tap("Histórico", prefix=True)
shot("historico")
if perfil == "mobile":
    tap("Resumo", prefix=True)
    try:
        tap("Começar", prefix=True, attempts=2)
        shot("cronometro")
    except RuntimeError as exc:
        print("Cronômetro (captura opcional):", exc, flush=True)
biblioteca()
tap("Coleções", prefix=True)
shot("colecoes")
tap("Produções", prefix=True)
shot("producoes")
restart()
nav("Caderno")
tap("Anotações", prefix=True)
shot("anotacoes")
tap("Cartões", prefix=True)
shot("cartoes")
tap("Revisar hoje (", prefix=True)
find("Mostrar resposta", prefix=True)
shot("revisao")
restart()
nav("Progresso")
shot("progresso")
tap("Mais opções")
tap("Importar e exportar", prefix=True)
shot("backup")
restart()
tap("Mais opções")
tap("Sobre o Cotidia", prefix=True)
shot("sobre")
# Complementares: não prejudicam o conjunto básico se o controle não estiver visível.
if perfil == "mobile":
    try:
        biblioteca()
        abrir_item(("Aprendizagem ativa",))
        tap("Referências", prefix=True)
        tap("2 referências", prefix=True)
        find("Ligar obra")
        shot("referencias")
    except (RuntimeError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
        print("Referências (captura complementar não gerada):", exc, flush=True)
    try:
        restart()
        nav("Caderno")
        tap("Anotações", prefix=True)
        tap("Funções puras", prefix=True)
        find("Editar")
        shot("checklist")
    except (RuntimeError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
        print("Checklist (captura complementar não gerada):", exc, flush=True)
print("Capturas básicas concluídas:", perfil, flush=True)
