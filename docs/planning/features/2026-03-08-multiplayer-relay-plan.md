# Multiplayer Relay Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Replace the SpacetimeDB M9 code with a lightweight Node.js WebSocket relay and a GDScript client, enabling two-player online games via a simple room-code lobby.

**Architecture:** A Node.js process on port 5000 acts as a pure message forwarder between two players in a room. The active player runs all game logic locally and forwards actions (including dice results) over the relay. The passive player receives actions and applies them to their local game state. No server-side game logic; no database.

**Tech Stack:** Node.js + `ws` library (relay), Godot `WebSocketPeer` (built-in, no plugins, works on Web/Windows/Android/iOS).

---

## Action Protocol Reference

All in-game messages use `GAME_ACTION` wrapper:
```json
{ "type": "GAME_ACTION", "payload": { "action": "...", ...fields } }
```

| `action` | Sender | Fields |
|---|---|---|
| `PLACEMENT_CONFIRMED` | active placer | `placement: [[x,y],...]` |
| `PLAY_CARD` | attacker/mover | `card_index, card_type, die_result` (die_result only for MOVEMENT) |
| `DISCARD_AND_PASS` | active player | — |
| `MOVE_PAWN` | active player | `from:[x,y], to:[x,y]` |
| `DONE_MOVING` | active player | — |
| `DECLARE_ATTACK` | attacker | `attacker:[x,y], defender:[x,y], atk_roll, die_sides` |
| `DEFENSE_RESPONSE` | defender | `played:bool, def_roll:int, def_die_sides:int` |
| `ATTACK_RESOLVED` | attacker | `defender_pos:[x,y], survives:bool, atk_roll, def_roll` |
| `END_TURN` | active player | — |

**Dice sync rule:** Whoever rolls includes the result. The receiver skips their own roll and directly applies the received value.

---

## Task 1: Node.js relay server

**Files:**
- Create: `server/relay/package.json`
- Create: `server/relay/index.js`

**Step 1: Create package.json**

```json
{
  "name": "bataz-relay",
  "version": "1.0.0",
  "main": "index.js",
  "scripts": { "start": "node index.js" },
  "dependencies": { "ws": "^8.18.0" }
}
```

**Step 2: Create index.js**

```javascript
const { WebSocketServer } = require("ws");

const PORT = 5000;
const wss = new WebSocketServer({ port: PORT });

// rooms: Map<code, { p1: WebSocket | null, p2: WebSocket | null }>
const rooms = new Map();
// connRoom: Map<WebSocket, code>  — reverse lookup
const connRoom = new Map();

function genCode() {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let code;
  do { code = Array.from({ length: 4 }, () => chars[Math.floor(Math.random() * chars.length)]).join(""); }
  while (rooms.has(code));
  return code;
}

function send(ws, obj) {
  if (ws && ws.readyState === ws.OPEN) ws.send(JSON.stringify(obj));
}

wss.on("connection", (ws) => {
  ws.on("message", (raw) => {
    let msg;
    try { msg = JSON.parse(raw); } catch { return; }

    if (msg.type === "CREATE_ROOM") {
      const code = genCode();
      rooms.set(code, { p1: ws, p2: null });
      connRoom.set(ws, code);
      send(ws, { type: "ROOM_CREATED", code, slot: 1 });

    } else if (msg.type === "JOIN_ROOM") {
      const code = (msg.code || "").toUpperCase();
      const room = rooms.get(code);
      if (!room) { send(ws, { type: "ERROR", message: "Room not found" }); return; }
      if (room.p2) { send(ws, { type: "ERROR", message: "Room full" }); return; }
      room.p2 = ws;
      connRoom.set(ws, code);
      send(ws,     { type: "GAME_START", slot: 2 });
      send(room.p1, { type: "GAME_START", slot: 1 });

    } else if (msg.type === "GAME_ACTION") {
      const code = connRoom.get(ws);
      if (!code) return;
      const room = rooms.get(code);
      if (!room) return;
      const other = room.p1 === ws ? room.p2 : room.p1;
      send(other, msg);
    }
  });

  ws.on("close", () => {
    const code = connRoom.get(ws);
    if (!code) return;
    const room = rooms.get(code);
    if (room) {
      const other = room.p1 === ws ? room.p2 : room.p1;
      send(other, { type: "OPPONENT_DISCONNECTED" });
    }
    rooms.delete(code);
    connRoom.delete(ws);
  });
});

console.log(`Bataz relay listening on ws://localhost:${PORT}`);
```

**Step 3: Install dependencies and start**

```bash
cd server/relay && npm install
node index.js
```

Expected output: `Bataz relay listening on ws://localhost:5000`

**Step 4: Smoke test with wscat**

```bash
npx wscat -c ws://localhost:5000
# Type: {"type":"CREATE_ROOM"}
# Expected: {"type":"ROOM_CREATED","code":"XXXX","slot":1}
```

---

## Task 2: relay_client.gd

**Files:**
- Create: `res://network/relay_client.gd`

Replaces `SpacetimeClient.gd`. Uses built-in `WebSocketPeer` — no plugins needed.

**Step 1: Create the script via MCP**

```gdscript
# res://network/relay_client.gd
# WebSocket relay client — pure GDScript, no plugins.
# Works on Web, Windows, Android, iOS.
extends Node

# ── Config ──────────────────────────────────────────────────────────────────
var url: String = ""  # set by NetworkManager before connect()

# ── Signals ─────────────────────────────────────────────────────────────────
signal connected
signal disconnected
signal room_created(code: String, slot: int)
signal game_started(slot: int)
signal game_action_received(payload: Dictionary)
signal opponent_disconnected
signal relay_error(message: String)

# ── Private ──────────────────────────────────────────────────────────────────
var _ws: WebSocketPeer = WebSocketPeer.new()
var _ready_to_send: bool = false

# ── Lifecycle ────────────────────────────────────────────────────────────────

func connect_to_relay() -> void:
	var err := _ws.connect_to_url(url)
	if err != OK:
		push_error("[RelayClient] connect_to_url failed: %d" % err)

func _process(_delta: float) -> void:
	_ws.poll()
	var state := _ws.get_ready_state()
	match state:
		WebSocketPeer.STATE_OPEN:
			if not _ready_to_send:
				_ready_to_send = true
				connected.emit()
			while _ws.get_available_packet_count() > 0:
				var raw := _ws.get_packet().get_string_from_utf8()
				_handle_message(raw)
		WebSocketPeer.STATE_CLOSED:
			if _ready_to_send:
				_ready_to_send = false
				disconnected.emit()

# ── Sending ──────────────────────────────────────────────────────────────────

func create_room() -> void:
	_send({ "type": "CREATE_ROOM" })

func join_room(code: String) -> void:
	_send({ "type": "JOIN_ROOM", "code": code.to_upper() })

func send_game_action(payload: Dictionary) -> void:
	_send({ "type": "GAME_ACTION", "payload": payload })

func _send(obj: Dictionary) -> void:
	if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		push_warning("[RelayClient] tried to send while not connected")
		return
	_ws.send_text(JSON.stringify(obj))

# ── Receiving ────────────────────────────────────────────────────────────────

func _handle_message(raw: String) -> void:
	var result := JSON.parse_string(raw)
	if result == null:
		return
	var msg: Dictionary = result
	match msg.get("type", ""):
		"ROOM_CREATED":
			room_created.emit(msg.get("code", ""), msg.get("slot", 1))
		"GAME_START":
			game_started.emit(msg.get("slot", 1))
		"GAME_ACTION":
			game_action_received.emit(msg.get("payload", {}))
		"OPPONENT_DISCONNECTED":
			opponent_disconnected.emit()
		"ERROR":
			relay_error.emit(msg.get("message", "Unknown error"))
```

**Step 2: Verify via MCP**

Use `validate_script` on `res://network/relay_client.gd`. Expect: no errors.

---

## Task 3: network_manager.gd (rewrite)

**Files:**
- Overwrite: `res://scripts/network/network_manager.gd`

This is the main bridge. It keeps the same public API that `main.gd` already uses.

**Key design:**
- When **local player is active** (my_player_slot == TurnManager.current_player, or during placement): run local game logic first, then send action to relay.
- When **receiving** an action from relay: apply it directly to local autoloads, which fires signals that board.gd/hud.gd react to.

**Step 1: Overwrite the script**

```gdscript
# res://scripts/network/network_manager.gd
# Relay bridge — replaces SpacetimeDB NetworkManager.
# Register as Autoload: NetworkManager
extends Node

# ── Public state ─────────────────────────────────────────────────────────────
var is_online: bool = false
var my_player_slot: int = 0       # 1 or 2, assigned by GAME_START

# ── Signals (for lobby.gd) ───────────────────────────────────────────────────
signal connected
signal room_created(code: String)
signal game_start(slot: int)
signal join_failed(reason: String)
signal opponent_disconnected
signal event_logged(text: String)

# ── Private ──────────────────────────────────────────────────────────────────
var _client: Node   # relay_client.gd instance
# Tracks whether we have received opponent's PLACEMENT_CONFIRMED
var _opponent_placement: Array = []
var _own_placement_sent: bool = false

# ── Lifecycle ─────────────────────────────────────────────────────────────────
func _ready() -> void:
	pass

# ── Public API (called by lobby.gd and main.gd) ───────────────────────────────

func connect_online() -> void:
	is_online = true
	var relay_url: String = ProjectSettings.get_setting(
		"network/relay_url", "ws://localhost:5000")
	_client = load("res://network/relay_client.gd").new()
	_client.url = relay_url
	add_child(_client)
	_client.connected.connect(_on_connected)
	_client.room_created.connect(_on_room_created)
	_client.game_started.connect(_on_game_started)
	_client.game_action_received.connect(_on_game_action_received)
	_client.opponent_disconnected.connect(_on_opponent_disconnected)
	_client.relay_error.connect(_on_relay_error)
	_client.connect_to_relay()

func create_room() -> void:
	_client.create_room()

func join_room(code: String) -> void:
	_client.join_room(code)

# ── Outgoing: called by main.gd when is_online ────────────────────────────────

func confirm_placement() -> void:
	var placement := GameManager.placement_p1 if my_player_slot == 1 else GameManager.placement_p2
	var arr: Array = []
	for pos in placement.keys():
		arr.append([pos.x, pos.y])
	_own_placement_sent = true
	_client.send_game_action({ "action": "PLACEMENT_CONFIRMED", "placement": arr })
	# If opponent already confirmed, start game now
	if _opponent_placement.size() > 0:
		_apply_opponent_placement()

func place_pawn(_col: int, _row: int) -> void:
	pass  # Placement is local-only; board.gd renders it; confirm_placement syncs it

func remove_placement_pawn(_col: int, _row: int) -> void:
	pass  # Same — no per-pawn relay messages needed

func play_card(card_index: int) -> void:
	var player := my_player_slot
	var type := CardSystem.play_card(player, card_index)
	TurnManager.on_card_played(type)
	var payload := { "action": "PLAY_CARD", "card_index": card_index,
		"card_type": CardType.Type.keys()[type] }
	if type == CardType.Type.MOVEMENT:
		payload["die_result"] = TurnManager.movement_points
	_client.send_game_action(payload)

func discard_and_pass() -> void:
	TurnManager.on_discard_and_pass()
	_client.send_game_action({ "action": "DISCARD_AND_PASS" })

func move_pawn(from: Vector2i, to: Vector2i) -> void:
	GameManager.move_pawn(from, to)
	TurnManager.consume_movement_point()
	_client.send_game_action({ "action": "MOVE_PAWN",
		"from": [from.x, from.y], "to": [to.x, to.y] })
	if TurnManager.movement_points <= 0:
		TurnManager.on_movement_done()
		_client.send_game_action({ "action": "DONE_MOVING" })

func done_moving() -> void:
	TurnManager.on_movement_done()
	_client.send_game_action({ "action": "DONE_MOVING" })

func declare_attack(attacker: Vector2i, defender: Vector2i) -> void:
	var adjacent := GameManager.get_adjacent_allies(attacker, my_player_slot)
	var die_sides := DiceRoller.get_die_sides(adjacent)
	var atk_roll := DiceRoller.roll(die_sides)
	TurnManager.on_attack_declared_with_roll(attacker, defender, atk_roll, die_sides)
	_client.send_game_action({ "action": "DECLARE_ATTACK",
		"attacker": [attacker.x, attacker.y], "defender": [defender.x, defender.y],
		"atk_roll": atk_roll, "die_sides": die_sides })

func play_defense(card_index: int) -> void:
	var defender_slot := 3 - my_player_slot  # 1→2, 2→1
	var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
	var adjacent := GameManager.get_adjacent_allies(defender_pos, my_player_slot)
	var die_sides := DiceRoller.get_die_sides(adjacent)
	var def_roll := DiceRoller.roll(die_sides)
	CardSystem.play_card(my_player_slot, card_index)
	_client.send_game_action({ "action": "DEFENSE_RESPONSE",
		"played": true, "def_roll": def_roll, "def_die_sides": die_sides })
	# Attacker will send ATTACK_RESOLVED — do NOT resolve locally yet

func pass_defense() -> void:
	_client.send_game_action({ "action": "DEFENSE_RESPONSE", "played": false,
		"def_roll": 0, "def_die_sides": 0 })

func end_turn() -> void:
	TurnManager.end_turn()
	_client.send_game_action({ "action": "END_TURN" })

# ── Incoming: relay → local state ─────────────────────────────────────────────

func _on_connected() -> void:
	connected.emit()

func _on_room_created(code: String, _slot: int) -> void:
	room_created.emit(code)

func _on_game_started(slot: int) -> void:
	my_player_slot = slot
	game_start.emit(slot)

func _on_opponent_disconnected() -> void:
	opponent_disconnected.emit()

func _on_relay_error(message: String) -> void:
	join_failed.emit(message)

func _on_game_action_received(payload: Dictionary) -> void:
	match payload.get("action", ""):
		"PLACEMENT_CONFIRMED":
			_opponent_placement = payload.get("placement", [])
			if _own_placement_sent:
				_apply_opponent_placement()

		"PLAY_CARD":
			var remote_slot := 3 - my_player_slot
			var type_str: String = payload.get("card_type", "MOVEMENT")
			var type := _str_to_card_type(type_str)
			CardSystem.play_card(remote_slot, payload.get("card_index", 0))
			if type == CardType.Type.MOVEMENT:
				TurnManager.movement_points = payload.get("die_result", 1)
				TurnManager.phase = TurnManager.Phase.RESOLVE_MOVEMENT
				TurnManager.phase_changed.emit(TurnManager.Phase.RESOLVE_MOVEMENT)
				TurnManager.movement_rolled.emit(TurnManager.movement_points)
			else:
				TurnManager.on_card_played(type)

		"DISCARD_AND_PASS":
			TurnManager.on_discard_and_pass()

		"MOVE_PAWN":
			var from := Vector2i(payload["from"][0], payload["from"][1])
			var to   := Vector2i(payload["to"][0],   payload["to"][1])
			GameManager.move_pawn(from, to)
			TurnManager.consume_movement_point()

		"DONE_MOVING":
			TurnManager.on_movement_done()

		"DECLARE_ATTACK":
			var attacker := Vector2i(payload["attacker"][0], payload["attacker"][1])
			var defender := Vector2i(payload["defender"][0], payload["defender"][1])
			var atk_roll: int = payload.get("atk_roll", 1)
			var die_sides: int = payload.get("die_sides", 4)
			TurnManager.on_attack_declared_with_roll(attacker, defender, atk_roll, die_sides)

		"DEFENSE_RESPONSE":
			# I am the attacker receiving the defender's response.
			var played: bool = payload.get("played", false)
			var def_roll: int = payload.get("def_roll", 0)
			var def_die_sides: int = payload.get("def_die_sides", 0)
			var atk_roll: int = TurnManager.pending_attack.get("atk_roll", 0)
			var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
			var survives: bool = played and def_roll >= atk_roll
			TurnManager.on_defense_resolved_with_rolls(played, def_roll, def_die_sides)
			_client.send_game_action({ "action": "ATTACK_RESOLVED",
				"defender_pos": [defender_pos.x, defender_pos.y],
				"survives": survives, "atk_roll": atk_roll, "def_roll": def_roll })
			if not survives:
				GameManager.remove_pawn_at(defender_pos)

		"ATTACK_RESOLVED":
			# I am the defender receiving the final result.
			var defender_pos := Vector2i(payload["defender_pos"][0], payload["defender_pos"][1])
			var survives: bool = payload.get("survives", false)
			var atk_roll: int  = payload.get("atk_roll", 0)
			var def_roll: int  = payload.get("def_roll", 0)
			TurnManager.attack_resolved.emit(defender_pos, survives, atk_roll, def_roll,
				TurnManager.pending_attack.get("die_sides", 4),
				TurnManager.pending_attack.get("def_die_sides", 4))
			if not survives:
				GameManager.remove_pawn_at(defender_pos)

		"END_TURN":
			TurnManager.end_turn()

# ── Placement helper ──────────────────────────────────────────────────────────

func _apply_opponent_placement() -> void:
	var opp_slot := 3 - my_player_slot
	var opp_placement := GameManager.placement_p2 if opp_slot == 2 else GameManager.placement_p1
	opp_placement.clear()
	for pair in _opponent_placement:
		opp_placement[Vector2i(pair[0], pair[1])] = opp_slot
	GameManager.confirm_placement(1)   # triggers game start for both players
	GameManager.confirm_placement(2)

# ── Helpers ───────────────────────────────────────────────────────────────────

func _str_to_card_type(s: String) -> CardType.Type:
	match s:
		"ATTACK":  return CardType.Type.ATTACK
		"DEFENSE": return CardType.Type.DEFENSE
		_:         return CardType.Type.MOVEMENT
```

**Step 2: Validate**

Use `validate_script` on `res://scripts/network/network_manager.gd`.

> **Note:** `validate_script` will report "Identifier not found" for TurnManager/GameManager/CardSystem — this is a known false positive (autoloads not loaded at static analysis time). Not a real error.

> **Implementation note:** This plan calls `TurnManager.on_attack_declared_with_roll()` and `TurnManager.on_defense_resolved_with_rolls()`. Check `turn_manager.gd` — if these methods don't exist, add them. `on_attack_declared_with_roll(attacker, defender, atk_roll, die_sides)` should set `pending_attack` dict and emit `defense_requested`; `on_defense_resolved_with_rolls(played, def_roll, def_die_sides)` should emit `attack_resolved` and advance phase.

---

## Task 4: Check and patch TurnManager if needed

**Files:**
- Possibly modify: `res://scripts/game/turn_manager.gd`

**Step 1: Read TurnManager**

Use `read_script` on `res://scripts/game/turn_manager.gd`.

**Step 2: Check for existing methods**

Look for `on_attack_declared` — if it internally rolls the die, add an overload:

```gdscript
# Add to turn_manager.gd if not present:
func on_attack_declared_with_roll(
		attacker: Vector2i, defender: Vector2i,
		atk_roll: int, die_sides: int) -> void:
	pending_attack = {
		"attacker_pos": attacker,
		"defender_pos": defender,
		"atk_roll": atk_roll,
		"die_sides": die_sides,
	}
	phase = Phase.RESOLVE_DEFENSE
	phase_changed.emit(Phase.RESOLVE_DEFENSE)
	defense_requested.emit(attacker, defender, atk_roll, "1d%d" % die_sides)

func on_defense_resolved_with_rolls(
		played: bool, def_roll: int, def_die_sides: int) -> void:
	var atk_roll: int  = pending_attack.get("atk_roll", 0)
	var die_sides: int = pending_attack.get("die_sides", 4)
	var defender_pos: Vector2i = pending_attack["defender_pos"]
	var survives: bool = played and def_roll >= atk_roll
	attack_resolved.emit(defender_pos, survives, atk_roll, def_roll,
		die_sides, def_die_sides)
	phase = Phase.END
	phase_changed.emit(Phase.END)
```

**Step 3: Validate TurnManager**

Use `validate_script`. Fix any errors before proceeding.

---

## Task 5: Update lobby.gd

**Files:**
- Modify: `res://scripts/ui/lobby.gd`

Changes: update `connect()` calls to use new NM signals (`room_created`, `game_start` instead of `game_created`, `game_joined`). Change expected code length from 6 to 4 chars. Update display text.

**Step 1: Identify lines to change**

In `_ready()`:
```gdscript
# OLD:
NetworkManager.game_created.connect(_on_game_created)
NetworkManager.game_joined.connect(_on_game_joined)
# NEW:
NetworkManager.room_created.connect(_on_room_created)
NetworkManager.game_start.connect(_on_game_start)
```

In `_on_join_game_pressed()`:
```gdscript
# OLD: code.length() != 6
# NEW: code.length() != 4
```
Also change `_join_code_input.max_length = 6` → `= 4` and placeholder text.

In `_on_create_game_pressed()`:
```gdscript
# OLD:
NetworkManager._client.create_game()
# NEW:
NetworkManager.create_room()
```

In `_on_join_game_pressed()`:
```gdscript
# OLD:
NetworkManager._client.join_game(code)
# NEW:
NetworkManager.join_room(code)
```

Rename callbacks:
```gdscript
# OLD: _on_game_created(_gid, join_code) / _on_game_joined(_gid)
# NEW:
func _on_room_created(code: String) -> void:
	_status_label.text = "Room created!"
	_join_code_display.text = "Your code: %s" % code
	_join_code_display.visible = true
	_waiting_label.text = "Waiting for opponent…"

func _on_game_start(slot: int) -> void:
	_active = false
	_status_label.text = "Starting game (slot %d)…" % slot
	_waiting_label.text = ""
	await _stop_music()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
```

In `_on_connected()`:
```gdscript
# OLD: NetworkManager._client.join_game(...) / NetworkManager._client.create_game()
# NEW:
func _on_connected() -> void:
	_status_label.text = "Connected"
	var code := _join_code_input.text.strip_edges().to_upper()
	if code.length() == 4:
		NetworkManager.join_room(code)
	else:
		NetworkManager.create_room()
```

**Step 2: Apply all changes using MCP `edit_script` or `create_script`**

> Use `create_script` (full overwrite) to avoid `edit_script` corruption bugs.

**Step 3: Validate**

Use `validate_script` on `res://scripts/ui/lobby.gd`.

---

## Task 6: Update main.gd online guards

**Files:**
- Modify: `res://scripts/game/main.gd`

Only two changes needed:

**Change 1:** `_on_placement_confirmed` — remove `NetworkManager.confirm_placement()` call. In relay mode, `main.gd` calls it directly. Actually, keep the call — NetworkManager.confirm_placement() is defined and works.

Actually no changes needed to `main.gd` if NetworkManager keeps the same method names. Verify:
- `NetworkManager.is_online` ✅ kept
- `NetworkManager.my_player_slot` ✅ kept
- `NetworkManager.play_card(card_index)` ✅ kept
- `NetworkManager.move_pawn(from, to)` ✅ kept
- `NetworkManager.done_moving()` ✅ kept
- `NetworkManager.declare_attack(attacker, defender)` ✅ kept
- `NetworkManager.play_defense(card_index)` ✅ kept
- `NetworkManager.pass_defense()` ✅ kept
- `NetworkManager.end_turn()` ✅ kept
- `NetworkManager.confirm_placement()` ✅ kept
- `NetworkManager.place_pawn(col, row)` ✅ kept (no-op)
- `NetworkManager.remove_placement_pawn(col, row)` ✅ kept (no-op)
- `NetworkManager.discard_and_pass()` ✅ kept

**No changes to main.gd needed.** ✅

---

## Task 7: Project Settings + relay_url

**Step 1: Add project setting via MCP**

```
set_project_setting: "network/relay_url" = "ws://localhost:5000"
```

Or use `execute_editor_script`:
```gdscript
ProjectSettings.set_setting("network/relay_url", "ws://localhost:5000")
ProjectSettings.save()
```

**Step 2: Reload project to pick up setting**

Use `reload_project` MCP tool.

---

## Task 8: Delete SpacetimeDB files

**Files to delete:**
- `res://network/SpacetimeClient.gd`
- `res://network/SpacetimeClient.ts`
- `res://scenes/network/spacetime_client.tscn`
- `res://server/bataz-server/Lib.cs` (or leave — no harm)

Use `delete_scene` for the .tscn, and file system tools for the .gd/.ts files.

Also remove autoload for old NetworkManager if it changed path — check Project Settings > Autoload.

---

## Task 9: Integration test (local, two Godot windows)

**Step 1: Start relay**

```bash
cd server/relay && node index.js
# Expected: "Bataz relay listening on ws://localhost:5000"
```

**Step 2: Run two Godot instances**

- Instance 1: F5 (run project)
- Instance 2: Open another Godot editor window → run project (or use `play_scene`)

**Step 3: Test room creation**

Instance 1: Click "Play Online" → "Create Game"
Expected: Status shows "Room created!" and 4-letter code

**Step 4: Test join**

Instance 2: Click "Play Online", enter code → "Join"
Expected: Both instances advance to game scene; P1 gets slot 1, P2 gets slot 2

**Step 5: Test placement**

Both instances place pawns → confirm
Expected: Both game states start with both players' pawns

**Step 6: Test a full turn**

P1 plays a movement card → moves a pawn → clicks Done
Expected: P2's board updates to show P1's pawn in new position; turn flips

**Step 7: Test attack + defense**

P1 plays attack card → declares attack on P2 pawn
Expected: P2 sees defense panel; P2 can play/pass; result applies on both sides

**Step 8: Test disconnect**

Close Instance 2 mid-game
Expected: Instance 1 shows "Opponent disconnected" message

---

## Update docs/progress.md

At end of implementation, update `docs/progress.md`:
- Mark Task A (server) as complete
- Mark Task B (GDScript client) as complete (relay_client.gd replaces SpacetimeClient.gd)
- Mark Task C (NetworkManager) as complete
- Mark Task D (main.gd + hud.gd) as already done (no changes needed)
- Mark Task E (lobby) as complete
- Mark Task F (verification) as complete
- Add note: "SpacetimeDB replaced with Node.js relay. Server at server/relay/. URL in ProjectSettings: network/relay_url."
