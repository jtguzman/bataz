# res://network/relay_client.gd
# WebSocket relay client — pure GDScript, no plugins.
# Works on Web, Windows, Android, iOS.
extends Node

# ── Config ───────────────────────────────────────────────────────────────────
var url: String = ""  # set by NetworkManager before connect_to_relay()

# ── Signals ──────────────────────────────────────────────────────────────────
signal connected
signal disconnected
signal room_created(code: String)
signal game_started(slot: int)
signal game_action_received(payload: Dictionary)
signal opponent_disconnected
signal relay_error(message: String)

# ── Private ───────────────────────────────────────────────────────────────────
var _ws: WebSocketPeer = WebSocketPeer.new()
var _ready_to_send: bool = false

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func connect_to_relay() -> void:
	assert(url != "", "[RelayClient] url must be set before calling connect_to_relay()")
	_ws = WebSocketPeer.new()
	_ready_to_send = false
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

# ── Sending ───────────────────────────────────────────────────────────────────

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

# ── Receiving ─────────────────────────────────────────────────────────────────

func _handle_message(raw: String) -> void:
	var parsed: Variant = JSON.parse_string(raw)
	var msg := parsed as Dictionary
	if msg == null:
		return
	match msg.get("type", ""):
		"ROOM_CREATED":
			room_created.emit(msg.get("code", ""))
		"GAME_START":
			game_started.emit(msg.get("slot", 1))
		"GAME_ACTION":
			game_action_received.emit(msg.get("payload", {}))
		"OPPONENT_DISCONNECTED":
			opponent_disconnected.emit()
		"ERROR":
			relay_error.emit(msg.get("message", "Unknown error"))
