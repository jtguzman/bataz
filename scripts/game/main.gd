# res://scripts/game/main.gd
extends Node2D

# Los controllers usan class_name y están disponibles globalmente
# (MusicController, PlacementController, MovementController, AttackController, DefenseController)

@onready var board: Node2D = $Board
@onready var hud = $HUD

var _is_transitioning: bool = false

# Tutorial
var _tutorial_overlay: CanvasLayer = null
var _tutorial_mode: bool = false
var _puzzle_manager: Node = null

# Stats tracking
var _match_start_time: float = 0.0

# ── Controllers ────────────────────────────────────────────────────────────

var _music_controller: MusicController
var _placement_controller: PlacementController
var _movement_controller: MovementController
var _attack_controller: AttackController
var _defense_controller: DefenseController

# ── Lifecycle ──────────────────────────────────────────────────────────────

func _ready() -> void:
	hud.card_played_by_ui.connect(_on_card_played_by_ui)
	hud.discard_pass_requested.connect(_on_discard_pass_requested)
	hud.movement_done_requested.connect(func(): _movement_controller.finish_movement())
	hud.defense_chosen.connect(func(played: bool, card_index: int): _defense_controller.handle_defense_choice(played, card_index))
	hud.placement_confirmed.connect(func(player: int): _placement_controller.confirm_placement(player))
	hud.attack_card_pending.connect(func(player: int, card_index: int): _attack_controller.on_attack_card_pending(player, card_index))
	hud.attack_card_cancelled.connect(func(): _attack_controller.on_attack_card_cancelled())
	board.board_cell_tapped.connect(_on_board_cell_tapped)
	TurnManager.phase_changed.connect(_on_phase_changed)
	TurnManager.attack_resolved.connect(_on_attack_resolved)
	GameManager.placement_started.connect(func(player: int): _placement_controller.start_placement(player))
	GameManager.game_over.connect(_on_game_over_music)
	GameManager.game_over.connect(_on_game_over_stats)
	GameManager.game_started.connect(_on_game_started_stats)
	GameManager.game_started.connect(_on_game_started_tutorial)
	CardSystem.card_played.connect(_on_card_played_stats)

	# Iniciar controllers
	_music_controller = MusicController.new()
	add_child(_music_controller)
	_music_controller.start_game_music()

	_placement_controller = PlacementController.new()
	_placement_controller.setup(board, hud)
	add_child(_placement_controller)

	# El overlay debe existir antes de los controllers: lo reciben por setup()
	# y lo guardan, así que crearlo después les dejaba la referencia en null
	var tutorial_script := load("res://scripts/tutorial/tutorial_overlay.gd")
	_tutorial_overlay = tutorial_script.new()
	add_child(_tutorial_overlay)

	_movement_controller = MovementController.new()
	_movement_controller.setup(board, _tutorial_overlay)
	add_child(_movement_controller)

	_attack_controller = AttackController.new()
	_attack_controller.setup(board, hud, _tutorial_overlay)
	add_child(_attack_controller)

	_defense_controller = DefenseController.new()
	_defense_controller.setup(board, hud, _tutorial_overlay)
	add_child(_defense_controller)

	if NetworkManager.is_online:
		NetworkManager.defense_response_received.connect(func(played: bool, card_index: int): _defense_controller.handle_defense_response_received(played, card_index))
		NetworkManager.attack_roll_received.connect(func(atk_roll: int, die_sides: int): _defense_controller.handle_attack_roll_received(atk_roll, die_sides))
		NetworkManager.defense_roll_received.connect(func(def_roll: int, def_die_sides: int): _defense_controller.handle_defense_roll_received(def_roll, def_die_sides))

	# Tutorial mode: load puzzle instead of normal game flow
	if GameConfig.game_mode == GameConfig.GameMode.TUTORIAL:
		_tutorial_mode = true
		var pm_script := load("res://scripts/tutorial/puzzle_manager.gd")
		_puzzle_manager = pm_script.new()
		add_child(_puzzle_manager)
		_puzzle_manager.puzzle_completed.connect(_on_puzzle_completed)
		_puzzle_manager.puzzle_failed.connect(_on_puzzle_failed)
		_puzzle_manager.hint_unlocked.connect(_on_hint_unlocked)
		_puzzle_manager.load_puzzle(GameConfig.current_puzzle_id)

		# Setup puzzle UI
		var puzzle_ui_script := load("res://scripts/tutorial/puzzle_ui.gd")
		var puzzle_ui: CanvasLayer = puzzle_ui_script.new()
		add_child(puzzle_ui)
		puzzle_ui.build_ui_fallback()  # Build UI programmatically
		puzzle_ui.set_puzzle(_puzzle_manager.current_puzzle)
		puzzle_ui.hint_requested.connect(_on_hint_requested)
		puzzle_ui.restart_requested.connect(_on_restart_requested)
		puzzle_ui.back_to_menu_requested.connect(_on_back_to_menu_requested)

		# Render the initial board state
		board.render_board(_puzzle_manager.current_puzzle.board_state)
		return  # Skip normal placement flow

	GameManager.start_placement()
	if NetworkManager.is_online and NetworkManager.my_player_slot == 2:
		GameManager.state = GameManager.State.PLACEMENT_P2
		GameManager.placement_started.emit(2)

func _exit_tree() -> void:
	pass  # Reserved for cleanup if needed

func _on_game_over_music(_winner: int) -> void:
	_music_controller.play_win_track()

func _on_game_started_stats() -> void:
	_match_start_time = Time.get_ticks_msec() / 1000.0

## El tutorial arranca recién acá, no en _ready(): sus pasos son jugar cartas,
## mover y atacar, ninguno posible durante la fase de placement.
func _on_game_started_tutorial() -> void:
	if GameConfig.game_mode != GameConfig.GameMode.HOT_SEAT:
		return
	if not TutorialManager.should_show_tutorial_on_start():
		return
	TutorialManager.start_tutorial()
	_tutorial_overlay.show_tutorial()

func _on_game_over_stats(winner: int) -> void:
	# Record match result
	var duration := (Time.get_ticks_msec() / 1000.0) - _match_start_time
	var i_won := false

	# Determine if human player won
	if GameConfig.game_mode == GameConfig.GameMode.HOT_SEAT:
		# In hot-seat, always count as "won" for whichever player won
		# (both players use same stats profile)
		i_won = true  # Count all completed matches as wins for stats
	# Online mode: track only if we're the winner
	elif GameConfig.game_mode == GameConfig.GameMode.ONLINE:
		i_won = (winner == NetworkManager.my_player_slot)

	PlayerStats.record_match(i_won, duration)

func _on_card_played_stats(player: int, card_type: CardType.Type) -> void:
	# Only track local player's cards (in online mode)
	if GameConfig.game_mode == GameConfig.GameMode.ONLINE and player != NetworkManager.my_player_slot:
		return

	PlayerStats.record_card_played(card_type)

# --- Placement phase ---
# (Delegado a PlacementController)

# --- Attack phase ---
# (Delegado a AttackController y DefenseController)

# --- Turn phase ---

func _on_phase_changed(phase: TurnManager.Phase) -> void:
	board.clear_highlights()
	_movement_controller.reset()
	_attack_controller.reset()

	# Tutorial mode: check victory after each phase
	if _tutorial_mode and _puzzle_manager != null:
		if _puzzle_manager.check_victory():
			var stars: int = _puzzle_manager.calculate_stars()
			_on_puzzle_completed(_puzzle_manager.current_puzzle.id, stars)
			return

	match phase:
		TurnManager.Phase.END:
			# Tutorial mode: increment turn counter
			if _tutorial_mode and _puzzle_manager != null:
				_puzzle_manager.on_turn_ended()
			if GameManager.state != GameManager.State.GAME_OVER:
				_do_flip_then_next_turn()
		TurnManager.Phase.RESOLVE_DEFENSE:
			var pending: Dictionary = TurnManager.pending_attack
			if not pending.is_empty():
				var ap: Vector2i = pending.get("attacker_pos", Vector2i(-1, -1))
				var dp: Vector2i = pending.get("defender_pos", Vector2i(-1, -1))
				_attack_controller.highlight_pending_attack(ap, dp)

func _wait_for_pawn_animations() -> void:
	# Poll until all live pawns and dying pawns finish animating (max ~1.5s safety cap)
	var safety := 90
	while safety > 0:
		var any_busy := false
		for pawn in board.pawn_nodes.values():
			if pawn.is_animating:
				any_busy = true
				break
		if not any_busy and board.dying_count == 0:
			break
		await get_tree().process_frame
		safety -= 1
	# One extra frame so all queue_free() calls from death anims are processed
	await get_tree().process_frame

func _flip_board() -> void:
	# Step 1: scale down
	var t1 := create_tween()
	t1.tween_property(self, "scale", Vector2(0.85, 0.85), 0.15)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await t1.finished
	await get_tree().create_timer(0.08).timeout

	# Step 2: rotate board + counter-rotate all pawns in parallel so they stay upright
	var target_rot := rotation_degrees + 180.0
	var t2 := create_tween().set_parallel(true)
	t2.tween_property(self, "rotation_degrees", target_rot, 0.4)
	for pawn in board.pawn_nodes.values():
		t2.tween_property(pawn, "rotation_degrees", pawn.rotation_degrees - 180.0, 0.4)
	await t2.finished

	# Step 3: scale back up
	var t3 := create_tween()
	t3.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t3.finished

func _do_flip_then_next_turn() -> void:
	if NetworkManager.is_online:
		if NetworkManager.my_player_slot == TurnManager.current_player:
			NetworkManager.end_turn()
		return
	await _wait_for_pawn_animations()
	# Hot-seat: announce the next player and flip the board 180° so each
	# player views the match from their side. HUD is a CanvasLayer and stays
	# upright; pawns counter-rotate inside _flip_board().
	var next_player := 3 - TurnManager.current_player
	hud.show_turn_overlay(next_player)
	await _flip_board()
	TurnManager.end_turn()

func _can_player_input(player: int) -> bool:
	# Check if human can give input for this player
	if GameConfig.is_ai(player):
		return false
	if NetworkManager.is_online and NetworkManager.my_player_slot != player:
		return false
	return true

func _on_card_played_by_ui(player: int, card_index: int) -> void:
	if TurnManager.phase != TurnManager.Phase.PLAY_CARD:
		return
	if not _can_player_input(player):
		return
	if player != TurnManager.current_player:
		return
	var hand := CardSystem.get_hand(player)
	if card_index >= hand.size():
		return
	var type: CardType.Type = hand[card_index]
	if NetworkManager.is_online:
		if type == CardType.Type.MOVEMENT:
			var roll: int = await hud.request_roll(4, true)
			if roll == -1:
				return
			CardSystem.play_card(player, card_index)
			NetworkManager.send_movement_with_roll(card_index, roll)
		else:
			NetworkManager.play_card(card_index)
		return
	# Local mode
	if type == CardType.Type.MOVEMENT:
		var roll: int = await hud.request_roll(4, true)
		if roll == -1:
			return
		CardSystem.play_card(player, card_index)
		TurnManager.begin_movement_with_roll(roll)
		if _tutorial_overlay:
			_tutorial_overlay.on_action_performed("played_movement_card")
	else:
		CardSystem.play_card(player, card_index)
		TurnManager.on_card_played(type)
		if type == CardType.Type.ATTACK and _tutorial_overlay:
			_tutorial_overlay.on_action_performed("played_attack_card")

func _on_discard_pass_requested(_player: int) -> void:
	if not _can_player_input(TurnManager.current_player):
		return
	if NetworkManager.is_online:
		NetworkManager.discard_and_pass()
		return
	TurnManager.on_discard_and_pass()


func _on_board_cell_tapped(cell: Vector2i) -> void:
	match GameManager.state:
		GameManager.State.PLACEMENT_P1:
			_placement_controller.handle_cell_tap(cell, 1)
		GameManager.State.PLACEMENT_P2:
			_placement_controller.handle_cell_tap(cell, 2)
		GameManager.State.PLAYING:
			match TurnManager.phase:
				TurnManager.Phase.PLAY_CARD:
					if _attack_controller.has_pending_attack_card():
						_attack_controller.handle_attack_card_tap(cell)
				TurnManager.Phase.RESOLVE_MOVEMENT:
					_movement_controller.handle_cell_tap(cell)
				TurnManager.Phase.RESOLVE_ATTACK:
					_attack_controller.handle_attack_tap(cell)
				TurnManager.Phase.RESOLVE_DEFENSE:
					pass



func _on_attack_resolved(defender_pos: Vector2i, pawn_survives: bool, atk_roll: int, def_roll: int, atk_die_sides: int, def_die_sides: int) -> void:
	_attack_controller.clear_active_attacker()

	# Track stats for human player
	var attacker_player := TurnManager.current_player
	var defender_player := 3 - attacker_player

	# Track attack
	if not GameConfig.is_ai(attacker_player):
		if GameConfig.game_mode != GameConfig.GameMode.ONLINE or attacker_player == NetworkManager.my_player_slot:
			PlayerStats.record_attack(not pawn_survives)
			PlayerStats.record_dice_roll(atk_die_sides, atk_roll)
			if not pawn_survives:
				PlayerStats.record_pawn_eliminated()

	# Track defense
	if def_die_sides > 0:  # Defense was played
		if not GameConfig.is_ai(defender_player):
			if GameConfig.game_mode != GameConfig.GameMode.ONLINE or defender_player == NetworkManager.my_player_slot:
				PlayerStats.record_defense(pawn_survives)
				PlayerStats.record_dice_roll(def_die_sides, def_roll)
				if not pawn_survives:
					PlayerStats.record_pawn_lost()
	else:
		# Defense not played, pawn lost
		if not GameConfig.is_ai(defender_player):
			if GameConfig.game_mode != GameConfig.GameMode.ONLINE or defender_player == NetworkManager.my_player_slot:
				PlayerStats.record_pawn_lost()

	if not pawn_survives:
		GameManager.remove_pawn_at(defender_pos)

# ── Tutorial Puzzle Callbacks ──────────────────────────────────────────────

func _on_puzzle_completed(puzzle_id: String, stars: int) -> void:
	print("[Main] Puzzle completed: %s (%d stars)" % [puzzle_id, stars])
	# Save progress
	if has_node("/root/PuzzleProgress"):
		get_node("/root/PuzzleProgress").mark_completed(puzzle_id, stars)
	# Show completion message (placeholder)
	var label := Label.new()
	label.text = "Puzzle Complete! %d ★" % stars
	label.position = Vector2(400, 300)
	label.add_theme_font_size_override("font_size", 48)
	add_child(label)
	await get_tree().create_timer(2.0).timeout
	# Return to lobby
	get_tree().change_scene_to_file("res://scenes/ui/lobby.tscn")

func _on_puzzle_failed() -> void:
	print("[Main] Puzzle failed - turn limit exceeded")
	# Puzzle UI will show failure message via puzzle manager signal

func _on_hint_requested() -> void:
	if _puzzle_manager == null:
		return
	var hint: String = _puzzle_manager.request_hint()
	print("[Main] Hint requested: %s" % hint)
	# Puzzle UI will show hint popup

func _on_hint_unlocked(hint_text: String) -> void:
	print("[Main] Hint auto-unlocked: %s" % hint_text)
	# Could show hint automatically after failure

func _on_restart_requested() -> void:
	if _puzzle_manager == null:
		return
	print("[Main] Restarting puzzle")
	_puzzle_manager.restart_puzzle()
	# Re-render board
	board.render_board(_puzzle_manager.current_puzzle.board_state)

func _on_back_to_menu_requested() -> void:
	print("[Main] Returning to menu")
	get_tree().change_scene_to_file("res://scenes/ui/lobby.tscn")




# ── Online test harness v2 (debug autorun, --online-test=CODE after --) ─────
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--online-test="):
			set_meta("online_test_room", a.get_slice("=", 1))
			call_deferred("_run_online_test")

func _olog(t: String) -> void:
	var path := "user://p2_client.log"
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null: return
	f.seek_end(); f.store_line("[%8.2f] %s" % [Time.get_ticks_msec() / 1000.0, t]); f.close()

func _shot_png(shot_name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img: img.save_png("res://.test_shots/" + shot_name)

func _run_online_test() -> void:
	var nm := get_node("/root/NetworkManager")
	var code := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--online-test="):
			code = a.get_slice("=", 1)
	_olog("boot room=%s" % code)
	nm.game_start.connect(func(slot: int) -> void:
		_olog("game_start slot=%d" % slot)
		await get_tree().create_timer(1.0).timeout
		for c in [Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(0,1), Vector2i(1,1), Vector2i(2,1)]:
			nm.place_pawn(c.x, c.y)
			await get_tree().create_timer(0.3).timeout
		nm.confirm_placement()
		_olog("p2 auto-placed"))
	nm.attack_roll_received.connect(func(r: int, s: int) -> void: _olog("recv atk_roll=%d sides=%d" % [r, s]))
	nm.defense_roll_received.connect(func(r: int, s: int) -> void: _olog("recv def_roll=%d sides=%d" % [r, s]))
	nm.defense_response_received.connect(func(p: bool, i: int) -> void: _olog("recv defense=%s idx=%d" % [p, i]))
	nm.event_logged.connect(func(t: String) -> void: _olog("evt: " + t))
	nm.opponent_disconnected.connect(func() -> void: _olog("opponent_disconnected"))
	var dc := get_node_or_null("/root/DefenseController")
	if dc and dc.has_signal("defense_prompted"):
		dc.defense_prompted.connect(func() -> void:
			await get_tree().create_timer(0.8).timeout
			dc.handle_defense_choice(true, 0)
			_shot_png("p2_defense_shot.png")
			_olog("auto-defended idx=0"))
	await get_tree().change_scene_to_file("res://scenes/ui/lobby.tscn")
	await get_tree().process_frame
	nm.connect_online()
	nm.join_room(code)
	await get_tree().create_timer(45.0).timeout
	var tm := get_node("/root/TurnManager")
	_olog("window_end player=%d phase=%s" % [tm.current_player, tm.Phase.keys()[tm.phase]])
	_shot_png("p2_sync_check.png")
	_olog("TEST_WINDOW_DONE")
