# Online Attack/Defense Flow Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Make the online attack/defense dice sequence match hot-seat: both players always see both rolls in order — attacker rolls first, then defender rolls.

**Architecture:** Replace the 3-message protocol (DECLARE_ATTACK with roll, DEFENSE_RESPONSE with roll, ATTACK_RESOLVED) with a 5-message protocol where rolls happen after each player's choice. NetworkManager emits signals for steps that need HUD interaction; main.gd owns the async dice logic.

**Tech Stack:** Godot 4.6.1 GDScript, WebSocket relay (stateless forwarder, zero changes needed)

---

## Message Protocol Change

| Old | New |
|-----|-----|
| `DECLARE_ATTACK { attacker, defender, atk_roll, die_sides }` | `DECLARE_ATTACK { attacker, defender, die_sides }` — **no roll** |
| `DEFENSE_RESPONSE { played, def_roll, def_die_sides }` | `DEFENSE_RESPONSE { played, card_index }` — **no roll** |
| *(nothing)* | `ATTACK_ROLL { atk_roll, die_sides }` — new |
| *(nothing)* | `DEFENSE_ROLL { def_roll, def_die_sides }` — new |
| `ATTACK_RESOLVED { ... }` | unchanged |

## Sequence (both players see both rolls)

```
ATTACKER                            DEFENDER
  │                                    │
  │──DECLARE_ATTACK──────────────────► │ (highlights attacker + defender)
  │  waiting overlay                   │ shows defense choice UI
  │                                    │
  │◄─────────────────DEFENSE_RESPONSE──│
  │                                    │
  │ [dice modal: ¡Tirar!]              │ waiting overlay
  │──ATTACK_ROLL──────────────────────►│
  │                                    │ [passive dice anim: opponent rolled N]
  │                                    │ (if defending) [dice modal: ¡Tirar!]
  │◄─────────────────────DEFENSE_ROLL──│
  │ [passive dice anim: opponent       │
  │  rolled M]                         │
  │  computes result                   │
  │──ATTACK_RESOLVED──────────────────►│
```

---

### Task 1: Add `show_opponent_roll()` to hud.gd

**Files:**
- Modify: `res://scripts/ui/hud.gd` (after `hide_discard_confirm()` ~line 731)

**Step 1: Add the function**

Add after `hide_discard_confirm()`:

```gdscript
func show_opponent_roll(title: String, die_sides: int, value: int) -> void:
	_roll_type_label.text = title
	_roll_node.setup(die_sides)
	_roll_node.visible = true
	_roll_btn.visible = false
	_roll_confirm_btn.visible = false
	_roll_cancel_btn.visible = false
	_roll_panel.visible = true
	move_child(_roll_panel, get_child_count() - 1)
	await _roll_node.play_animation(value)
	_roll_panel.visible = false
```

Note: this function does NOT set `_roll_in_progress = true` — it's purely visual and doesn't block `request_roll`.

**Step 2: Validate**

Open Godot editor, run:
```
MCP: validate_script("res://scripts/ui/hud.gd")
```
Expected: `"valid": true`

---

### Task 2: Update NetworkManager — new signals and send functions

**Files:**
- Modify: `res://scripts/network/network_manager.gd`

**Step 1: Add 3 new signals** (after line 12 `signal event_logged`)

```gdscript
signal defense_response_received(played: bool, card_index: int)
signal attack_roll_received(atk_roll: int, die_sides: int)
signal defense_roll_received(def_roll: int, def_die_sides: int)
```

**Step 2: Replace `declare_attack()` (line 116)**

Old signature: `declare_attack(attacker, defender, atk_roll, die_sides)`
New:

```gdscript
func declare_attack(attacker: Vector2i, defender: Vector2i, die_sides: int) -> void:
	_client.send_game_action({
		"action": "DECLARE_ATTACK",
		"attacker": [attacker.x, attacker.y],
		"defender": [defender.x, defender.y],
		"die_sides": die_sides
	})
	TurnManager.on_attack_declared_with_roll(attacker, defender, 0, die_sides)
```

Note: passing `0` for `atk_roll` — it will be updated in `pending_attack` when the attacker actually rolls.

**Step 3: Replace `play_defense()` (line 126)**

Old signature: `play_defense(card_index, def_roll, die_sizes)`
New:

```gdscript
func play_defense(card_index: int) -> void:
	CardSystem.play_card(my_player_slot, card_index)
	_client.send_game_action({
		"action": "DEFENSE_RESPONSE",
		"played": true,
		"card_index": card_index
	})
```

**Step 4: Replace `pass_defense()` (line 136)**

```gdscript
func pass_defense() -> void:
	_client.send_game_action({
		"action": "DEFENSE_RESPONSE",
		"played": false,
		"card_index": -1
	})
```

**Step 5: Add `send_attack_roll()` (after `pass_defense`)**

```gdscript
func send_attack_roll(atk_roll: int, die_sides: int) -> void:
	TurnManager.pending_attack["atk_roll"] = atk_roll
	_client.send_game_action({
		"action": "ATTACK_ROLL",
		"atk_roll": atk_roll,
		"die_sides": die_sides
	})
```

**Step 6: Add `send_defense_roll()` (after `send_attack_roll`)**

```gdscript
func send_defense_roll(def_roll: int, def_die_sides: int) -> void:
	_client.send_game_action({
		"action": "DEFENSE_ROLL",
		"def_roll": def_roll,
		"def_die_sides": def_die_sides
	})
```

**Step 7: Add `send_attack_resolved()` (after `send_defense_roll`)**

```gdscript
func send_attack_resolved(defender_pos: Vector2i, survives: bool, atk_roll: int, def_roll: int, def_die_sides: int, played: bool) -> void:
	_client.send_game_action({
		"action": "ATTACK_RESOLVED",
		"defender_pos": [defender_pos.x, defender_pos.y],
		"survives": survives,
		"atk_roll": atk_roll,
		"def_roll": def_roll,
		"def_die_sides": def_die_sides,
		"played": played
	})
```

**Step 8: Validate**

```
MCP: validate_script("res://scripts/network/network_manager.gd")
```
Expected: `"valid": true`

---

### Task 3: Update NetworkManager `_on_game_action_received`

**Files:**
- Modify: `res://scripts/network/network_manager.gd` — `_on_game_action_received()` (~line 176)

**Step 1: Update `DECLARE_ATTACK` case (line 211)**

Replace:
```gdscript
"DECLARE_ATTACK":
	var attacker := Vector2i(payload["attacker"][0], payload["attacker"][1])
	var defender := Vector2i(payload["defender"][0], payload["defender"][1])
	TurnManager.on_attack_declared_with_roll(
		attacker, defender, payload["atk_roll"], payload["die_sides"])
```

With:
```gdscript
"DECLARE_ATTACK":
	var attacker := Vector2i(payload["attacker"][0], payload["attacker"][1])
	var defender := Vector2i(payload["defender"][0], payload["defender"][1])
	var die_sides: int = payload.get("die_sides", 4)
	TurnManager.on_attack_declared_with_roll(attacker, defender, 0, die_sides)
```

**Step 2: Replace `DEFENSE_RESPONSE` case (line 218)**

Replace the entire DEFENSE_RESPONSE block:
```gdscript
"DEFENSE_RESPONSE":
	# I am the attacker — compute outcome and send ATTACK_RESOLVED
	var played: bool = payload.get("played", false)
	var def_roll: int = payload.get("def_roll", 0)
	var def_die_sides: int = payload.get("def_die_sides", 0)
	var atk_roll: int = TurnManager.pending_attack.get("atk_roll", 0)
	var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
	var survives: bool = played and def_roll >= atk_roll
	_client.send_game_action({ ... })
	TurnManager.on_defense_resolved_with_rolls(...)
```

With:
```gdscript
"DEFENSE_RESPONSE":
	# I am the attacker — need to roll my die (delegated to main.gd via signal)
	var played: bool = payload.get("played", false)
	var card_index: int = payload.get("card_index", -1)
	defense_response_received.emit(played, card_index)
```

**Step 3: Add `ATTACK_ROLL` case (after `DEFENSE_RESPONSE`)**

```gdscript
"ATTACK_ROLL":
	# I am the defender — show attacker's roll, then roll my own if defending
	var atk_roll: int = payload.get("atk_roll", 0)
	var die_sides: int = payload.get("die_sides", 4)
	attack_roll_received.emit(atk_roll, die_sides)
```

**Step 4: Add `DEFENSE_ROLL` case (after `ATTACK_ROLL`)**

```gdscript
"DEFENSE_ROLL":
	# I am the attacker — show defender's roll, then resolve
	var def_roll: int = payload.get("def_roll", 0)
	var def_die_sides: int = payload.get("def_die_sides", 0)
	defense_roll_received.emit(def_roll, def_die_sides)
```

**Step 5: Fix typo in `ATTACK_RESOLVED` case (line 234)**

Current (buggy): `payload.get("def_die_sizes", 0)` and `def_die_sizes` variable
Fix both to `def_die_sides`:
```gdscript
"ATTACK_RESOLVED":
	var atk_roll: int = payload.get("atk_roll", 0)
	var def_roll: int = payload.get("def_roll", 0)
	var def_die_sides: int = payload.get("def_die_sides", 0)
	var survives: bool = payload.get("survives", false)
	var played: bool = payload.get("played", false)
	var defender_pos := Vector2i(
		payload["defender_pos"][0], payload["defender_pos"][1])
	TurnManager.on_defense_resolved_with_rolls(played, atk_roll, def_roll, def_die_sides)
	if not survives:
		GameManager.remove_pawn_at(defender_pos)
```

**Step 6: Validate**

```
MCP: validate_script("res://scripts/network/network_manager.gd")
```
Expected: `"valid": true`

---

### Task 4: Update main.gd — state vars, signal connections, attack flow

**Files:**
- Modify: `res://scripts/game/main.gd`

**Step 1: Add state vars** (after `_active_attacker_pos` declaration ~line 12)

```gdscript
var _online_defense_was_played: bool = false
var _online_def_die_sides: int = 0
```

**Step 2: Connect new NetworkManager signals in `_ready()` (after line 62)**

```gdscript
if NetworkManager.is_online:
	NetworkManager.defense_response_received.connect(_on_defense_response_received)
	NetworkManager.attack_roll_received.connect(_on_attack_roll_received)
	NetworkManager.defense_roll_received.connect(_on_defense_roll_received)
```

**Step 3: Update `_execute_pending_attack()` online branch (~line 296)**

Remove the `request_roll` and cancel-check. Change:
```gdscript
if NetworkManager.is_online:
	var adjacent := GameManager.get_adjacent_allies(attacker, NetworkManager.my_player_slot)
	var die_sides := DiceRoller.get_die_sides(adjacent)
	var atk_roll: int = await hud.request_roll(die_sides, true)
	if atk_roll == -1:
		board.clear_highlights()
		return
	if board.pawn_nodes.has(attacker):
		board.pawn_nodes[attacker].play_attack_anim(board.get_cell_center(enemy_cell))
	_active_attacker_pos = attacker
	NetworkManager.play_card(card_index)
	NetworkManager.declare_attack(attacker, enemy_cell, atk_roll, die_sides)
	return
```

To:
```gdscript
if NetworkManager.is_online:
	var adjacent := GameManager.get_adjacent_allies(attacker, NetworkManager.my_player_slot)
	var die_sides := DiceRoller.get_die_sides(adjacent)
	if board.pawn_nodes.has(attacker):
		board.pawn_nodes[attacker].play_attack_anim(board.get_cell_center(enemy_cell))
	_active_attacker_pos = attacker
	NetworkManager.play_card(card_index)
	NetworkManager.declare_attack(attacker, enemy_cell, die_sides)
	return
```

**Step 4: Update `_handle_attack_tap()` online branch (~line 364)**

Remove `request_roll`, add cancel check on atk_roll removal. Change:
```gdscript
if NetworkManager.is_online:
	var adjacent := GameManager.get_adjacent_allies(_attack_selected, NetworkManager.my_player_slot)
	var die_sides := DiceRoller.get_die_sides(adjacent)
	var atk_roll: int = await hud.request_roll(die_sides, true)
	if atk_roll == -1:
		_attack_selected = Vector2i(-1, -1)
		board.clear_highlights()
		return
	if board.pawn_nodes.has(_attack_selected):
		board.pawn_nodes[_attack_selected].play_attack_anim(board.get_cell_center(cell))
	_active_attacker_pos = _attack_selected
	NetworkManager.declare_attack(_attack_selected, cell, atk_roll, die_sides)
```

To:
```gdscript
if NetworkManager.is_online:
	var adjacent := GameManager.get_adjacent_allies(_attack_selected, NetworkManager.my_player_slot)
	var die_sides := DiceRoller.get_die_sides(adjacent)
	if board.pawn_nodes.has(_attack_selected):
		board.pawn_nodes[_attack_selected].play_attack_anim(board.get_cell_center(cell))
	_active_attacker_pos = _attack_selected
	NetworkManager.declare_attack(_attack_selected, cell, die_sides)
```

**Step 5: Update `_on_defense_chosen()` online branch (~line 383)**

The online branch currently rolls before sending. Replace:
```gdscript
if NetworkManager.is_online:
	if played_defense and card_index >= 0:
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		var adjacent := GameManager.get_adjacent_allies(defender_pos, NetworkManager.my_player_slot)
		var die_sides := DiceRoller.get_die_sides(adjacent)
		var def_roll: int = await hud.request_roll(die_sides)
		NetworkManager.play_defense(card_index, def_roll, die_sides)
	else:
		NetworkManager.pass_defense()
	return
```

With:
```gdscript
if NetworkManager.is_online:
	if played_defense and card_index >= 0:
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		var adjacent := GameManager.get_adjacent_allies(defender_pos, NetworkManager.my_player_slot)
		_online_defense_was_played = true
		_online_def_die_sides = DiceRoller.get_die_sides(adjacent)
		NetworkManager.play_defense(card_index)
	else:
		_online_defense_was_played = false
		_online_def_die_sides = 0
		NetworkManager.pass_defense()
	return
```

**Step 6: Add `_on_defense_response_received()` — attacker rolls after seeing defender's choice**

Add after `_on_defense_chosen`:

```gdscript
func _on_defense_response_received(played: bool, _card_index: int) -> void:
	# I am the attacker. Defender has chosen. Now I roll.
	var die_sides: int = TurnManager.pending_attack.get("die_sides", 4)
	var atk_roll: int = await hud.request_roll(die_sides)
	NetworkManager.send_attack_roll(atk_roll, die_sides)
	if not played:
		# Defender passed — resolve immediately
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		NetworkManager.send_attack_resolved(defender_pos, false, atk_roll, 0, 0, false)
		TurnManager.on_defense_resolved_with_rolls(false, atk_roll, 0, 0)
```

**Step 7: Add `_on_attack_roll_received()` — defender sees attacker roll, then rolls own die**

Add after `_on_defense_response_received`:

```gdscript
func _on_attack_roll_received(atk_roll: int, die_sides: int) -> void:
	# I am the defender. Show the attacker's roll, then roll my own if defending.
	var remote_slot: int = 3 - NetworkManager.my_player_slot
	await hud.show_opponent_roll("P%d ataca: 1d%d" % [remote_slot, die_sides], die_sides, atk_roll)
	if _online_defense_was_played:
		var def_roll: int = await hud.request_roll(_online_def_die_sides)
		NetworkManager.send_defense_roll(def_roll, _online_def_die_sides)
```

**Step 8: Add `_on_defense_roll_received()` — attacker sees defender roll, computes result**

Add after `_on_attack_roll_received`:

```gdscript
func _on_defense_roll_received(def_roll: int, def_die_sides: int) -> void:
	# I am the attacker. Show the defender's roll, then resolve.
	var remote_slot: int = 3 - NetworkManager.my_player_slot
	await hud.show_opponent_roll("P%d defiende: 1d%d" % [remote_slot, def_die_sides], def_die_sides, def_roll)
	var atk_roll: int = TurnManager.pending_attack.get("atk_roll", 0)
	var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
	var survives: bool = def_roll >= atk_roll
	NetworkManager.send_attack_resolved(defender_pos, survives, atk_roll, def_roll, def_die_sides, true)
	TurnManager.on_defense_resolved_with_rolls(true, atk_roll, def_roll, def_die_sides)
```

**Step 9: Restore highlights during RESOLVE_DEFENSE phase in `_on_phase_changed()` (~line 119)**

Add a case for RESOLVE_DEFENSE in the match block:

```gdscript
TurnManager.Phase.RESOLVE_DEFENSE:
	var pending: Dictionary = TurnManager.pending_attack
	if not pending.is_empty():
		var ap: Vector2i = pending.get("attacker_pos", Vector2i(-1, -1))
		var dp: Vector2i = pending.get("defender_pos", Vector2i(-1, -1))
		if ap != Vector2i(-1, -1):
			board.set_selected(ap)
		if dp != Vector2i(-1, -1):
			board.highlight_attack_targets([dp])
```

**Step 10: Validate**

```
MCP: validate_script("res://scripts/game/main.gd")
```
Expected: `"valid": true`

---

### Task 5: Final validation and manual test

**Step 1: Validate all three scripts**

```
MCP: validate_script("res://scripts/ui/hud.gd")
MCP: validate_script("res://scripts/network/network_manager.gd")
MCP: validate_script("res://scripts/game/main.gd")
```
All three: `"valid": true`

**Step 2: Manual test checklist**

Local mode (hot-seat) — verify nothing broke:
1. Play a movement card → dice modal appears with "¡Tirar!" and "Cancelar"
2. Play an attack card → select attacker → tap enemy → defense choice shown → choose defend/pass → attacker dice → (if defended) defender dice → result

Online mode — verify new flow:
1. Player 1 plays attack card, selects attacker, taps target
2. **Both** clients: board shows attacker (yellow outline) and target (red outline)
3. Player 2 (defender): sees "Defend?" choice
4. Player 1 (attacker): sees waiting overlay
5. Player 2 chooses → Player 1's dice modal appears ("¡Tirar!")
6. Player 1 rolls → Player 2 sees passive dice animation (attacker's roll)
7. If Player 2 chose to defend: Player 2's dice modal appears ("¡Tirar!")
8. Player 2 rolls → Player 1 sees passive dice animation (defender's roll)
9. Result applied on both clients

**Step 3: Commit**

```bash
cd /home/jtguzman/workspace/godot/bataz
git add scripts/ui/hud.gd scripts/network/network_manager.gd scripts/game/main.gd
git commit -m "feat: online attack flow now matches hot-seat — both players see all dice rolls in order"
```
