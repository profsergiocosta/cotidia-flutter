"""Edit validated clips only; do not synthesize UI or missing interactions."""
import json, pathlib, subprocess, textwrap
p=pathlib.Path("real-demo")
manifest=json.loads((p/"manifest.json").read_text())
font="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
bold="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
def duration(f):
    return float(subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration","-of","default=nw=1:nk=1",str(f)]))
clips=[]
for e in manifest:
    f=p/e["file"]
    try:
        d=duration(f)
        if d>3: clips.append((e,d))
    except (ValueError,subprocess.CalledProcessError): pass
assert len(clips)>=7, "Insufficient playable clips"
speed=max(1.0,sum(d for e,d in clips)/215)
speed=min(speed,2.0)
parts=p/"edited"
parts.mkdir(exist_ok=True)
for i,(e,d) in enumerate(clips):
    # Bottom captions occupy a separate band, never obscure app UI.
    cap=parts/f"caption-{i}.txt"
    cap.write_text("\n".join(textwrap.wrap(e["caption"],width=43)),encoding="utf-8")
    dst=parts/f"{i:02d}.mp4"
    vf=(f"setpts=PTS/{speed:.6f},fps=25,scale=720:1280:flags=lanczos,"
        f"setsar=1,pad=720:1424:0:0:color=0x112536,"
        f"drawbox=x=0:y=1280:w=720:h=3:color=0x35c2cb:t=fill,"
        f"drawtext=fontfile={bold}:textfile={cap}:fontsize=29:fontcolor=white:line_spacing=9:"
        "x=(w-tw)/2:y=1283+(h-1283-th)/2,"
        "format=yuv420p")
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(p/e["file"]),
                    "-an","-vf",vf,"-c:v","libx264","-preset","fast","-crf","21","-threads","3",
                    "-movflags","+faststart",str(dst)],check=True)
    print(f"{e['name']}: {d:.1f}s -> {duration(dst):.1f}s",flush=True)
(parts/"concat.txt").write_text("".join(f"file '{i:02d}.mp4'\n" for i in range(len(clips))))
target=p/"cotidia-1.2.0-demo-real.mp4"
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","concat","-safe","0","-i",
                str(parts/"concat.txt"),"-c","copy","-movflags","+faststart",str(target)],check=True)
print("Duração final:",duration(target),"segundos; cenas:",len(clips),flush=True)
subprocess.run(["ffmpeg","-v","error","-i",str(target),"-f","null","-"],check=True)
