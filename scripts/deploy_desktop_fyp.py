"""Deploy fully self-contained SympCare-FYP to Desktop.
Copies project code, database, ml models, dataset, documentation, and embeds portable Python and Flutter SDKs.
"""
import json, os, shutil, subprocess, sys
from pathlib import Path

DESKTOP = Path(os.environ['USERPROFILE']) / 'Desktop'
SOURCE_DIR = Path(__file__).resolve().parents[1]
TARGET_DIR = DESKTOP / 'SympCare-FYP'
CODEX_WORK = Path(r"C:\Users\ZOVARI LAPTOP\Documents\Codex\2026-11-03\referenced-chatgpt-conversation-this-is-an\work")

print(f"Deploying from: {SOURCE_DIR}")
print(f"Deploying to:   {TARGET_DIR}")

TARGET_DIR.mkdir(parents=True, exist_ok=True)
print(f"Target directory {TARGET_DIR} verified.")

# Directories and files to copy
ITEMS_TO_COPY = [
    'backend',
    'database',
    'dataset',
    'docs',
    'firebase',
    'ml',
    'mobile',
    'scripts',
    '.vscode',
    '.gitignore',
    'Complete-Local-Setup.cmd',
    'DESIGN.md',
    'Install-OnDesktop.ps1',
    'README.md',
    'Start-Backend.cmd',
    'Start-Mobile.cmd',
]

EXCLUDE_PATTERNS = shutil.ignore_patterns(
    '__pycache__', '*.pyc', '.pytest_cache', '.local-cache',
    'ephemeral', 'linux', 'macos', 'windows', 'ios'
)

for item in ITEMS_TO_COPY:
    src = SOURCE_DIR / item
    dst = TARGET_DIR / item
    if not src.exists():
        continue
    if src.is_dir():
        if dst.exists():
            shutil.rmtree(dst)
        shutil.copytree(src, dst, ignore=EXCLUDE_PATTERNS)
        print(f"Copied directory: {item}")
    else:
        shutil.copy2(src, dst)
        print(f"Copied file: {item}")

# Copy portable tools into .tools so the project never depends on Codex folder
tools_dir = TARGET_DIR / '.tools'
tools_dir.mkdir(parents=True, exist_ok=True)

py_src = CODEX_WORK / 'python'
py_dst = tools_dir / 'python'
if py_src.exists() and not (py_dst / 'python.exe').exists():
    print("Copying portable Python to .tools/python ...")
    if py_dst.exists():
        shutil.rmtree(py_dst)
    shutil.copytree(py_src, py_dst, ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
    print("Portable Python copied.")

flutter_src = CODEX_WORK / 'flutter'
flutter_dst = tools_dir / 'flutter'
if flutter_src.exists() and not (flutter_dst / 'bin' / 'flutter.bat').exists():
    print("Copying portable Flutter SDK (bin + packages) to .tools/flutter ...")
    if flutter_dst.exists():
        shutil.rmtree(flutter_dst)
    flutter_dst.mkdir(parents=True, exist_ok=True)
    for sub in ['bin', 'packages']:
        s = flutter_src / sub
        d = flutter_dst / sub
        if s.exists():
            print(f"Copying flutter/{sub} ...")
            shutil.copytree(s, d, ignore=shutil.ignore_patterns('.git', 'cache/lockfile', '__pycache__'))
    for f in flutter_src.glob('*'):
        if f.is_file():
            shutil.copy2(f, flutter_dst / f.name)
    print("Portable Flutter copied.")

# Write independent local-runtime.json
runtime_config = {
    "python": str(py_dst / "python.exe") if (py_dst / "python.exe").exists() else str(py_src / "python.exe"),
    "flutter": str(flutter_dst / "bin" / "flutter.bat") if (flutter_dst / "bin" / "flutter.bat").exists() else str(flutter_src / "bin" / "flutter.bat")
}
(TARGET_DIR / 'local-runtime.json').write_text(json.dumps(runtime_config, indent=2), encoding='utf-8')
print("Wrote independent local-runtime.json in target project.")

# Try opening in VS Code
code_cmd = shutil.which('code') or r"C:\Users\ZOVARI LAPTOP\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd"
if Path(code_cmd).exists() or shutil.which('code'):
    try:
        subprocess.run([str(code_cmd), str(TARGET_DIR)], check=False)
        print("Opened SympCare-FYP in VS Code.")
    except Exception as e:
        print(f"Could not open in VS Code: {e}")

print("=" * 60)
print(f"DEPLOYMENT COMPLETE: {TARGET_DIR}")
print("=" * 60)
