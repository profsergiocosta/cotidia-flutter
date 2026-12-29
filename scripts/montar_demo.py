"""Monta um vídeo MP4 a partir de capturas não modificadas do app real."""
import pathlib
import subprocess

root = pathlib.Path("demo-output")
screens = root / "screenshots"
parts = root / "partes"
parts.mkdir(exist_ok=True)
font = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
bold = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
scenes = [
    ("inicio", "Coti·dia", "Estudo de todo dia\n\nAprenda, produza e cresça,\num dia de cada vez.", 7),
    ("biblioteca", "Sua biblioteca", "Organize livros, artigos, cursos\ne outros materiais em um só lugar.", 6),
    ("colecoes", "Coleções", "Crie trilhas de aprendizagem\ne organize seus projetos.", 6),
    ("producoes", "Minhas produções", "Acompanhe artigos, tutoriais\ne obras de sua autoria.", 6),
    ("item", "Aprenda no seu ritmo", "Registre sessões e acompanhe\no progresso de cada material.", 6),
    ("cronometro", "Foco no estudo", "Use o cronômetro e registre\no que aprendeu.", 6),
    ("anotacoes", "Seu caderno", "Escreva notas em Markdown\ne organize por tópicos.", 6),
    ("revisao", "Revise o conhecimento", "Cartões e revisão espaçada\npara lembrar o que aprendeu.", 6),
    ("progresso", "Constância", "Acompanhe hábitos, metas\ne o histórico de estudo.", 6),
    ("inicio", "Livre, offline e privado", "Sem conta, anúncios ou servidor.\n\nSeus dados ficam com você.\nCoti·dia Android", 7),
]
manifest = []
for i,(file,title,body,duration) in enumerate(scenes):
    screenshot=screens/f"{file}.png"
    if not screenshot.is_file():
        raise FileNotFoundError(screenshot)
    titlefile=parts/f"title{i}.txt"
    descfile=parts/f"desc{i}.txt"
    titlefile.write_text(title,encoding="utf-8")
    descfile.write_text(body,encoding="utf-8")
    path=parts/f"scene{i:02d}.mp4"
    vf=(f"scale=460:960:force_original_aspect_ratio=decrease,"
        "pad=1920:1080:(500-iw)/2+70:(1080-ih)/2:color=0xf4f7fa,"
        "drawbox=x=640:y=140:w=6:h=800:color=0x008a9a:t=fill,"
        f"drawtext=fontfile={bold}:textfile={titlefile}:fontcolor=0x1464b9:fontsize=53:x=710:y=285,"
        f"drawtext=fontfile={font}:textfile={descfile}:fontcolor=0x172632:fontsize=34:line_spacing=20:x=710:y=405,"
        f"drawtext=fontfile={font}:text='Coti.dia  |  Android':fontcolor=0x526373:fontsize=22:x=710:y=940,"
        "setsar=1")
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-loop","1",
        "-i",str(screenshot),"-vf",vf,"-t",str(duration),"-r","24",
        "-c:v","libx264","-preset","fast","-crf","20","-pix_fmt","yuv420p",
        str(path)],check=True)
    manifest.append(f"file '{path.name}'")
concat=parts/"concat.txt"
concat.write_text("\n".join(manifest)+"\n",encoding="utf-8")
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","concat",
    "-safe","0","-i",str(concat),"-c","copy","-movflags","+faststart",
    str(root/"cotidia-demo.mp4")],check=True)
subprocess.run(["ffprobe","-v","error","-show_entries","format=duration,size",
    "-of","default=noprint_wrappers=1",str(root/"cotidia-demo.mp4")],check=True)
