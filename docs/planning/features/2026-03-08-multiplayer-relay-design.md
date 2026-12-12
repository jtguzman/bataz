# Multiplayer Relay Design

> Created: 2026-03-08
> Status: Approved

## Overview

Replace SpacetimeDB (M9) with a lightweight WebSocket relay server. The relay forwards messages between two players in a room — it does not validate game logic. Godot uses `WebSocketPeer` (built-in, no plugins), which works on Web, Windows, Android, and iOS.

---

## Architecture

```
Player 1 (Godot WebSocketPeer)
        │  ws://localhost:5000  (dev)
        │  wss://relay.domain.com  (prod)
        ▼
  Node.js relay server (~60 lines, ws library)
  Map { "KXBT": { p1: WebSocket, p2: WebSocket | null } }
        │
        ▼
Player 2 (Godot WebSocketPeer)
```

The relay is a pure message forwarder. No game state, no DB, no validation.

---

## Room Lifecycle

1. P1 opens lobby → sends `CREATE_ROOM` → relay assigns 4-letter code (e.g. "KXBT") → responds `ROOM_CREATED`
2. P1 displays code on screen
3. P2 enters code → sends `JOIN_ROOM("KXBT")` → relay connects both → broadcasts `GAME_START(slot: 1|2)`
4. During game: active player sends `GAME_ACTION` → relay forwards identical payload to opponent
5. On disconnect → relay sends `OPPONENT_DISCONNECTED` to the other player → removes room

---

## Message Protocol (JSON over WebSocket)

### Client → Server

```json
{ "type": "CREATE_ROOM" }
{ "type": "JOIN_ROOM", "code": "KXBT" }
{ "type": "GAME_ACTION", "payload": { ... } }
```

### Server → Client

```json
{ "type": "ROOM_CREATED", "code": "KXBT", "slot": 1 }
{ "type": "ROOM_JOINED", "slot": 2 }
{ "type": "GAME_START", "slot": 1 }
{ "type": "GAME_ACTION", "payload": { ... } }
{ "type": "OPPONENT_DISCONNECTED" }
{ "type": "ERROR", "message": "Room not found" }
```

### GAME_ACTION payload

Serializes existing TurnManager/GameManager state — no new format invented:

```json
{
  "action": "PLAY_CARD",
  "card_type": "MOVEMENT",
  "data": { ... }
}
```

Actions: `PLAY_CARD`, `MOVE_PAWN`, `ATTACK`, `DEFENSE_RESPONSE`, `END_TURN`

---

## Server

**Location:** `server/relay/`

```
server/relay/
├── index.js      # WebSocket relay (~60 lines)
└── package.json
```

**Port:** 5000

**State:** In-memory `Map` only. No database. SQLite can be added later for game history if needed.

---

## Godot Integration

### Files changed

| File | Action |
|---|---|
| `res://network/relay_client.gd` | NEW — replaces SpacetimeClient.gd |
| `res://scripts/network/network_manager.gd` | MODIFY — simplify for relay |
| `res://scripts/ui/lobby.gd` | MODIFY — Create/Join room UI |
| `res://scenes/ui/lobby.tscn` | MODIFY — add code field + buttons |

Files deleted: `res://network/SpacetimeClient.gd`, `res://network/SpacetimeClient.ts`, `res://scenes/network/spacetime_client.tscn`, `server/bataz-server/Lib.cs`

### URL configuration

```
Project Settings → network/relay_url = "ws://localhost:5000"
```

Switch to production by changing this one setting. Same build works for local and prod.

### Signal contract (unchanged)

`relay_client.gd` emits the same signals NetworkManager already connects to — `board.gd` and `hud.gd` require no changes.

---

## Local Development Flow

```
Terminal:    node server/relay/index.js   (port 5000)

Godot:       Two game instances connect to ws://localhost:5000
             P1 creates room → shares code → P2 joins → game starts

Web export:  HTML5 export opened via VS Code Live Server
             ws://localhost:5000 works without TLS on localhost
```

---

## Production Deploy (EC2)

- EC2 t2.micro (free tier 12 months, then ~$8/month)
- Node.js + `ws` library
- pm2 for auto-restart
- Let's Encrypt (certbot) for WSS/TLS
- Update `network/relay_url` to `wss://relay.yourdomain.com`

---

## What Does NOT Change

- `board.gd` — no changes
- `hud.gd` — no changes
- `game_manager.gd`, `turn_manager.gd`, `card_system.gd` — no changes
- `main.gd` — online guards already present, minor cleanup only
