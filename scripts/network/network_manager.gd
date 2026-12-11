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

# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------
var _client: Node = null       # relay_client.gd instance
var _own_placement_sent: bool = false
var _opponent_placement: Array = []  # Array of [x, y] pairs received from opponent

# ---------------------------------------------------------------------------
# connect_online
# ---------------------------------------------------------------------------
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

# ---------------------------------------------------------------------------
# Room management
# ---------------------------------------------------------------------------
func create_room() -> void:
	if _client:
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
