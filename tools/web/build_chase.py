"""Build "SHAPESHIFTER: The Chase" for itch.io:  python tools/web/build_chase.py <path to Godot 4.7>
Result: builds/shapeshifter-the-chase-web.zip (needs the web export templates installed in Godot)."""
import os, shutil, subprocess, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEB = os.path.join(ROOT, "builds", "web")
OUT = os.path.join(ROOT, "builds", "shapeshifter-the-chase-web.zip")

godot = sys.argv[1] if len(sys.argv) > 1 else "godot"
shutil.rmtree(WEB, ignore_errors=True)
os.makedirs(WEB)
subprocess.run([godot, "--headless", "--path", ROOT, "--import"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
subprocess.run([godot, "--headless", "--path", ROOT, "--export-release", "Web: The Chase", os.path.join(WEB, "index.html")],
               check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
shutil.copy(os.path.join(ROOT, "tools", "web", "loading.png"), os.path.join(WEB, "index.png"))
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for name in sorted(os.listdir(WEB)):
        z.write(os.path.join(WEB, name), name)
print("done:", OUT, round(os.path.getsize(OUT) / 1e6, 1), "MB")
