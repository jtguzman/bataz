# res://scripts/controllers/movement_controller.gd
class_name MovementController extends Node

## Controller para la fase de movimiento de pawns
##
## Características:
## - Maneja selección de pawns y destinos de movimiento
## - Valida movimientos según puntos disponibles
## - Tracking de tutorial (opcional)
## - Lógica diferente para online/hot-seat
## - Auto-termina movimiento cuando se agotan puntos
##
## Uso:
## ```gdscript
## var movement := MovementController.new()
## movement.setup(board, tutorial_overlay)
## add_child(movement)
## movement.handle_cell_tap(Vector2i(2, 3))
## movement.finish_movement()
## ```

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Referencias a nodos del juego
var _board: Node2D
var _tutorial_overlay: CanvasLayer = null

## Celda del pawn seleccionado para mover (Vector2i(-1, -1) si ninguno)
var _move_selected: Vector2i = Vector2i(-1, -1)

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

## Configura el controller con referencias
##
## @param board: Nodo del tablero
## @param tutorial_overlay: Overlay de tutorial (opcional, puede ser null)
func setup(board: Node2D, tutorial_overlay: CanvasLayer = null) -> void:
	_board = board
	_tutorial_overlay = tutorial_overlay

## Maneja un tap en una celda del tablero durante movimiento
##
## @param cell: Celda clickeada
func handle_cell_tap(cell: Vector2i) -> void:
	if not _can_player_input(TurnManager.current_player):
		return

	var team := TurnManager.current_player

	# Caso 1: No hay pawn seleccionado - seleccionar uno
	if _move_selected == Vector2i(-1, -1):
		if GameManager.get_team_at(cell) == team:
			_select_pawn(cell)
		return

	# Caso 2: Hay pawn seleccionado
	var moves: Array[Vector2i] = GameManager.get_valid_moves(_move_selected)

	# Caso 2a: Celda es un destino válido - mover pawn
	if cell in moves and TurnManager.movement_points > 0:
		_execute_move(_move_selected, cell, team)
		return

	# Caso 2b: Celda es otro pawn del mismo team - cambiar selección
	if GameManager.get_team_at(cell) == team:
		_select_pawn(cell)
		return

	# Caso 2c: Click fuera de rango - deseleccionar
	_deselect_pawn()

## Termina la fase de movimiento
func finish_movement() -> void:
	if not _can_player_input(TurnManager.current_player):
		return
	if NetworkManager.is_online:
		NetworkManager.done_moving()
	else:
		TurnManager.on_movement_done()

## Reinicia el estado del controller (ej: al iniciar nuevo turno)
func reset() -> void:
	_move_selected = Vector2i(-1, -1)

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Verifica si el jugador puede hacer input
func _can_player_input(player: int) -> bool:
	if NetworkManager.is_online:
		return NetworkManager.my_player_slot == player
	return true

## Selecciona un pawn para mover
func _select_pawn(cell: Vector2i) -> void:
	_move_selected = cell
	_board.set_selected(cell)
	_board.highlight_moves(GameManager.get_valid_moves(cell))

## Deselecciona el pawn actual
func _deselect_pawn() -> void:
	_move_selected = Vector2i(-1, -1)
	_board.clear_highlights()

## Ejecuta un movimiento de pawn
func _execute_move(from: Vector2i, to: Vector2i, _team: int) -> void:
	if NetworkManager.is_online:
		# Online: enviar movimiento al servidor
		NetworkManager.move_pawn(from, to)
		_board.clear_highlights()
		_move_selected = to
		_board.set_selected(to)
	else:
		# Hot-seat: ejecutar movimiento local
		GameManager.move_pawn(from, to)
		TurnManager.consume_movement_point()
		_move_selected = to
		_board.set_selected(to)

		# Notificar tutorial si existe
		if _tutorial_overlay:
			_tutorial_overlay.on_action_performed("moved_pawn")

		# Si quedan puntos, mostrar movimientos posibles; si no, terminar
		if TurnManager.movement_points > 0:
			_board.highlight_moves(GameManager.get_valid_moves(to))
		else:
			_board.clear_highlights()
			TurnManager.on_movement_done()
