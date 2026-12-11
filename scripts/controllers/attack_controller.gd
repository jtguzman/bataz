# res://scripts/controllers/attack_controller.gd
class_name AttackController extends Node

## Controller para la lógica de ataque (selección y ejecución)
##
## Características:
## - Maneja selección de carta de ataque desde la mano
## - Selección de atacante y objetivo
## - Ejecución de ataque con animación
## - Soporte para online y hot-seat
## - Tracking de tutorial
##
## Uso:
## ```gdscript
## var attack := AttackController.new()
## attack.setup(board, hud, tutorial_overlay)
## add_child(attack)
## attack.on_attack_card_pending(1, 2)  # Player 1, card index 2
## attack.handle_cell_tap(Vector2i(3, 4))  # Select attacker
## ```

# ═══════════════════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════════════════

## Se emite cuando se resuelve un ataque (para stats tracking)
signal attack_executed(attacker_pos: Vector2i, defender_pos: Vector2i)

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Referencias a nodos del juego
var _board: Node2D
var _hud: CanvasLayer
var _tutorial_overlay: CanvasLayer = null

## Estado de selección de ataque con carta
var _pending_attack_card_index: int = -1
var _pending_attacker_pos: Vector2i = Vector2i(-1, -1)

## Estado de ataque en fase RESOLVE_ATTACK
var _attack_selected: Vector2i = Vector2i(-1, -1)

## Posición del atacante activo (para animación)
var _active_attacker_pos: Vector2i = Vector2i(-1, -1)

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

## Configura el controller con referencias
##
## @param board: Nodo del tablero
## @param hud: Nodo del HUD
## @param tutorial_overlay: Overlay de tutorial (opcional)
func setup(board: Node2D, hud: CanvasLayer, tutorial_overlay: CanvasLayer = null) -> void:
	_board = board
	_hud = hud
	_tutorial_overlay = tutorial_overlay

## Se llama cuando el jugador selecciona una carta de ataque
##
## @param player: Jugador que seleccionó la carta
## @param card_index: Índice de la carta en la mano
func on_attack_card_pending(player: int, card_index: int) -> void:
	assert(player == TurnManager.current_player, \
		"[AttackController] attack_card_pending from wrong player %d" % player)
	if player != TurnManager.current_player:
		return
	_pending_attack_card_index = card_index
	_pending_attacker_pos = Vector2i(-1, -1)
	_board.clear_highlights()

## Se llama cuando el jugador cancela la selección de carta de ataque
func on_attack_card_cancelled() -> void:
	_pending_attack_card_index = -1
	_pending_attacker_pos = Vector2i(-1, -1)
	_board.clear_highlights()

## Maneja un tap en celda cuando hay carta de ataque pendiente
##
## @param cell: Celda clickeada
func handle_attack_card_tap(cell: Vector2i) -> void:
	if not _can_player_input(TurnManager.current_player):
		return
	var team := TurnManager.current_player

	# Caso 1: No hay atacante seleccionado - seleccionar uno
	if _pending_attacker_pos == Vector2i(-1, -1):
		if GameManager.get_team_at(cell) == team:
			var own_targets: Array[Vector2i] = GameManager.get_valid_attack_targets(cell)
			if not own_targets.is_empty():
				_pending_attacker_pos = cell
				_board.set_selected(cell)
				_board.highlight_attack_targets(own_targets)
		return

	# Caso 2: Hay atacante seleccionado
	var targets: Array[Vector2i] = GameManager.get_valid_attack_targets(_pending_attacker_pos)

	# Caso 2a: Celda es objetivo válido - ejecutar ataque
	if cell in targets:
		_execute_pending_attack(cell)
		return

	# Caso 2b: Celda es otro pawn del mismo team - cambiar selección
	if GameManager.get_team_at(cell) == team and not GameManager.get_valid_attack_targets(cell).is_empty():
		_pending_attacker_pos = cell
		_board.set_selected(cell)
		_board.highlight_attack_targets(GameManager.get_valid_attack_targets(cell))
		return

	# Caso 2c: Click fuera de rango - deseleccionar
	_pending_attacker_pos = Vector2i(-1, -1)
	_board.clear_highlights()

## Maneja un tap en celda durante fase RESOLVE_ATTACK
##
## @param cell: Celda clickeada
func handle_attack_tap(cell: Vector2i) -> void:
	if not _can_player_input(TurnManager.current_player):
		return
	var team := TurnManager.current_player

	# Caso 1: No hay atacante seleccionado - seleccionar uno
	if _attack_selected == Vector2i(-1, -1):
		if GameManager.get_team_at(cell) == team:
			var own_targets: Array[Vector2i] = GameManager.get_valid_attack_targets(cell)
			if not own_targets.is_empty():
				_attack_selected = cell
				_board.set_selected(cell)
				_board.highlight_attack_targets(own_targets)
		return

	# Caso 2: Hay atacante seleccionado
	var targets: Array[Vector2i] = GameManager.get_valid_attack_targets(_attack_selected)

	# Caso 2a: Celda es objetivo válido - ejecutar ataque
	if cell in targets:
		_execute_attack(_attack_selected, cell, team)
		_board.clear_highlights()
		return

	# Caso 2b: Click fuera de rango - deseleccionar
	_attack_selected = Vector2i(-1, -1)
	_board.clear_highlights()

## Reinicia el estado del controller
func reset() -> void:
	_attack_selected = Vector2i(-1, -1)
	_pending_attack_card_index = -1
	_pending_attacker_pos = Vector2i(-1, -1)

## Resalta ataque pendiente en el tablero (usado en fase RESOLVE_DEFENSE)
##
## @param attacker_pos: Posición del atacante
## @param defender_pos: Posición del defensor
func highlight_pending_attack(attacker_pos: Vector2i, defender_pos: Vector2i) -> void:
	if attacker_pos != Vector2i(-1, -1):
		_board.set_selected(attacker_pos)
	if defender_pos != Vector2i(-1, -1):
		var targets: Array[Vector2i] = [defender_pos]
		_board.highlight_attack_targets(targets)

## Limpia la posición del atacante activo (después de resolver ataque)
func clear_active_attacker() -> void:
	_active_attacker_pos = Vector2i(-1, -1)

## Retorna la posición del atacante activo
func get_active_attacker_pos() -> Vector2i:
	return _active_attacker_pos

## Verifica si hay una carta de ataque pendiente
func has_pending_attack_card() -> bool:
	return _pending_attack_card_index >= 0

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Verifica si el jugador puede hacer input
func _can_player_input(player: int) -> bool:
	if NetworkManager.is_online:
		return NetworkManager.my_player_slot == player
	return true

## Ejecuta el ataque con carta de ataque pendiente
func _execute_pending_attack(enemy_cell: Vector2i) -> void:
	var player := TurnManager.current_player
	var attacker := _pending_attacker_pos
	var card_index := _pending_attack_card_index
	_pending_attack_card_index = -1
	_pending_attacker_pos = Vector2i(-1, -1)

	# Modo online
	if NetworkManager.is_online:
		var online_adjacent := GameManager.get_adjacent_allies(attacker, NetworkManager.my_player_slot)
		var die_sides := DiceRoller.get_die_sides(online_adjacent)
		if _board.pawn_nodes.has(attacker):
			_board.pawn_nodes[attacker].play_attack_anim(_board.get_cell_center(enemy_cell))
		_active_attacker_pos = attacker
		NetworkManager.play_card(card_index)
		NetworkManager.declare_attack(attacker, enemy_cell, die_sides)
		attack_executed.emit(attacker, enemy_cell)
		return

	# Modo hot-seat
	CardSystem.play_card(player, card_index)
	TurnManager.on_card_played(CardType.Type.ATTACK)
	var adjacent := GameManager.get_adjacent_allies(attacker, player)
	if _board.pawn_nodes.has(attacker):
		_board.pawn_nodes[attacker].play_attack_anim(_board.get_cell_center(enemy_cell))
	_active_attacker_pos = attacker
	TurnManager.on_attack_declared(attacker, enemy_cell, adjacent)
	if _tutorial_overlay:
		_tutorial_overlay.on_action_performed("attack_declared")
	attack_executed.emit(attacker, enemy_cell)

## Ejecuta ataque directo (sin carta) durante fase RESOLVE_ATTACK
func _execute_attack(attacker: Vector2i, defender: Vector2i, team: int) -> void:
	# Modo online
	if NetworkManager.is_online:
		var online_adjacent := GameManager.get_adjacent_allies(attacker, NetworkManager.my_player_slot)
		var die_sides := DiceRoller.get_die_sides(online_adjacent)
		if _board.pawn_nodes.has(attacker):
			_board.pawn_nodes[attacker].play_attack_anim(_board.get_cell_center(defender))
		_active_attacker_pos = attacker
		NetworkManager.declare_attack(attacker, defender, die_sides)
		attack_executed.emit(attacker, defender)
		return

	# Modo hot-seat
	if _board.pawn_nodes.has(attacker):
		_board.pawn_nodes[attacker].play_attack_anim(_board.get_cell_center(defender))
	_active_attacker_pos = attacker
	var adjacent := GameManager.get_adjacent_allies(attacker, team)
	TurnManager.on_attack_declared(attacker, defender, adjacent)
	attack_executed.emit(attacker, defender)
