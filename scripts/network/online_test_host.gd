class_name OnlineTestHost
## Fully synchronous test helpers — no await, so MCP single-expression
## calls get real values instead of coroutine states.

static func _root() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

static func _nm() -> Node:
	return _root().root.get_node("/root/NetworkManager")

static func _tm() -> Node:
	return _root().root.get_node("/root/TurnManager")

static func _stash_code(code: String) -> void:
	Engine.set_meta("room_code", code)

static func _stash_roll(kind: String, roll: int, _sides: int) -> void:
	Engine.set_meta("last_" + kind + "_roll", roll)

static func _wire_signals() -> void:
	var nm := _nm()
	if not nm.room_created.is_connected(_stash_code):
		nm.room_created.connect(_stash_code)
	if not nm.attack_roll_received.is_connected(_stash_roll.bind("atk")):
		nm.attack_roll_received.connect(_stash_roll.bind("atk"))
	if not nm.defense_roll_received.is_connected(_stash_roll.bind("def")):
		nm.defense_roll_received.connect(_stash_roll.bind("def"))

static func goto_lobby() -> String:
	_root().change_scene_to_file("res://scenes/ui/lobby.tscn")
	return str(_root().current_scene.name)

static func start_hosting() -> String:
	_wire_signals()
	var nm := _nm()
	nm.connect_online()
	nm.create_room()
	return "fired online=%s" % nm.is_online

static func get_room_code() -> String:
	return str(Engine.get_meta("room_code", ""))

static func online_state() -> String:
	var nm := _nm()
	var tm := _tm()
	var peers := 0
	var mp := _root().get_multiplayer()
	if mp != null and mp.multiplayer_peer != null and mp.multiplayer_peer.get_peer_ids().size() > 0:
		peers = mp.multiplayer_peer.get_peer_ids().size()
	var scene := "none"
	if _root().current_scene: scene = _root().current_scene.name
	return "online=%s slot=%d peers=%d phase=%s scene=%s paused=%s" % [
		nm.is_online, nm.my_player_slot, peers,
		tm.Phase.keys()[tm.phase], scene, str(_root().paused)]

static func last_rolls() -> String:
	return "host atk=%s def=%s" % [Engine.get_meta("last_atk_roll", -1), Engine.get_meta("last_def_roll", -1)]

static func p1_fire_movement(from: Vector2i, to: Vector2i) -> String:
	var nm := _nm()
	nm.play_card(0)
	nm.send_movement_with_roll(0, 4)
	nm.move_pawn(from, to)
	nm.done_moving()
	return "fired move %s->%s" % [from, to]

static func p1_fire_attack(attacker: Vector2i, defender: Vector2i) -> String:
	_nm().declare_attack(attacker, defender, 4)
	return "fired attack %s->%s" % [attacker, defender]

static func board_snapshot() -> String:
	var tm := _tm()
	var bs = tm.get("board_state")
	if bs == null:
		var b := _root().root.get_node_or_null("/root/Board")
		bs = b.get("board_state") if b else null
	return "board=%s player=%d phase=%s" % [bs, tm.current_player, tm.Phase.keys()[tm.phase]]

static func post_disconnect_state() -> String:
	var nm := _nm()
	var scene := "none"
	if _root().current_scene: scene = _root().current_scene.name
	return "post_drop online=%s slot=%d paused=%s scene=%s" % [
		nm.is_online, nm.my_player_slot, str(_root().paused), scene]
