"""Build with the official editor and verify the portable game before publishing it."""
from pathlib import Path
from hashlib import sha256
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED
import shutil
import json
import os
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
TOOLS = ROOT / ".tools"
OUT = ROOT / "out"
RELEASE = ROOT / "Release"
EDITOR = TOOLS / "Godot_v4.4.1-stable_win64_console.exe"
for path in (TOOLS, OUT, RELEASE):
    path.mkdir(exist_ok=True)
if not EDITOR.exists():
    archive = TOOLS / "editor.zip"
    subprocess.run(["curl.exe","-fsSL","--retry","3","-o",archive,"https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_win64.exe.zip"],check=True)
    if sha256(archive.read_bytes()).hexdigest() != "1c729738f42e43036a7147838aa9fa56d62101cf90884f315e1ab525e8e69d61":
        raise RuntimeError("Editor checksum mismatch")
    with ZipFile(archive) as z:
        z.extractall(TOOLS)
if not (TOOLS / "windows_release_x86_64.exe").exists():
    subprocess.run([sys.executable,"scripts/fetch_template.py"],check=True)

if sha256((TOOLS/"windows_release_x86_64.exe").read_bytes()).hexdigest() != "b493c1d53fb915f7805f360cfe42d1c3126e720dfc234a4b0f2feb99200f9a4b":
    raise RuntimeError("Export template checksum mismatch")

def editor_run(name,args):
    log = OUT / (name+".log")
    with log.open("wb") as output:
        subprocess.run([EDITOR,"--headless","--path","game",*args],stdout=output,stderr=subprocess.STDOUT,check=True)
    validate_log(log)

def validate_log(path):
    lines = path.read_text(encoding="utf-8",errors="replace").splitlines()
    errors = [line for line in lines if line.startswith(("ERROR:", "SCRIPT ERROR:"))]
    if errors:
        raise RuntimeError(str(path)+"\n"+"\n".join(errors[:8]))

def verify(folder,phase='qa'):
    result = OUT / phase
    result.mkdir(exist_ok=True)
    report = result / "report.json"
    report.unlink(missing_ok=True)
    log = result / "runtime.log"
    env = dict(os.environ, HTTP_PROXY="http://127.0.0.1:1", HTTPS_PROXY="http://127.0.0.1:1", ALL_PROXY="http://127.0.0.1:1")
    args = [folder/"ViceReality.exe","--resolution","1920x1080","--log-file",log,"--","--qa","--qa-dir="+str(result)]
    if phase != "qa":
        args.append("--"+phase)
    run = subprocess.run(args,cwd=folder,env=env,timeout=225)
    if not report.exists():
        raise RuntimeError(f"No QA report (exit {run.returncode}); see {log}")
    record = json.loads(report.read_text())
    if run.returncode or not record["passed"]:
        raise RuntimeError(str([c["name"] for c in record["checks"] if not c["passed"]]))
    validate_log(log)
    print(phase,len(record["checks"]),"checks passed",flush=True)

with TemporaryDirectory(prefix="TideglassBuild-") as temp:
    folder = Path(temp)/"ViceReality"
    folder.mkdir()
    exe = folder/"ViceReality.exe"
    editor_run("import",["--editor","--import"])
    editor_run("export",["--export-release","Windows Desktop",exe])
    editor_resource = TOOLS/"rcedit.exe"
    if not editor_resource.exists():
        subprocess.run(["curl.exe","-fsSL","--retry","3","-o",editor_resource,"https://github.com/electron/rcedit/releases/download/v2.0.0/rcedit-x64.exe"],check=True)
    if sha256(editor_resource.read_bytes()).hexdigest() != "3e7801db1a5edbec91b49a24a094aad776cb4515488ea5a4ca2289c400eade2a":
        raise RuntimeError("Resource editor checksum mismatch")
    icon = ROOT/"release-files/aswis.ico"
    subprocess.run([editor_resource,exe,"--set-icon",icon,"--set-version-string","ProductName","ASWIS - City of Tides","--set-version-string","FileDescription","ASWIS - City of Tides"],check=True)
    icon_data = icon.read_bytes()
    exe_data = exe.read_bytes()
    for i in range(struct.unpack_from("<H",icon_data,4)[0]):
        length, offset = struct.unpack_from("<II",icon_data,14+i*16)
        if icon_data[offset:offset+length] not in exe_data:
            raise RuntimeError("Missing application icon resolution")
    with exe.open("rb") as stream:
        stream.seek(60)
        stream.seek(struct.unpack("<I",stream.read(4))[0])
        assert stream.read(6) == b"PE\0\0\x64\x86"
    assert (folder/"ViceReality.pck").stat().st_size > 10000
    shutil.copytree(ROOT/"release-files",folder,dirs_exist_ok=True)
    shutil.copy2(ROOT/"game/world_art/kenney/License.txt",folder/"KENNEY-LICENSE.txt")
    archive=Path(temp)/"ViceReality-Windows-x64.zip"
    with ZipFile(archive,"w",ZIP_DEFLATED,compresslevel=5) as z:
        for path in sorted(folder.iterdir()):
            z.write(path, "ViceReality/"+path.name)
    with ZipFile(archive) as z:
        assert z.testzip() is None
        z.extractall(Path(temp)/"extracted")
    portable = Path(temp)/"extracted"/"ViceReality"
    verify(portable,"home-park")
    verify(portable,"flight")
    verify(portable,"systems")
    verify(portable)
    verify(portable,"reopen")
    shutil.copytree(portable,RELEASE/"ViceReality",dirs_exist_ok=True)
    shutil.copy2(archive,RELEASE/archive.name)
    checks = [RELEASE/archive.name,*sorted((RELEASE/"ViceReality").iterdir())]
    (RELEASE/"SHA256SUMS.txt").write_text("".join(f"{sha256(p.read_bytes()).hexdigest()}  {p.relative_to(RELEASE).as_posix()}\n" for p in checks))
    print("Published",RELEASE/archive.name,archive.stat().st_size)
