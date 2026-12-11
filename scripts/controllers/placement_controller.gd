# res://scripts/controllers/placement_controller.gd
class_name PlacementController extends Node

## Controller para la fase de placement (colocación inicial de pawns)
##
## Características:
## - Maneja clicks en el tablero durante placement
## - Añade/quita pawns en la zona de placement
## - Valida input del jugador correcto (online/hot-seat)
## - Confirma placement y avanza el estado del juego
##
## Uso:
## ```gdscript
## var placement := PlacementController.new()
## placement.setup(board, hud)
## add_child(placement)
## placement.handle_cell_tap(Vector2i(0, 0), 1)
## placement.confirm_placement(1)
## ```

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Referencias a nodos del juego
var _board: Node2D
var _hud: CanvasLayer

## Flag para evitar input durante transiciones
var _is_transitioning: bool = false

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

## Configura el controller con referencias a board y HUD
##
## @param board: Nodo del tablero
## @param hud: Nodo del HUD
func setup(board: Node2D, hud: CanvasLayer) -> void:
	_board = board
	_hud = hud

## Inicia la fase de placement para un jugador
##
## Muestra la zona de placement y la UI correspondiente.
##
## @param player: Jugador que va a colocar pawns (1 o 2)
func start_placement(player: int) -> void:
	# En online, solo mostrar UI si soy yo
	if NetworkManager.is_online and NetworkManager.my_player_slot != player:
		return

	_board.clear_highlights()
	_board.clear_placement_zone()
	_board.highlight_placement_zone(GameManager.get_placement_zone(player))
	_hud.show_placement_ui(player)

## Maneja un tap en una celda del tablero durante placement
##
## Añade o quita un pawn según el estado actual.
##
## @param cell: Celda del tablero clickeada
## @param player: Jugador activo (1 o 2)
func handle_cell_tap(cell: Vector2i, player: int) -> void:
	if _is_transitioning:
		return
	if not _can_player_input(player):
		return

	# Modo online
	if NetworkManager.is_online:
		_handle_online_placement_tap(cell, player)
		return

	# Modo hot-seat
	_handle_hotceat_placement_tap(cell, player)

## Confirma el placement del jugador y avanza el estado
##
## @param player: Jugador que confirma (1 o 2)
func confirm_placement(player: int) -> void:
	_is_transitioning = true
	_hud.hide_placement_ui()

	# Modo online
	if NetworkManager.is_online:
		_board.clear_placement_zone()
		NetworkManager.confirm_placement()
		_is_transitioning = false
		return

	# Modo hot-seat
	if player == 1:
		_board.clear_placement_pawns(1)
	elif player == 2:
		_board.clear_placement_zone()
	GameManager.confirm_placement(player)
	_is_transitioning = false

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Verifica si el jugador puede hacer input
##
## En online, solo el jugador local puede hacer input.
## En hot-seat, ambos jugadores pueden hacer input.
##
## @param player: Jugador que intenta hacer input
## @return: true si el jugador puede hacer input
func _can_player_input(player: int) -> bool:
	if NetworkManager.is_online:
		return NetworkManager.my_player_slot == player
	return true

## Maneja tap en modo online
func _handle_online_placement_tap(cell: Vector2i, player: int) -> void:
	var zone: Array[Vector2i] = GameManager.get_placement_zone(player)
	if cell not in zone:
		return

	var placement_dict := GameManager.placement_p1 if player == 1 else GameManager.placement_p2

	if placement_dict.has(cell):
		# Quitar pawn
		NetworkManager.remove_placement_pawn(cell.x, cell.y)
		placement_dict.erase(cell)
	elif placement_dict.size() < 6:
		# Añadir pawn
		NetworkManager.place_pawn(cell.x, cell.y)
		placement_dict[cell] = player

	_board.render_placement(placement_dict, player)
	_hud.update_placement_count(placement_dict.size())

## Maneja tap en modo hot-seat
func _handle_hotceat_placement_tap(cell: Vector2i, player: int) -> void:
	var zone: Array[Vector2i] = GameManager.get_placement_zone(player)
	if cell not in zone:
		return

	var placement_dict := GameManager.placement_p1 if player == 1 else GameManager.placement_p2

	if placement_dict.has(cell):
		# Quitar pawn
		GameManager.remove_pawn_from_placement(player, cell)
	elif placement_dict.size() < 6:
		# Añadir pawn
		GameManager.place_pawn(player, cell)

	_board.render_placement(placement_dict, player)
	_hud.update_placement_count(placement_dict.size())
