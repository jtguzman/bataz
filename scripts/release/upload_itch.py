#!/usr/bin/env python3
"""Sube el build web de Bataz a itch.io.

⚠️  La API v1 de itch.io NO expone endpoints de upload de builds — la
    subida se hace desde el dashboard web (drag & drop) o con butler
    (que usa una API interna no documentada con auth de browser).

Este helper:
  1. Verifica que el build zip exista.
  2. Abre el dashboard de edits del juego en el navegador.
  3. Imprime instrucciones paso a paso para el drag & drop.

Uso:
    python3 scripts/release/upload_itch.py [ruta_al_zip]

Env opcional:
    ITCH_GAME_SLUG   slug del juego (default: bataz)
    ITCH_USER        usuario de itch (default: sw1tchcat)
"""
import os
import sys
import webbrowser

BUILD_ZIP = sys.argv[1] if len(sys.argv) > 1 else "/tmp/bataz_web_build.zip"
USER = os.environ.get("ITCH_USER", "sw1tchcat")
SLUG = os.environ.get("ITCH_GAME_SLUG", "bataz")
DASHBOARD_URL = f"https://{USER}.itch.io/{SLUG}/edits"
GAME_URL = f"https://{USER}.itch.io/{SLUG}"


def main() -> int:
    if not os.path.isfile(BUILD_ZIP):
        print(f"✗ Build zip no encontrado: {BUILD_ZIP}")
        print("  Exportá primero:  godot --headless --export-release \"Web\"")
        return 1

    size_mb = os.path.getsize(BUILD_ZIP) / (1024 * 1024)
    print(f"✓ Build listo: {BUILD_ZIP} ({size_mb:.1f} MB)")
    print()
    print("⚠️  itch.io API v1 no expone upload de builds (es interno del dashboard).")
    print("   Abrimos el dashboard de edición — subís el zip con drag & drop.")
    print()
    print(f"   Dashboard: {DASHBOARD_URL}")
    print(f"   Página pública: {GAME_URL}")
    print()
    print("Pasos en el dashboard:")
    print("  1. Sección 'Uploads' → 'Upload files'")
    print("  2. Arrastrá /tmp/bataz_web_build.zip (o clic para elegir)")
    print("  3. Marcá la casilla 'This file will be played in the browser'")
    print("  4. Botón 'Save & view page'")
    print()
    try:
        webbrowser.open(DASHBOARD_URL)
        print("→ Dashboard abierto en el navegador.")
    except Exception as e:
        print(f"→ No se pudo abrir el navegador: {e}")
        print(f"  Abrí manualmente: {DASHBOARD_URL}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
