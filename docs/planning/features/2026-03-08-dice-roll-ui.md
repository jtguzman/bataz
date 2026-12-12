# Dice Roll UI Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Before every dice roll the active player sees a floating panel with the matching die shape, presses "¡Tirar!" to trigger a spin+bounce animation, and the result is revealed — replacing the current auto-roll behavior.

**Architecture:** A `DiceNode` Control class drawn with `_draw()` provides five die shapes (d4/d6/d8/d10/d20) with a Tween spin-and-reveal animation. `HUD.request_roll(die_sides)` is an async method that shows the panel, pre-computes the roll, awaits the button press + animation, then returns the result. All call sites in `main.gd` and `network_manager.gd` are refactored to `await hud.request_roll(sides)` before passing the value to TurnManager/NetworkManager.

**Tech Stack:** GDScript 4, Godot 4.6.1, Control._draw(), Tween, async/await coroutines.

---

### Task 1: DiceNode — drawn die polygon with animation

**Files:**
- Modify: `C:/Users/jtguz/OneDrive/Documentos/GODOT/bataz/scripts/ui/hud.gd` (add DiceNode class at top of file, before `extends CanvasLayer`)

**Context:**
`DiceNode` is a plain `Control` subclass defined inline inside `hud.gd`. It draws a colored polygon (shape depends on die sides) via `_draw()` and holds a child `Label` for the number. The spin animation rotates the node 360° with a bounce ease, then reveals the result with a scale pop.

**Step 1: Add DiceNode class at top of hud.gd**

Insert this block BEFORE the `extends CanvasLayer` line (GDScript inner classes must appear before the `extends` line OR as inner classes anywhere in the file — in GDScript 4 `class` keyword works anywhere in the file body). Place it immediately after `extends CanvasLayer` and before the signal declarations:

```gdscript
class DiceNode extends Control:
	var _sides: int = 6
	var _fill: Color = Color.WHITE
	var _number_label: Label

	func _init() -> void:
		custom_minimum_size = Vector2(80.0, 80.0)
		_number_label = Label.new()
		_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_number_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_number_label.add_theme_font_size_override("font_size", 28)
		_number_label.add_theme_color_override("font_color", Color.WHITE)
		_number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_number_label)

	func setup(sides: int) -> void:
		_sides = sides
		_fill = _color_for(sides)
		_number_label.text = "?"
		scale = Vector2.ONE
		rotation_degrees = 0.0
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := min(size.x, size.y) * 0.42
		var verts := _verts_for(c, r)
		if verts.size() < 3:
			return
		var colors := PackedColorArray()
		colors.resize(verts.size())
		colors.fill(_fill)
		draw_colored_polygon(verts, colors)
		for i in verts.size():
			draw_line(verts[i], verts[(i + 1) % verts.size()],
				Color(1.0, 1.0, 1.0, 0.6), 2.0)

	func _verts_for(center: Vector2, r: float) -> PackedVector2Array:
		var v := PackedVector2Array()
		match _sides:
			4:  # triangle point-up
				for i in 3:
					var a := deg_to_rad(-90.0 + i * 120.0)
					v.append(center + Vector2(cos(a), sin(a)) * r)
			6:  # square flat-top
				for i in 4:
					var a := deg_to_rad(-45.0 + i * 90.0)
					v.append(center + Vector2(cos(a), sin(a)) * r)
			8:  # diamond vertex-top
				for i in 4:
					var a := deg_to_rad(-90.0 + i * 90.0)
					v.append(center + Vector2(cos(a), sin(a)) * r)
			10: # pentagon
				for i in 5:
					var a := deg_to_rad(-90.0 + i * 72.0)
					v.append(center + Vector2(cos(a), sin(a)) * r)
			20: # hexagon (represents d20)
				for i in 6:
					var a := deg_to_rad(-90.0 + i * 60.0)
					v.append(center + Vector2(cos(a), sin(a)) * r)
		return v

	static func _color_for(sides: int) -> Color:
		match sides:
			4:  return Color(0.20, 0.80, 0.40, 0.90)
			6:  return Color(0.30, 0.60, 1.00, 0.90)
			8:  return Color(0.70, 0.30, 1.00, 0.90)
			10: return Color(1.00, 0.60, 0.20, 0.90)
			20: return Color(1.00, 0.85, 0.10, 0.90)
			_:  return Color(0.60, 0.60, 0.60, 0.90)

	func play_animation(result: int) -> void:
		_number_label.text = "?"
		scale = Vector2.ONE
		rotation_degrees = 0.0
		queue_redraw()
		# Spin 360° with back-ease bounce
		var t1 := create_tween()
		t1.tween_property(self, "rotation_degrees", 360.0, 0.55) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await t1.finished
		rotation_degrees = 0.0
		_number_label.text = str(result)
		queue_redraw()
		# Scale pop
		var t2 := create_tween()
		t2.tween_property(self, "scale", Vector2(1.30, 1.30), 0.12) \
			.set_ease(Tween.EASE_OUT)
		await t2.finished
		var t3 := create_tween()
		t3.tween_property(self, "scale", Vector2(1.00, 1.00), 0.20) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		await t3.finished
```

**Step 2: Verify visually by running game and checking hud.gd loads without errors**

Open Godot editor, check Output panel for parse errors. No test runner — just confirm no red errors.

---

### Task 2: DiceRollPanel + `request_roll()` in hud.gd

**Files:**
- Modify: `C:/Users/jtguz/OneDrive/Documentos/GODOT/bataz/scripts/ui/hud.gd`

**Context:**
A floating PanelContainer centered on screen (~486, 214, size 180×210) appears whenever a dice roll is needed. It holds a die-type label, the DiceNode, and a "¡Tirar!" button. `request_roll(die_sides)` is an async method: it pre-computes the roll, shows the panel, awaits the button press, plays the animation, and returns the result.

**Step 1: Add member variables**

In the member variable declarations section (around line 18–73), add:

```gdscript
# --- Dice Roll Panel (interactive, floats over board) ---
var _roll_panel: PanelContainer
var _roll_node: DiceNode
var _roll_btn: Button
var _roll_type_label: Label
var _roll_pending_value: int = -1
signal _roll_completed
```

**Step 2: Add `_create_dice_roll_panel()` method**

Add this method after `_create_waiting_overlay()`:

```gdscript
func _create_dice_roll_panel() -> void:
	_roll_panel = PanelContainer.new()
	_roll_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_roll_panel.position = Vector2(486.0, 200.0)
	_roll_panel.size = Vector2(180.0, 210.0)
	_roll_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.14, 0.97)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.55, 0.55, 0.85, 1.0)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	_roll_panel.add_theme_stylebox_override("panel", style)
	add_child(_roll_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	_roll_panel.add_child(vbox)

	_roll_type_label = Label.new()
	_roll_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roll_type_label.add_theme_font_size_override("font_size", 16)
	_roll_type_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 1.0))
	vbox.add_child(_roll_type_label)

	_roll_node = DiceNode.new()
	_roll_node.custom_minimum_size = Vector2(80.0, 80.0)
	_roll_node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_roll_node.pivot_offset = Vector2(40.0, 40.0)
	vbox.add_child(_roll_node)

	_roll_btn = Button.new()
	_roll_btn.text = "¡Tirar!"
	_roll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll_btn.pressed.connect(_on_roll_btn_pressed)
	vbox.add_child(_roll_btn)
```

**Step 3: Add `request_roll()` and button handler**

```gdscript
func request_roll(die_sides: int) -> int:
	_roll_pending_value = DiceRoller.roll(die_sides)
	_roll_type_label.text = "Tirar 1d%d" % die_sides
	_roll_node.setup(die_sides)
	_roll_btn.disabled = false
	_roll_panel.visible = true
	_roll_panel.pivot_offset = _roll_panel.size / 2.0
	move_child(_roll_panel, get_child_count() - 1)
	await _roll_completed
	_roll_panel.visible = false
	return _roll_pending_value

func _on_roll_btn_pressed() -> void:
	_roll_btn.disabled = true
	await _roll_node.play_animation(_roll_pending_value)
	_roll_completed.emit()
```

**Step 4: Call `_create_dice_roll_panel()` from `_ready()`**

In `_ready()`, add the call after `_create_waiting_overlay()`:

```gdscript
func _ready() -> void:
	_card_scene = load("res://scenes/cards/card.tscn")
	_load_card_textures()
	_create_placement_label()
	_create_left_hand_panel()
	_create_cards_zone()
	_create_info_panel()
	_create_history_panel()
	_create_waiting_overlay()
	_create_dice_roll_panel()   # <-- add this line
	($TopBar as Control).visible = false
	...
```

**Step 5: Make movement card single-tap (no double-tap required)**

In `_on_left_card_pressed`, BEFORE the double-tap logic block, add an early return for MOVEMENT:

Find this block (around line 361–382):
```gdscript
if card_type == CardType.Type.ATTACK:
    _pending_card_index = hand_idx
    _last_tapped_hand_idx = -1
    _update_left_hand_selection()
    _cancel_attack_btn.visible = true
    attack_card_pending.emit(TurnManager.current_player, hand_idx)
    return
var now := Time.get_ticks_msec() / 1000.0
```

Insert immediately after the ATTACK block and before the `var now` line:

```gdscript
if card_type == CardType.Type.MOVEMENT:
    card_played_by_ui.emit(TurnManager.current_player, hand_idx)
    return
```

**Step 6: Verify panel appears**

Open Godot, run game, play a movement card. The panel should appear (even if not functional yet — TurnManager changes in Task 3).

---

### Task 3: TurnManager — extract dice rolls

**Files:**
- Modify: `C:/Users/jtguz/OneDrive/Documentos/GODOT/bataz/scripts/game/turn_manager.gd`

**Context:**
Currently `on_card_played(MOVEMENT)` rolls 1d4 internally, and `on_defense_resolved()` rolls both attack and defense dice. We extract these rolls so callers provide pre-rolled values. We add `begin_movement_with_roll(roll)` and keep `on_defense_resolved_with_rolls()` as the single path for defense resolution.

**Step 1: Add `begin_movement_with_roll()` and strip roll from `on_card_played`**

Current `on_card_played` MOVEMENT branch:
```gdscript
CardType.Type.MOVEMENT:
    var roll := DiceRoller.roll(4)
    movement_points = roll
    movement_rolled.emit(roll)
    phase = Phase.RESOLVE_MOVEMENT
    phase_changed.emit(phase)
```

Replace the entire `on_card_played` function with:

```gdscript
func on_card_played(type: CardType.Type) -> void:
	match type:
		CardType.Type.ATTACK:
			phase = Phase.RESOLVE_ATTACK
			phase_changed.emit(phase)
		CardType.Type.DEFENSE:
			push_warning("[TurnManager] Defense card cannot be played proactively")

func begin_movement_with_roll(roll: int) -> void:
	movement_points = roll
	movement_rolled.emit(roll)
	phase = Phase.RESOLVE_MOVEMENT
	phase_changed.emit(phase)
```

**Step 2: Keep `on_defense_resolved_with_rolls` as-is (already exists)**

The existing `on_defense_resolved_with_rolls(defender_played_card, atk_roll, def_roll, def_die_sides)` is already correct. `on_defense_resolved()` (local-mode only) will no longer be called — leave it in place for safety but it becomes dead code.

**Step 3: Verify no parse errors in Godot**

Check Output panel for errors. `begin_movement_with_roll` will cause errors in `main.gd` until Task 4 is done — that's expected.

---

### Task 4: main.gd — local mode async roll integration

**Files:**
- Modify: `C:/Users/jtguz/OneDrive/Documentos/GODOT/bataz/scripts/game/main.gd`

**Context:**
Three points need `await hud.request_roll(sides)`:
1. Movement card played → await 1d4 roll → `TurnManager.begin_movement_with_roll(roll)`
2. Defense chosen (local) → await attack roll → optionally await defense roll → `on_defense_resolved_with_rolls`
3. Attack declaration happens in `_on_defense_chosen` for local mode — attack roll is awaited before resolution.

**Step 1: Refactor `_on_card_played_by_ui` to be async and await roll for MOVEMENT**

Replace the entire function:

```gdscript
func _on_card_played_by_ui(player: int, card_index: int) -> void:
	if TurnManager.phase != TurnManager.Phase.PLAY_CARD:
		return
	if NetworkManager.is_online and NetworkManager.my_player_slot != TurnManager.current_player:
		return
	if player != TurnManager.current_player:
		return
	var hand := CardSystem.get_hand(player)
	if card_index >= hand.size():
		return
	var type: CardType.Type = hand[card_index]
	if NetworkManager.is_online:
		if type == CardType.Type.MOVEMENT:
			CardSystem.play_card(player, card_index)
			var roll := await hud.request_roll(4)
			NetworkManager.send_movement_with_roll(card_index, roll)
		else:
			NetworkManager.play_card(card_index)
		return
	# Local mode
	CardSystem.play_card(player, card_index)
	if type == CardType.Type.MOVEMENT:
		var roll := await hud.request_roll(4)
		TurnManager.begin_movement_with_roll(roll)
	else:
		TurnManager.on_card_played(type)
```

**Step 2: Refactor `_on_defense_chosen` to be async**

Replace the entire function:

```gdscript
func _on_defense_chosen(played_defense: bool, card_index: int) -> void:
	if NetworkManager.is_online:
		if played_defense and card_index >= 0:
			var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
			var adjacent := GameManager.get_adjacent_allies(defender_pos, NetworkManager.my_player_slot)
			var die_sides := DiceRoller.get_die_sides(adjacent)
			var def_roll := await hud.request_roll(die_sides)
			NetworkManager.play_defense(card_index, def_roll, die_sides)
		else:
			NetworkManager.pass_defense()
		return
	# Local mode — attacker rolls first, then defender (if played)
	var defender := 2 if TurnManager.current_player == 1 else 1
	var atk_die_sides: int = TurnManager.pending_attack["die_sides"]
	var atk_roll := await hud.request_roll(atk_die_sides)
	var def_roll := 0
	var def_die_sides := 0
	if played_defense and card_index >= 0:
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		var hand := CardSystem.get_hand(defender)
		assert(card_index < hand.size() and hand[card_index] == CardType.Type.DEFENSE,
			"Defense card index %d is stale or invalid" % card_index)
		CardSystem.play_card(defender, card_index)
		if board.pawn_nodes.has(defender_pos):
			board.pawn_nodes[defender_pos].play_defense_anim()
		def_die_sides = DiceRoller.get_die_sides(
			GameManager.get_adjacent_allies(defender_pos, defender))
		def_roll = await hud.request_roll(def_die_sides)
	TurnManager.on_defense_resolved_with_rolls(played_defense, atk_roll, def_roll, def_die_sides)
```

**Step 3: Verify local mode works end-to-end**

Run the game in Godot (Play Scene). Test:
- Play a movement card → dice panel appears → press ¡Tirar! → animation → movement phase starts
- Play attack card + select target + select enemy → defense panel appears → choose Pass → dice panel for attacker appears → resolves
- Play attack card + select target → choose Play Defense → attacker dice panel → defender dice panel → resolves

---

### Task 5: NetworkManager.gd — online roll integration

**Files:**
- Modify: `C:/Users/jtguz/OneDrive/Documentos/GODOT/bataz/scripts/network/network_manager.gd`

**Context:**
`declare_attack()` currently computes the roll internally — it needs to receive it from main.gd (which awaits the UI roll). Similarly `play_defense()` receives pre-rolled values from main.gd. We also add `send_movement_with_roll()` for the movement card path.

**Step 1: Add `send_movement_with_roll()` function**

After the existing `play_card()` function, add:

```gdscript
func send_movement_with_roll(card_index: int, roll: int) -> void:
	TurnManager.begin_movement_with_roll(roll)
	_client.send_game_action({
		"action": "PLAY_CARD",
		"card_index": card_index,
		"card_type": "MOVEMENT",
		"die_result": roll
	})
```

**Step 2: Refactor `declare_attack()` to accept pre-rolled values**

Replace:

```gdscript
func declare_attack(attacker: Vector2i, defender: Vector2i) -> void:
	var adjacent: int = GameManager.get_adjacent_allies(attacker, my_player_slot)
	var die_sides: int = DiceRoller.get_die_sides(adjacent)
	var atk_roll: int = DiceRoller.roll(die_sides)
	TurnManager.on_attack_declared_with_roll(attacker, defender, atk_roll, die_sides)
	_client.send_game_action({
		"action": "DECLARE_ATTACK",
		"attacker": [attacker.x, attacker.y],
		"defender": [defender.x, defender.y],
		"atk_roll": atk_roll,
		"die_sides": die_sides
	})
```

With:

```gdscript
func declare_attack(attacker: Vector2i, defender: Vector2i, atk_roll: int, die_sides: int) -> void:
	_client.send_game_action({
		"action": "DECLARE_ATTACK",
		"attacker": [attacker.x, attacker.y],
		"defender": [defender.x, defender.y],
		"atk_roll": atk_roll,
		"die_sides": die_sides
	})
	TurnManager.on_attack_declared_with_roll(attacker, defender, atk_roll, die_sides)
```

**Step 3: Refactor `play_defense()` to accept pre-rolled values**

Replace:

```gdscript
func play_defense(card_index: int) -> void:
	var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
	var adjacent: int = GameManager.get_adjacent_allies(defender_pos, my_player_slot)
	var die_sides: int = DiceRoller.get_die_sides(adjacent)
	var def_roll: int = DiceRoller.roll(die_sides)
	CardSystem.play_card(my_player_slot, card_index)
	_client.send_game_action({
		"action": "DEFENSE_RESPONSE",
		"played": true,
		"def_roll": def_roll,
		"def_die_sides": die_sides
	})
```

With:

```gdscript
func play_defense(card_index: int, def_roll: int, die_sides: int) -> void:
	CardSystem.play_card(my_player_slot, card_index)
	_client.send_game_action({
		"action": "DEFENSE_RESPONSE",
		"played": true,
		"def_roll": def_roll,
		"def_die_sides": die_sides
	})
```

**Step 4: Update `_execute_pending_attack` in main.gd for online mode**

In `main.gd`, replace the online branch of `_execute_pending_attack`:

```gdscript
func _execute_pending_attack(enemy_cell: Vector2i) -> void:
	var player := TurnManager.current_player
	var attacker := _pending_attacker_pos
	var card_index := _pending_attack_card_index
	_pending_attack_card_index = -1
	_pending_attacker_pos = Vector2i(-1, -1)

	if NetworkManager.is_online:
		var adjacent := GameManager.get_adjacent_allies(attacker, NetworkManager.my_player_slot)
		var die_sides := DiceRoller.get_die_sides(adjacent)
		var atk_roll := await hud.request_roll(die_sides)
		if board.pawn_nodes.has(attacker):
			board.pawn_nodes[attacker].play_attack_anim(board.get_cell_center(enemy_cell))
		_active_attacker_pos = attacker
		NetworkManager.play_card(card_index)
		NetworkManager.declare_attack(attacker, enemy_cell, atk_roll, die_sides)
		return

	CardSystem.play_card(player, card_index)
	TurnManager.on_card_played(CardType.Type.ATTACK)
	var adjacent := GameManager.get_adjacent_allies(attacker, player)
	if board.pawn_nodes.has(attacker):
		board.pawn_nodes[attacker].play_attack_anim(board.get_cell_center(enemy_cell))
	_active_attacker_pos = attacker
	TurnManager.on_attack_declared(attacker, enemy_cell, adjacent)
```

**Step 5: Re-export web build and copy to WSL**

Run in terminal:
```bash
"/mnt/c/Program Files/Godot/Godot_v4.6.1-stable_win64.exe" --headless \
  --path "C:/Users/jtguz/OneDrive/Documentos/GODOT/bataz/" \
  --export-release "Bataz Web" 2>&1

cp -r "/mnt/c/Users/jtguz/OneDrive/Documentos/GODOT/bataz/exports/web/." \
  "/home/jtguzman/workspace/godot/bataz/exports/web/"
```

The web server at port 5050 should already be running.

**Step 6: Test online mode end-to-end**

Open two browser tabs at http://localhost:5050. Create and join a room. Test:
- Movement card: dice panel appears on active player's tab
- Attack declaration: dice panel appears on attacker's tab
- Defense choice: dice panel appears on defender's tab
