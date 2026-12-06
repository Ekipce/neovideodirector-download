"""Downloads the latest Neo Video Director app files (the same package the Windows setup and the app's own updates
use) into <root>/app, keeping the user's catalog.json and config.json. Usage: python bootstrap.py <root>"""
import hashlib, io, json, os, ssl, sys, time, urllib.request, zipfile

BASE = "https://raw.githubusercontent.com/Ekipce/neovideodirector-download/main/latest/"
STARTERS = {"characters/robot.glb": "https://raw.githubusercontent.com/mrdoob/three.js/dev/examples/models/gltf/RobotExpressive/RobotExpressive.glb",
            "animals/fox.glb": "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/Fox/glTF-Binary/Fox.glb"}


def fetch(url, label=""):
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "NeoVideoDirector-Mac"})
            with urllib.request.urlopen(req, timeout=120, context=ssl.create_default_context()) as r:
                total, out = int(r.headers.get("Content-Length") or 0), io.BytesIO()
                while True:
                    b = r.read(1 << 20)
                    if not b:
                        break
                    out.write(b)
                    if label and total:
                        print(f"\r    {label} {out.tell() * 100 // total}%", end="", flush=True)
                if label:
                    print()
                return out.getvalue()
        except Exception as e:
            print(f"    retrying ({e})")
            time.sleep(3 + attempt * 3)
    raise SystemExit(f"could not download {url}")


def main():
    root = sys.argv[1]
    app = os.path.join(root, "app")
    man = json.loads(fetch(BASE + f"manifest.json?t={int(time.time())}"))
    data = b""
    for i, p in enumerate(man["parts"]):
        chunk = fetch(BASE + p["file"], f"part {i + 1} of {len(man['parts'])}")
        if hashlib.sha256(chunk).hexdigest() != p["sha256"]:
            raise SystemExit("a downloaded part is damaged; open the app again to retry")
        data += chunk
    z = zipfile.ZipFile(io.BytesIO(data))
    prefix = "NeoVideoDirector-Setup/app/"
    real = os.path.realpath(app)
    for n in z.namelist():
        if not n.startswith(prefix) or n.endswith("/"):
            continue
        rel = n[len(prefix):]
        dst = os.path.realpath(os.path.join(app, rel))
        if not dst.startswith(real + os.sep):
            continue
        if os.path.basename(rel) in ("catalog.json", "config.json") and os.path.exists(dst):
            continue  # the user's library and settings stay
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(dst, "wb") as f:
            f.write(z.read(n))
    for rel, url in STARTERS.items():
        dst = os.path.join(app, "agent", "assets", rel)
        if not os.path.exists(dst):
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with open(dst, "wb") as f:
                f.write(fetch(url))
    print(f"    Neo Video Director {man['version']} installed")


main()
