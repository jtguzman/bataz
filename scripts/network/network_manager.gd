# res://scripts/network/network_manager.gd
extends Node

# ---------------------------------------------------------------------------
# Signals (consumed by lobby.gd and other UI)
# ---------------------------------------------------------------------------
signal connected
signal room_created(code: String)
signal game_start(slot: int)
signal join_failed(reason: String)
signal opponent_disconnected
signal event_logged(text: String)
signal defense_response_received(played: bool, card_index: int)
signal attack_roll_received(atk_roll: int, die_sides: int)
signal defense_roll_received(def_roll: int, def_die_sides: int)

# ---------------------------------------------------------------------------
# Public state
# ---------------------------------------------------------------------------
var is_online: bool = false
var my_player_slot: int = 1  # 1 or 2, assigned by relay
var last_room_code: String = ""  # set by _on_room_created; lobby.gd lo lee al cargar

# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------
var _client: Node = null       # relay_client.gd instance
var _own_placement_sent: bool = false
var _opponent_placement: Array = []  # Array of [x, y] pairs received from opponent

# ── Online test harness (headless E2E repro) ──────────────────────────────
# Args: --online-host-test (P1: autoplace + auto end-turn que imita el botón
# "Discard & Pass") | --online-test=CODE (P2: confirma placement vacío y
# loguea estado del turno + visibilidad del botón).
# Vive AQUÍ (autoload) porque main.gd carga después de game_start.
var _test_mode: String = ""   # "host" | "join" | ""
var _test_repro: bool = false
var _test_room_code: String = ""
var _test_log_path: String = ""
var _repro_passes: int = 0
var _repro_failures: PackedStringArray = []

## Expone el modo de test al UI (lobby.gd consulta si el autoload ya
## gestiona la conexión — evita doble CREATE_ROOM en el mismo frame).
var test_mode: String:
	get: return _test_mode

# ---------------------------------------------------------------------------
# Online test harness (headless E2E repro del bug "P2 sin botón Discard & Pass")
# ---------------------------------------------------------------------------

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--onet="):
			_test_mode = "join"
			_test_room_code = a.get_slice("=", 1)
			_test_log_path = "user://p2_client.log"
		elif a == "--onet-host":
			_test_mode = "host"
			_test_log_path = "user://p1_client.log"
		elif a.begins_with("--online-test="):
			# Alias de --onet=CODE — nomenclatura del harness v2 (main.gd
			# _enter_tree usa este nombre, pero la escena inicial es lobby.tscn
			# así que el autoload es el único punto que siempre corre).
			_test_mode = "join"
			_test_room_code = a.get_slice("=", 1)
			_test_log_path = "user://p2_client.log"
		elif a == "--onet-repro":
			_test_log_path = "user://p2_client.log"
			_run_button_repro.call_deferred()
	if _test_mode != "":
		_test_log("boot mode=%s code=%s" % [_test_mode, _test_room_code])
		game_start.connect(_on_test_game_start)
		if _test_mode == "host":
			# Host headless: conecta al relay, crea sala y publica el room_code
			# a /tmp para que el lanzador arranque P2 con el código correcto.
			connect_online()
			await connected
			create_room()
			room_created.connect(func(code: String) -> void:
				_test_log("room_code=%s" % code)
				var f := FileAccess.open("/tmp/bataz_room_code", FileAccess.WRITE)
				if f:
					f.store_string(code)
					f.close()
			)
		elif _test_mode == "join":
			# P2 headless: conecta al relay y se une a la sala del host.
			# Espejo del flujo host — sin depender de main.gd _enter_tree
			# (la escena inicial es lobby.tscn, main.tscn nunca carga al boot).
			connect_online()
			await connected
			join_room(_test_room_code)

## Repro del bug "P2 sin botón Discard & Pass" corriendo en el boot REAL
## del juego (los autoloads compilan bien aquí, a diferencia de --script).
func _run_button_repro() -> void:
	_repro_passes = 0
	_repro_failures = []
	var check := func(cond: bool, msg: String) -> void:
		if cond:
			_repro_passes += 1
			print("PASS: " + msg)
		else:
			_repro_failures.append(msg)
			print("FAIL: " + msg)

	var sleep_frames := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame

	# Contexto online de P2, tal como lo deja la sesión real
	var nm := self
	nm.is_online = true
	nm.my_player_slot = 2
	var cs := get_tree().root.get_node("CardSystem")
	var tm := get_tree().root.get_node("TurnManager")
	cs.setup()

	# Instanciar la escena real de juego (la misma que carga lobby.gd)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	print("[REPRO] main.tscn cargada: %s" % [str(main_scene != null)])
	var main: Node = main_scene.instantiate()
	get_tree().root.add_child(main)
	print("[REPRO] main instanciada y agregada")
	await sleep_frames.call(2)
	print("[REPRO] 2 frames procesados")

	var hud: Node = main.get_node("HUD")
	print("[REPRO] HUD obtenido")
	var action_panel: Node = hud.get_node("ActionPanel")
	var discard_btn: Button = action_panel.get_node("VBox/DiscardPassBtn")
	var done_btn: Button = action_panel.get_node("VBox/DoneBtn")

	# Turno 1: P1 empieza
	print("[REPRO] llamando tm.start_game()…")
	tm.start_game()
	await sleep_frames.call(2)
	print("[REPRO] start_game completado (current=%d)" % tm.current_player)
	check.call(discard_btn.visible == false, "Turno 1 (P1): P2 no ve Discard & Pass")

	# Avance a P2 exactamente como END_TURN por relay
	tm.on_discard_and_pass()
	await sleep_frames.call(2)
	tm.end_turn()
	await sleep_frames.call(2)
	check.call(tm.current_player == 2, "current_player == 2 tras END_TURN")
	check.call(discard_btn.visible == true, "Turno 2 (P2): Discard & Pass visible")

	# FIX REPORTADO: durante RESOLVE_MOVEMENT, "Done" Y "Discard & Pass" juntos
	# (el movimiento entra por begin_movement_with_roll — on_card_played es
	# no-op para MOVEMENT; así lo hace NetworkManager.send_movement_with_roll)
	tm.begin_movement_with_roll(4)   # tirada fija: 4 puntos de movimiento
	await sleep_frames.call(2)
	check.call(tm.phase == TurnManager.Phase.RESOLVE_MOVEMENT, "Fase RESOLVE_MOVEMENT")
	check.call(done_btn.visible == true, "RESOLVE_MOVEMENT: Done visible")
	check.call(discard_btn.visible == true, "RESOLVE_MOVEMENT: Discard & Pass disponible")

	# Agotar puntos → END → sin botones
	while tm.movement_points > 0:
		tm.consume_movement_point()
	tm.on_movement_done()
	await sleep_frames.call(2)
	check.call(tm.phase == TurnManager.Phase.END, "Fase END tras movimiento")
	check.call(discard_btn.visible == false and done_btn.visible == false, "END: sin botones")

	if _repro_failures.is_empty():
		print("REPRO_RESULT: ALL_PASS (%d checks)" % _repro_passes)
		get_tree().quit(0)
	else:
		for f in _repro_failures:
			print("REPRO_FAIL_SUMMARY: " + f)
		get_tree().quit(1)
		if _test_mode == "host":
			# El lobby sin --bataz-autohost se queda en modo manual (headless
			# no puede pulsar botones): el harness conecta y el lobby crea la
			# sala en _on_connected.
			connect_online.call_deferred()
		# Nota: el joiner usa --bataz-autojoin=CODE (el lobby une solo).

func _test_log(t: String) -> void:
	var f := FileAccess.open(_test_log_path,
		FileAccess.READ_WRITE if FileAccess.file_exists(_test_log_path) else FileAccess.WRITE)
	if f == null: return
	f.seek_end(); f.store_line("[%8.2f] %s" % [Time.get_ticks_msec() / 1000.0, t]); f.close()

func _on_test_game_start(slot: int) -> void:
	_test_log("game_start slot=%d my_slot=%d online=%s" % [slot, my_player_slot, is_online])
	_run_online_test_flow(slot)

func _run_online_test_flow(slot: int) -> void:
	if slot == 1:
		# P1 (host): colocar 6 peones en filas 4-5 y confirmar
		await get_tree().create_timer(1.0).timeout
		for c in 6:
			GameManager.place_pawn(1, Vector2i(c, 4))
			await get_tree().create_timer(0.15).timeout
		GameManager.confirm_placement(1)
		confirm_placement()
		_test_log("p1 placed+confirmed pawns=%d" % GameManager.placement_p1.size())
		# Esperar a que el juego arranque (finalize vía relay de P2)
		await get_tree().create_timer(8.0).timeout
		var tm := get_tree().root.get_node("TurnManager")
		_test_log("p1 pre-end-turn player=%d phase=%s" % [
			tm.current_player, TurnManager.Phase.keys()[tm.phase]])
		if tm.current_player == 1:
			end_turn()   # imita el botón "Discard & Pass" de P1
			_test_log("p1 auto end_turn sent")
		await get_tree().create_timer(6.0).timeout
		_test_log_state()
		_test_log("TEST_WINDOW_DONE")
	else:
		# P2 (join): el placement llega por relay; solo confirma (vacío ok)
		await get_tree().create_timer(2.5).timeout
		confirm_placement()
		_test_log("p2 confirm sent (own dict size=%d)" % GameManager.placement_p2.size())
		# ── Verificación del fix "Discard & Pass siempre disponible" ──────────
		var scene_now := get_tree().current_scene
		_test_log("pre-HUD-check scene=%s" % [
			scene_now.name if scene_now else "NULL"])
		# Tras el finalize por relay (turn_started(1)), P2 juega MOVEMENT y el
		# HUD debe mostrar Done + Discard & Pass juntos en RESOLVE_MOVEMENT.
		await get_tree().create_timer(3.0).timeout
		var tm := get_tree().root.get_node("TurnManager")
		var scene := get_tree().current_scene
		var hud: Node = scene.get_node_or_null("HUD") if scene else null
		if hud == null:
			_test_log("VERIFY_SKIP: no HUD en escena actual")
		else:
			var action_panel: Node = hud.get_node("ActionPanel")
			var discard_btn: Button = action_panel.get_node("VBox/DiscardPassBtn")
			var done_btn: Button = action_panel.get_node("VBox/DoneBtn")
			_test_log("turn1 player=%d discard_btn=%s (esperado false, turno de P1)" % [
				tm.current_player, discard_btn.visible])
			tm.on_card_played(CardType.Type.MOVEMENT)
			await get_tree().process_frame
			await get_tree().process_frame
			_test_log("movement_phase done_btn=%s discard_btn=%s (esperado true true)" % [
				done_btn.visible, discard_btn.visible])
			while tm.movement_points > 0:
				tm.consume_movement_point()
			tm.on_movement_done()
			await get_tree().process_frame
			_test_log("end_phase done_btn=%s discard_btn=%s (esperado false false)" % [
				done_btn.visible, discard_btn.visible])
		await get_tree().create_timer(14.0).timeout   # ~t+16.5: tras end_turn de P1
		_test_log_state()
		_test_log("TEST_WINDOW_DONE")

func _test_log_state() -> void:
	var tm := get_tree().root.get_node("TurnManager")
	var scene := get_tree().current_scene
	var btn: Node = scene.get_node_or_null("HUD/ActionPanel/VBox/DiscardPassBtn") if scene else null
	var vis := "N/A(no_scene)" if btn == null else str(btn.visible)
	_test_log("state player=%d phase=%s discard_btn_visible=%s my_slot=%d" % [
		tm.current_player, TurnManager.Phase.keys()[tm.phase], vis, my_player_slot])

# ---------------------------------------------------------------------------
# connect_online
# ---------------------------------------------------------------------------
func connect_online() -> void:
	# Idempotente: el autoload conecta al boot (host headless) y lobby.gd
	# re-intenta al cargar la escena — no duplicar la conexión ni la sala.
	if is_online and _client:
		return
	is_online = true
	# Web (itch.io) → relay público en Railway con TLS; desktop → localhost.
	# Sin ProjectSettings lookup: una setting relay_url=localhost en
	# project.godot anulaba el default de web y el build de itch apuntaba
	# a localhost (bug reportado).
	var relay_url := "wss://bataz-relay-production.up.railway.app" if OS.has_feature("web") \
		else "ws://localhost:5000"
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

# ---------------------------------------------------------------------------
# Room management
# ---------------------------------------------------------------------------
func create_room() -> void:
	if _client:
		print("[NET-DBG] create_room llamado, stack:\n%s" % [get_stack() if get_stack() else "no-stack"])
		_client.create_room()

func join_room(code: String) -> void:
	if _client:
		_client.join_room(code)

# ---------------------------------------------------------------------------
# Placement phase — local only, no-ops for individual pawn placement
# ---------------------------------------------------------------------------
func place_pawn(_col: int, _row: int) -> void:
	pass  # Placement is handled locally by main.gd / GameManager

func remove_placement_pawn(_col: int, _row: int) -> void:
	pass  # Placement removal is handled locally

func confirm_placement() -> void:
	# Serialize own placement dict to array of [x, y] pairs
	var dict: Dictionary = GameManager.placement_p1 if my_player_slot == 1 else GameManager.placement_p2
	var arr: Array = []
	for pos in dict:
		arr.append([pos.x, pos.y])
	_client.send_game_action({ "action": "PLACEMENT_CONFIRMED", "placement": arr })
	_own_placement_sent = true
	if not _opponent_placement.is_empty():
		_apply_both_placements()

# ---------------------------------------------------------------------------
# Gameplay actions (called by main.gd on the ACTIVE player's side)
# ---------------------------------------------------------------------------
## Envío genérico de acciones al oponente vía relay
func send_game_action(payload: Dictionary) -> void:
	_client.send_game_action(payload)

## Test action automático: envía un TEST_PING tras cambiar de escena.
## Vive en el autoload (persiste entre escenas) — el Lobby se libera en
## change_scene y su get_tree() sería null al expirar cualquier timer propio.
func run_test_action() -> void:
	await get_tree().create_timer(3.0).timeout
	if not is_online:
		return
	send_game_action({"action": "TEST_PING", "n": 1})
	print("[BATAZ_ONLINE] test_action_sent")

func play_card(card_index: int) -> void:
	var type: CardType.Type = CardSystem.play_card(my_player_slot, card_index)
	var payload: Dictionary = {
		"action": "PLAY_CARD",
		"card_index": card_index,
		"card_type": CardType.Type.keys()[type]
	}
	if type == CardType.Type.MOVEMENT:
		# on_card_played rolls 1d4 internally and sets movement_points
		TurnManager.on_card_played(type)
		payload["die_result"] = TurnManager.movement_points
	else:
		TurnManager.on_card_played(type)
	_client.send_game_action(payload)

func send_movement_with_roll(card_index: int, roll: int) -> void:
	TurnManager.begin_movement_with_roll(roll)
	_client.send_game_action({
		"action": "PLAY_CARD",
		"card_index": card_index,
		"card_type": "MOVEMENT",
		"die_result": roll
	})

func discard_and_pass() -> void:
	_client.send_game_action({ "action": "DISCARD_AND_PASS" })
	TurnManager.on_discard_and_pass()

func move_pawn(from: Vector2i, to: Vector2i) -> void:
	GameManager.move_pawn(from, to)
	TurnManager.consume_movement_point()
	_client.send_game_action({
		"action": "MOVE_PAWN",
		"from": [from.x, from.y],
		"to": [to.x, to.y]
	})

func done_moving() -> void:
	_client.send_game_action({ "action": "DONE_MOVING" })
	TurnManager.on_movement_done()

func declare_attack(attacker: Vector2i, defender: Vector2i, die_sides: int) -> void:
	_client.send_game_action({
		"action": "DECLARE_ATTACK",
		"attacker": [attacker.x, attacker.y],
		"defender": [defender.x, defender.y],
		"die_sides": die_sides
	})
	TurnManager.on_attack_declared_with_roll(attacker, defender, 0, die_sides)

func play_defense(card_index: int) -> void:
	CardSystem.play_card(my_player_slot, card_index)
	_client.send_game_action({
		"action": "DEFENSE_RESPONSE",
		"played": true,
		"card_index": card_index
	})

func pass_defense() -> void:
	_client.send_game_action({
		"action": "DEFENSE_RESPONSE",
		"played": false,
		"card_index": -1
	})

func send_attack_roll(atk_roll: int, die_sides: int) -> void:
	TurnManager.pending_attack["atk_roll"] = atk_roll
	_client.send_game_action({
		"action": "ATTACK_ROLL",
		"atk_roll": atk_roll,
		"die_sides": die_sides
	})

func send_defense_roll(def_roll: int, def_die_sides: int) -> void:
	_client.send_game_action({
		"action": "DEFENSE_ROLL",
		"def_roll": def_roll,
		"def_die_sides": def_die_sides
	})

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

func end_turn() -> void:
	_client.send_game_action({ "action": "END_TURN" })
	TurnManager.end_turn()

# ---------------------------------------------------------------------------
# Relay client callbacks
# ---------------------------------------------------------------------------
func _on_connected() -> void:
	event_logged.emit("Connected to relay")
	connected.emit()

func _on_room_created(code: String) -> void:
	last_room_code = code
	event_logged.emit("Room created: %s" % code)
	room_created.emit(code)

func _on_game_started(slot: int) -> void:
	my_player_slot = slot
	event_logged.emit("Game started — you are Player %d" % slot)
	game_start.emit(slot)

func _on_opponent_disconnected() -> void:
	print("[BATAZ_ONLINE] opponent_disconnected slot=%d" % my_player_slot)
	event_logged.emit("Opponent disconnected")
	opponent_disconnected.emit()

func _on_relay_error(reason: String) -> void:
	event_logged.emit("Relay error: %s" % reason)
	join_failed.emit(reason)

# ---------------------------------------------------------------------------
# Incoming game actions (from opponent via relay)
# ---------------------------------------------------------------------------
func _on_game_action_received(payload: Dictionary) -> void:
	print("[BATAZ_ONLINE] action_received slot=%d action=%s" % [my_player_slot, str(payload.get("action", ""))])
	var action: String = payload.get("action", "")
	var remote_slot: int = 3 - my_player_slot  # The other player (1 or 2)

	match action:
		"PLACEMENT_CONFIRMED":
			_opponent_placement = payload.get("placement", [])
			event_logged.emit("Opponent confirmed placement")
			if _own_placement_sent:
				_apply_both_placements()

		"PLAY_CARD":
			var card_type_str: String = payload.get("card_type", "MOVEMENT")
			var card_index: int = payload.get("card_index", 0)
			var type: CardType.Type = CardType.Type[card_type_str]
			CardSystem.play_card(remote_slot, card_index)
			if type == CardType.Type.MOVEMENT:
				# Do NOT call on_card_played — it would re-roll the die
				var die_result: int = payload.get("die_result", 1)
				TurnManager.movement_points = die_result
				TurnManager.phase = TurnManager.Phase.RESOLVE_MOVEMENT
				TurnManager.phase_changed.emit(TurnManager.Phase.RESOLVE_MOVEMENT)
				TurnManager.movement_rolled.emit(TurnManager.movement_points)
			else:
				# ATTACK or DEFENSE — safe to call, no dice involved
				TurnManager.on_card_played(type)

		"DISCARD_AND_PASS":
			TurnManager.on_discard_and_pass()

		"END_TURN":
			# El oponente terminó su turno — avanzar el turno local para
			# que el juego continúe (end_turn emite turn_ended + _begin_turn
			# para el jugador local).
			TurnManager.end_turn()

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
			var die_sides: int = payload.get("die_sides", 4)
			TurnManager.on_attack_declared_with_roll(attacker, defender, 0, die_sides)

		"DEFENSE_RESPONSE":
			# I am the attacker — delegate rolling to main.gd via signal
			var played: bool = payload.get("played", false)
			var card_index: int = payload.get("card_index", -1)
			defense_response_received.emit(played, card_index)

		"ATTACK_ROLL":
			# I am the defender — show attacker's roll, then roll my own if defending
			var atk_roll: int = payload.get("atk_roll", 0)
			var die_sides: int = payload.get("die_sides", 4)
			attack_roll_received.emit(atk_roll, die_sides)

		"DEFENSE_ROLL":
			# I am the attacker — show defender's roll, then resolve
			var def_roll: int = payload.get("def_roll", 0)
			var def_die_sides: int = payload.get("def_die_sides", 0)
			defense_roll_received.emit(def_roll, def_die_sides)

		"ATTACK_RESOLVED":
			# I am the defender — apply the resolution locally
			var atk_roll: int = payload.get("atk_roll", 0)
			var def_roll: int = payload.get("def_roll", 0)
			var def_die_sides: int = payload.get("def_die_sides", 0)
			var survives: bool = payload.get("survives", false)
			var played: bool = payload.get("played", false)
			var defender_pos := Vector2i(
				payload["defender_pos"][0], payload["defender_pos"][1])
			TurnManager.on_defense_resolved_with_rolls(
				played, atk_roll, def_roll, def_die_sides)
			if not survives:
				GameManager.remove_pawn_at(defender_pos)

		"END_TURN":
			TurnManager.end_turn()

		_:
			push_warning("[NetworkManager] Unknown action: %s" % action)

# ---------------------------------------------------------------------------
# Placement helpers
# ---------------------------------------------------------------------------
func _apply_both_placements() -> void:
	# Populate the opponent's placement dict in GameManager
	var opponent_slot: int = 3 - my_player_slot
	var opponent_dict: Dictionary
	if opponent_slot == 1:
		opponent_dict = GameManager.placement_p1
	else:
		opponent_dict = GameManager.placement_p2
	opponent_dict.clear()
	for pair in _opponent_placement:
		var pos := Vector2i(pair[0], pair[1])
		opponent_dict[pos] = opponent_slot

	# Both placements are ready — finalize and start the game.
	# We must set state to PLACEMENT_P2 so finalize_placement() proceeds correctly.
	# (The local confirm_placement(player) chain already advanced state on local side,
	# but in online mode we bypass it and go straight to finalize.)
	GameManager.state = GameManager.State.PLACEMENT_P2
	GameManager.finalize_placement()
	event_logged.emit("Both placements applied — game started")
