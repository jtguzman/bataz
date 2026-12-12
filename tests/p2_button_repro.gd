extends SceneTree

## Repro headless del bug reportado:
## "estoy en player 2 turn y necesito el boton discard and pass y no lo tengo"
##
## Ejercita la cadena real: TurnManager signals -> HUD._on_turn_started /
## _on_phase_changed -> ActionPanel.show_discard_pass() -> discard_pass_btn.visible
## con el contexto online de P2 (is_online=true, my_player_slot=2).

var _failures: PackedStringArray = []
var _passes: int = 0

func _init() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
		print("PASS: " + msg)
	else:
		_failures.append(msg)
		print("FAIL: " + msg)

func _run() -> void:
	var nm: Node = root.get_node("NetworkManager")
	var cs: Node = root.get_node("CardSystem")
	var tm: Node = root.get_node("TurnManager")

	# ── Contexto online de P2, tal como lo deja la sesión real ──────────────
	nm.is_online = true
	nm.my_player_slot = 2
	cs.setup()

	# Instanciar la escena real de juego (la misma que carga lobby.gd)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	if main_scene == null:
		print("REPRO_FAIL: no se pudo cargar res://scenes/main.tscn")
		quit(1)
		return
	var main: Node = main_scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var hud: Node = main.get_node("HUD")
	var action_panel: Node = hud.get_node("ActionPanel")
	var discard_btn: Button = action_panel.get_node("VBox/DiscardPassBtn")

	# ── Turno 1: P1 empieza (ambos clientes ven turn_started(1)) ────────────
	tm.start_game()
	await process_frame
	_check(discard_btn.visible == false,
		"Turno 1 (P1): P2 NO debe ver Discard & Pass (btn visible=%s)" % discard_btn.visible)
	_check(action_panel.visible == true,
		"Turno 1 (P1): ActionPanel visible (aunque sin botones)")

	# ── P1 descarta y pasa → END_TURN por relay → turno de P2 ───────────────
	# Reproduce exactamente lo que hace el cliente de P2 al recibir
	# DISCARD_AND_PASS y luego END_TURN por el relay.
	tm.on_discard_and_pass()   # P2 recibe DISCARD_AND_PASS: phase=END
	await process_frame
	_check(discard_btn.visible == false,
		"Tras DISCARD_AND_PASS (fase END, P1 aún current): botón oculto")
	tm.end_turn()              # P2 recibe END_TURN: current_player=2
	await process_frame
	await process_frame
	_check(tm.current_player == 2, "current_player == 2 tras END_TURN")
	_check(discard_btn.visible == true,
		"Turno 2 (P2): P2 DEBE ver Discard & Pass (btn visible=%s)" % discard_btn.visible)
	_check(action_panel.visible == true, "ActionPanel visible en turno de P2")

	# ── P2 juega carta MOVEMENT → RESOLVE_MOVEMENT ──────────────────────────
	# Fix reportado: "Discard & Pass" debe estar SIEMPRE disponible; durante
	# el movimiento aparecen "Done" Y "Discard & Pass" juntos.
	var done_btn: Button = action_panel.get_node("VBox/DoneBtn")
	tm.on_card_played(CardType.Type.MOVEMENT)   # rola 1d4, phase=RESOLVE_MOVEMENT
	await process_frame
	_check(tm.phase == TurnManager.Phase.RESOLVE_MOVEMENT,
		"Fase RESOLVE_MOVEMENT tras jugar MOVEMENT")
	_check(done_btn.visible == true,
		"RESOLVE_MOVEMENT: botón Done visible")
	_check(discard_btn.visible == true,
		"RESOLVE_MOVEMENT: Discard & Pass SIEMPRE disponible (visible=%s)" % discard_btn.visible)

	# ── P2 agota puntos → Done → phase END → botones ocultos ────────────────
	while tm.movement_points > 0:
		tm.consume_movement_point()
	tm.on_movement_done()
	await process_frame
	_check(tm.phase == TurnManager.Phase.END, "Fase END tras agotar movimiento")
	_check(discard_btn.visible == false and done_btn.visible == false,
		"END: sin botones de acción (el turno ya está cerrando)")

	# ── P2 descarta y pasa → vuelta a P1 ────────────────────────────────────
	tm.on_discard_and_pass()
	tm.end_turn()
	await process_frame
	_check(discard_btn.visible == false,
		"Turno 3 (P1): P2 NO debe ver el botón de nuevo")

	# ── Firma del bug alternativo: slot incorrecto (=1) con turno de P2 ─────
	# Si en el cliente real my_player_slot quedara en 1, este es el síntoma:
	nm.my_player_slot = 1
	tm.end_turn()  # → P2 de nuevo
	await process_frame
	_check(discard_btn.visible == false,
		"BUG-SLOT: con my_player_slot=1 y turno de P2, botón oculto (firma del bug reportado)")
	nm.my_player_slot = 2  # restaurar

	if _failures.is_empty():
		print("REPRO_RESULT: ALL_PASS (%d checks)" % _passes)
		quit(0)
	else:
		for f in _failures:
			print("REPRO_FAIL_SUMMARY: " + f)
		quit(1)
