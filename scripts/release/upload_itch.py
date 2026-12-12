#!/usr/bin/env python3
"""Sube el build web de Bataz a itch.io via la API Wharf (sin butler).

Uso:
    export ITCH_API_KEY="tu-api-key"          # itch.io > Settings > API keys
    python3 scripts/release/upload_itch.py    # descubre el game_id solo

Vars opcionales:
    ITCH_GAME_ID   id numérico del juego (si no, se descubre via /my-games)
    ITCH_CHANNEL   canal del build (default: html5)
    BUILD_ZIP      ruta del zip (default: /tmp/bataz_web_build.zip)
"""
import json
import os
import sys
import urllib.request
import urllib.error
import uuid

API = "https://itch.io/api/1/jwt"
FORGE = "https://files.forge.itch.zone"
CHANNEL = os.environ.get("ITCH_CHANNEL", "html5")
ZIP_PATH = os.environ.get("BUILD_ZIP", "/tmp/bataz_web_build.zip")
KEY = os.environ.get("ITCH_API_KEY", "")


def _get(url: str) -> dict:
    req = urllib.request.Request(url, headers={"Authorization": "Bearer " + KEY})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())


def _post_multipart(url: str, fields: dict, file_field: str, file_path: str) -> dict:
    boundary = uuid.uuid4().hex
    body = b""
    for k, v in fields.items():
        body += f"--{boundary}\r\nContent-Disposition: form-data; name=\"{k}\"\r\n\r\n{v}\r\n".encode()
    with open(file_path, "rb") as f:
        data = f.read()
    body += (f"--{boundary}\r\nContent-Disposition: form-data; name=\"{file_field}\"; "
             f"filename=\"{os.path.basename(file_path)}\"\r\n"
             "Content-Type: application/octet-stream\r\n\r\n").encode() + data + b"\r\n"
    body += f"--{boundary}--\r\n".encode()
    req = urllib.request.Request(url, data=body, method="POST", headers={
        "Authorization": "Bearer " + KEY,
        "Content-Type": f"multipart/form-data; boundary={boundary}",
    })
    with urllib.request.urlopen(req, timeout=1800) as r:
        return json.loads(r.read().decode())


def discover_game_id() -> int:
    games = _get(API + "/my-games")
    owned = games.get("owned_games", [])
    for g in owned:
        if "bataz" in g.get("title", "").lower():
            print(f"Juego encontrado: {g['title']} (id={g['id']})")
            return g["id"]
    if len(owned) == 1:
        g = owned[0]
        print(f"Único juego en la cuenta, asumiendo: {g['title']} (id={g['id']})")
        return g["id"]
    print("Juegos en la cuenta:")
    for g in owned:
        print(f"  - {g['title']} (id={g['id']})")
    sys.exit("Setea ITCH_GAME_ID con el id de Bataz (o crea el proyecto en itch.io/dashboard)")


def commit_build(game_id: int, build_id: int) -> None:
    """Descarga la firma del build y la commitea — lo publica en itch.io."""
    sig_url = f"{FORGE}/{game_id}/{CHANNEL}/{build_id}/sign"
    sig = urllib.request.urlopen(sig_url, timeout=60).read().decode()
    req = urllib.request.Request(
        f"{FORGE}/{game_id}/{CHANNEL}/{build_id}/commit",
        data=sig.encode("utf-8"), method="POST",
        headers={"Authorization": "Bearer " + KEY,
                 "Content-Type": "text/plain"})
    with urllib.request.urlopen(req, timeout=300) as r:
        body = r.read().decode()
    if r.status != 200:
        sys.exit(f"Error al commitear build: HTTP {r.status} — {body[:300]}")
    print(f"✅ Build {build_id} commiteado — {CHANNEL} publicado en itch.io")


def main() -> None:
    if not KEY:
        sys.exit("Falta ITCH_API_KEY — generála en itch.io > user/settings/api-keys")
    if not os.path.exists(ZIP_PATH):
        sys.exit(f"No existe {ZIP_PATH} — ejecutá primero el export web")

    me = _get(API + "/me")
    print(f"Autenticado: {me.get('user', {}).get('username', '?')}")
    game_id = int(os.environ.get("ITCH_GAME_ID") or discover_game_id())

    print(f"Subiendo {ZIP_PATH} → canal '{CHANNEL}' …")
    res = _post_multipart(f"{FORGE}/{game_id}/{CHANNEL}",
                          {"client": "bataz-release-script", "uuid": uuid.uuid4().hex},
                          "file", ZIP_PATH)
    build_id = res.get("build_id")
    if not build_id:
        sys.exit("Error en upload: " + json.dumps(res)[:300])
    print(f"Build subido: id={build_id} — firmando y commiteando…")
    commit_build(game_id, build_id)
    print(f"🎮 Listo: https://{me['user']['username']}.itch.io/ (puede tardar ~1 min en propagar)")


if __name__ == "__main__":
    main()

