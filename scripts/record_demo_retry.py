"""Record real Flutter Android interaction on an isolated CI emulator.
All data originates from tool/demo_main.dart and newly entered fictional text.
"""
import json, os, pathlib, re, shlex, subprocess, time, traceback
import xml.etree.ElementTree as ET
OUT = pathlib.Path("real-demo")
OUT.mkdir(exist_ok=True)
PKG = "org.lambdageo.cotidia"
W, H = 720, 1280
SELECTED = set(os.environ.get("SCENES","").split(","))
segments = []

def adb(*args, timeout=40):
    return subprocess.check_output(["adb", *args], timeout=timeout)
def shell(*args):
    return adb("shell", *args)
def pause(t=1.0):
    time.sleep(t)
def dump():
    shell("uiautomator", "dump", "/sdcard/cotidia-video.xml")
    return ET.fromstring(shell("cat", "/sdcard/cotidia-video.xml").decode())
def find(label, *, nav=False, contains=False, field=False, tries=3):
    for _ in range(tries):
        try:
            found = []
            for n in dump().iter("node"):
                vals = [n.get("text",""),n.get("content-desc",""),n.get("hint","")]
                if not any(any(label in l if contains else l == label for l in v.splitlines()) for v in vals):
                    continue
                b = list(map(int,re.findall(r"\d+",n.get("bounds",""))))
                if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]: continue
                found.append((n.get("class")=="android.widget.EditText",(b[0]+b[2])//2,(b[1]+b[3])//2))
            if found:
                if field and any(n[0] for n in found): found=[n for n in found if n[0]]
                _,x,y=(max if nav else min)(found,key=lambda n:n[2])
                return x,y
        except (ET.ParseError,subprocess.CalledProcessError,subprocess.TimeoutExpired):
            pass
        pause(.5)
    raise RuntimeError("Controle não encontrado: "+label)
def swipe(up=True):
    a,b=(960,445) if up else (445,960)
    shell("input","swipe",str(W//2),str(a),str(W//2),str(b),"480")
    pause(.85)
def tap(label, *, nav=False, contains=False, field=False, scroll=0):
    for i in range(scroll+1):
        try:
            x,y=find(label,nav=nav,contains=contains,field=field,tries=1 if scroll else 3)
            shell("input","tap",str(x),str(y))
            pause(1.05)
            return
        except RuntimeError:
            if i==scroll: raise
            swipe()
def back():
    shell("input","keyevent","4")
    pause(.7)
def enter(label,value,*,index=0,clear=False,scroll=0):
    # Flutter's Android semantics can omit the field hint. Resolve the real
    # native EditText rectangle in visual order instead of guessing pixels.
    for i in range(scroll+1):
        nodes = []
        for n in dump().iter("node"):
            if n.get("class") != "android.widget.EditText": continue
            b = list(map(int,re.findall(r"\d+",n.get("bounds",""))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:
                nodes.append((b[1],(b[0]+b[2])//2,(b[1]+b[3])//2))
        nodes.sort()
        if len(nodes)>index:
            _,x,y=nodes[index]
            shell("input","tap",str(x),str(y)); pause(.6)
            break
        if i==scroll: raise RuntimeError("Campo não encontrado: "+label)
        swipe()

    if clear:
        shell("input","keyevent","123")
        shell("input","keyevent",*[str(67)]*8)
    # ASCII example text only: shell quote, and encode spaces for Android input.
    shell("input","text",shlex.quote(value.replace(" ","%s")))
    pause(.6)
    back()
def restart():
    shell("am","force-stop",PKG)
    shell("am","start","-W","-n",PKG+"/.MainActivity")
    pause(5)
    for attempt in range(3):
        try:
            find("Hoje",contains=True,tries=1)
            return
        except RuntimeError:
            try:
                tap("Close app")
                shell("am","start","-W","-n",PKG+"/.MainActivity")
            except RuntimeError:
                pass
            pause(3)
    find("Hoje",contains=True,tries=2)
def nav(label):
    tap(label,nav=True)
def lib():
    restart()
    nav("Biblioteca")
    find("Itens",contains=True)
def caderno(tab):
    restart()
    nav("Caderno")
    tap(tab,contains=True)
def open_item(title):
    tap(title,contains=True,scroll=2)
    find("Resumo",contains=True)
def item(title="Introdução à programação"):
    lib()
    try:
        open_item(title)
    except RuntimeError:
        if title != "Introdução à programação": raise
        lib()
        open_item("Programação funcional")
def save_manifest():
    (OUT/"manifest.json").write_text(json.dumps(segments,ensure_ascii=False,indent=2))
def capture(name,caption,prepare,action,hold=3):
    if name[:2] not in SELECTED: return False
    print("=== "+name,flush=True)
    remote="/sdcard/cotidia-video-"+name+".mp4"
    file=OUT/(name+".mp4")
    proc=None
    ok=False
    try:
        prepare()
        shell("rm","-f",remote)
        proc=subprocess.Popen(["adb","shell","screenrecord","--size","720x1280","--bit-rate","4000000","--time-limit","175",remote],
                              stdout=subprocess.PIPE,stderr=subprocess.PIPE)
        pause(1.5)
        action()
        pause(hold)
        ok=True
    except Exception:
        traceback.print_exc()
        try: (OUT/(name+".xml")).write_bytes(shell("cat","/sdcard/cotidia-video.xml"))
        except Exception: pass
        try: (OUT/(name+".png")).write_bytes(adb("exec-out","screencap","-p"))
        except Exception: pass
    finally:
        if proc is not None:
            try:
                pids=shell("pidof","screenrecord").decode().strip().split()
                for pid in pids:
                    if pid.isdigit(): shell("kill","-2",pid)
            except Exception: pass
            try: proc.communicate(timeout=15)
            except subprocess.TimeoutExpired:
                proc.terminate()
                proc.communicate(timeout=5)
            try:
                adb("pull",remote,str(file),timeout=60)
                shell("rm","-f",remote)
                if ok and file.stat().st_size>30000:
                    segments.append({"name":name,"caption":caption,"file":file.name})
                    save_manifest()
                    print("OK",name,file.stat().st_size,flush=True)
                elif file.exists():
                    file.rename(OUT/(name+".failed.mp4"))
            except Exception: traceback.print_exc()
    return ok

def hoje():
    pause(2)
    swipe()
    pause(2)
    swipe(False)

def biblioteca():
    nav("Biblioteca")
    pause(2)
    tap("Filtros")
    tap("Livro")
    tap("Artigo")
    pause(2)
    back()
    pause(2)

def novo(tipo,titulo):
    tap("Novo item")
    tap(tipo)
    enter("Título",titulo)
    tap("Salvar")
    find("Hoje",contains=True)

def sessao():
    tap("Registrar sessão",scroll=2)
    find("Salvar sessão")
    enter("Onde parei (opcional)","90",index=1)
    enter("Nota da sessão","Revisei os exemplos de funcoes",index=2,scroll=1)
    tap("Salvar sessão")
    find("Resumo",contains=True)
    tap("Histórico",contains=True)
    pause(3)

def crono():
    tap("Começar",contains=True,scroll=1)
    pause(6)

def referencias():
    tap("Referências",contains=True)
    tap("2 referências",contains=True,scroll=2)
    find("Ligar obra",contains=True)
    swipe()

def colecoes():
    tap("Coleções",contains=True)
    tap("Fundamentos de computação",contains=True,scroll=1)
    pause(2)
    swipe()

def producoes():
    tap("Produções",contains=True)
    pause(3)
    swipe()

def notas():
    tap("Funções puras",contains=True)
    find("Editar",contains=True)
    pause(3)
    swipe()

def nova_nota():
    tap("Nova")
    enter("Título (opcional)","Plano de estudos")
    enter("Escreva ideias","Revisar funcoes puras e resolver exercicios",index=1,scroll=1)
    tap("Salvar anotação")
    find("Anotações",contains=True)

def novo_cartao():
    tap("Novo")
    enter("Frente (pergunta","O que e recursao?")
    enter("Verso (resposta)","Uma funcao que chama a si mesma",index=1,scroll=1)
    tap("Salvar cartão")
    find("Cartões",contains=True)

def revisar():
    tap("Revisar hoje (",contains=True)
    pause(3)
    tap("Mostrar resposta")
    pause(3)
    tap("Sabia")
    pause(3)
    tap("Mostrar resposta")
    pause(2)
    tap("Não sabia")

def progresso():
    nav("Progresso")
    pause(3)
    swipe()
    pause(3)
    swipe(False)

def backup():
    tap("Mais opções")
    tap("Importar e exportar",contains=True)
    pause(3)
    swipe()

shell("settings","put","system","accelerometer_rotation","0")
shell("settings","put","system","user_rotation","0")
shell("wm","size",f"{W}x{H}")
shell("wm","density","280")
shell("settings","put","system","font_scale","1.0")
shell("cmd","uimode","night","no")
shell("settings","put","system","show_touches","1")
shell("settings","put","global","hide_error_dialogs","1")
shell("settings","put","secure","anr_show_background","0")
# Avoid launcher ANR in headless CI (not on a personal phone).
for launcher in ("com.google.android.apps.nexuslauncher","com.android.launcher3"):
    try: shell("am","force-stop",launcher)
    except subprocess.CalledProcessError: pass
try: shell("pm","grant",PKG,"android.permission.POST_NOTIFICATIONS")
except subprocess.CalledProcessError: pass

capture("01-hoje","Coti·dia 1.2 | Hábitos, caderno e prazos para o dia a dia.",restart,hoje)
capture("02-biblioteca","Filtre a biblioteca por tipo de material.",restart,biblioteca)
capture("03-livro","Cadastre seus próprios livros de estudo.",restart,lambda: novo("Livro","Fundamentos de algoritmos"))
capture("04-artigo","Organize também os artigos que deseja estudar.",restart,lambda: novo("Artigo","Metodos de aprendizagem"))
capture("05-sessao","Registre tempo, páginas e uma síntese da sessão.",item,sessao)
capture("06-cronometro","Inicie o cronômetro durante o estudo.",item,crono)
capture("07-referencias","Explore referências bibliográficas associadas ao artigo.",lambda:item("Aprendizagem ativa"),referencias)
capture("08-colecoes","Reúna materiais em uma coleção e organize sua trilha.",lib,colecoes)
capture("09-producoes","Acompanhe suas produções e o andamento de cada uma.",lib,producoes)
capture("10-notas","Leia suas anotações em Markdown, com listas e tarefas.",lambda:caderno("Anotações"),notas)
capture("11-nova-nota","Registre suas ideias e planeje o próximo estudo.",lambda:caderno("Anotações"),nova_nota)
capture("12-novo-cartao","Crie perguntas e respostas para fixar o conhecimento.",lambda:caderno("Cartões"),novo_cartao)
capture("13-revisao","Revise de memória; revele a resposta e avalie se sabia.",lambda:caderno("Cartões"),revisar)
capture("14-progresso","Visualize a constância e o tempo dedicado aos estudos.",restart,progresso)
capture("15-backup","Seus dados ficam com você: importação, exportação e backup.",restart,backup)

print("Cenas confirmadas:",len(segments),flush=True)
save_manifest()
if not segments:
    raise SystemExit("Nenhuma cena confirmada neste lote.")
