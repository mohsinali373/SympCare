"""Capture authentic screenshots of the running Flutter web application using headless Chrome.
"""
import os, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WEB_DIR = ROOT / 'mobile' / 'build' / 'web'
CHROME_PATH = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
SCREENSHOTS_DIR = ROOT / 'docs' / 'screenshots'
SCREENSHOTS_DIR.mkdir(parents=True, exist_ok=True)

if not Path(CHROME_PATH).exists():
    # Try Edge
    CHROME_PATH = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

print(f"Using browser: {CHROME_PATH}")

def main():
    # Start web server for Flutter build
    print("Starting web server on http://127.0.0.1:8080 ...")
    web_server = subprocess.Popen(
        [sys.executable, '-m', 'http.server', '8080', '--directory', str(WEB_DIR)],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL
    )

    try:
        time.sleep(2)
        viewports = [
            ("mobile-auth-phone.png", 412, 915),
            ("mobile-auth-tablet.png", 800, 1200),
            ("mobile-auth-desktop.png", 1280, 800),
        ]

        for filename, width, height in viewports:
            out_file = SCREENSHOTS_DIR / filename
            print(f"Capturing {filename} ({width}x{height}) ...")
            cmd = [
                CHROME_PATH,
                '--headless=new',
                '--disable-gpu',
                '--no-sandbox',
                f'--window-size={width},{height}',
                f'--screenshot={str(out_file)}',
                '--virtual-time-budget=6000',
                'http://127.0.0.1:8080'
            ]
            res = subprocess.run(cmd, capture_output=True, timeout=30)
            if out_file.exists() and out_file.stat().st_size > 1000:
                print(f"Captured: {out_file} ({out_file.stat().st_size} bytes)")
            else:
                print(f"Warning: {filename} capture returned {res.returncode}, size: {out_file.stat().st_size if out_file.exists() else 0}")

    finally:
        web_server.terminate()
        try: web_server.wait(timeout=3)
        except: web_server.kill()

if __name__ == '__main__':
    main()
