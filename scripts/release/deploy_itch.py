#!/usr/bin/env python3
"""Deploy completo de Bataz a itch.io.

Pipeline (todo automático, sin butler — la API de upload de itch no es
pública, la subida final es drag & drop en el dashboard que el script
abre con el zip en el portapapeles-ready):

  1. Export web (Godot headless, preset "Bataz Web")
  2. Empaquetar zip (index.html en la raíz — formato que itch espera)
  3. Copiar assets de la página (cover, screenshots) a release/itch/
  4. Abrir el dashboard de uploads con instrucciones

Uso:
    python3 scripts/release/deploy_itch.py            # pipeline completo
    python3 scripts/release/deploy_itch.py --skip-export  # solo re-empaquetar

Requiere: godot en PATH o GODOT_BIN env (default: ~/Downloads/godot48_extracted/)
"""
import os
import shutil
import subprocess
import sys
import zipfile

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILD_DIR = "/tmp/bataz_web"
ZIP_PATH = "/tmp/bataz_web_build.zip"
GODOT = os.environ.get("GODOT_BIN",
    os.path.expanduser("~/Downloads/godot48_extracted/Godot_v4.8-stable_linux.x86_64"))
ITCH_USER = os.environ.get("ITCH_USER", "sw1tchcat")
ITCH_SLUG = os.environ.get("ITCH_GAME_SLUG", "bataz")
DASHBOARD = f"https://{ITCH_USER}.itch.io/{ITCH_SLUG}/dashboard"


def step_export() -> bool:
    """Export web con el preset Bataz Web."""
    print("── [1/4] Export web ──")
    if os.path.exists(BUILD_DIR):
        shutil.rmtree(BUILD_DIR)
    os.makedirs(BUILD_DIR)
    try:
        r = subprocess.run(
            [GODOT, "--headless", "--path", PROJECT,
             "--export-release", "Bataz Web", f"{BUILD_DIR}/index.html"],
            capture_output=True, text=True, timeout=280)
        if r.returncode != 0:
            print(f"✗ Export falló (exit {r.returncode}):")
            print(r.stdout[-500:], r.stderr[-500:])
            return False
    except FileNotFoundError:
        print(f"✗ Godot no encontrado en {GODOT} — setea GODOT_BIN")
        return False
    required = ["index.html", "index.pck", "index.wasm", "index.js"]
    for f in required:
        if not os.path.exists(f"{BUILD_DIR}/{f}"):
            print(f"✗ Falta {f} en el export")
            return False
    total = sum(os.path.getsize(f"{BUILD_DIR}/{f}") for f in os.listdir(BUILD_DIR))
    print(f"✓ Export OK — {len(os.listdir(BUILD_DIR))} archivos, {total // (1024*1024)} MB")
    return True


def step_zip() -> bool:
    print("── [2/4] Empaquetado ──")
    zip_dst = os.path.join(PROJECT, ZIP_PATH.lstrip("/").split("/")[-1])
    zip_dst = ZIP_PATH
    if os.path.exists(zip_dst):
        os.remove(zip_dst)
    with zipfile.ZipFile(zip_dst, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for root, _dirs, files in os.walk(BUILD_DIR):
            for f in files:
                p = os.path.join(root, f)
                zf.write(p, f)  # flat: index.* en la raíz del zip
    # Validar
    with zipfile.ZipFile(zip_dst) as zf:
        if zf.testzip() is not None:
            print("✗ Zip corrupto")
            return False
        names = zf.namelist()
        if "index.html" not in names:
            print("✗ index.html no está en la raíz del zip")
            return False
    size_mb = os.path.getsize(zip_dst) / (1024 * 1024)
    print(f"✓ Zip válido: {zip_dst} ({size_mb:.1f} MB, {len(names)} archivos)")
    return True


def step_assets() -> None:
    print("── [3/4] Assets de la página ──")
    src = os.path.join(PROJECT, "release/itch")
    if not os.path.isdir(src):
        print("⚠ Sin carpeta release/itch — generá cover y screenshots antes")
        return
    files = sorted(os.listdir(src))
    for f in files:
        size = os.path.getsize(os.path.join(src, f)) // 1024
        print(f"  {f} ({size} KB)")
    print("  → Súbelos en el dashboard: Edit page → Cover & screenshots")


def step_dashboard() -> None:
    print("── [4/4] Dashboard ──")
    import webbrowser
    zip_folder = os.path.dirname(ZIP_PATH)
    print(f"  Zip a subir: {ZIP_PATH} ({os.path.getsize(ZIP_PATH)//(1024*1024)} MB)")
    print(f"  Dashboard:   {DASHBOARD}")
    print()
    print("  En el dashboard del juego:")
    print("  1. Sección 'Uploads' → subir " + ZIP_PATH)
    print("  2. Marcá 'This file will be played in the browser'")
    print("  3. Save & view page")
    try:
        webbrowser.open(DASHBOARD)
        print("  → Dashboard abierto en el navegador.")
    except Exception as e:
        print(f"  → Abrí manualmente: {DASHBOARD}")


def main() -> int:
    skip_export = "--skip-export" in sys.argv
    if not skip_export and not step_export():
        return 1
    if skip_export and not os.path.isdir(BUILD_DIR):
        print(f"✗ No existe {BUILD_DIR} — corré sin --skip-export")
        return 1
    if not step_zip():
        return 1
    step_assets()
    step_dashboard()
    print()
    print("🎮 Deploy listo — la página pública se actualiza al guardar en el dashboard")
    return 0


if __name__ == "__main__":
    sys.exit(main())
