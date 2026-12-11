# res://scripts/game/game_manager.gd
extends Node

## GameManager - Autoload singleton que gestiona el estado del tablero y reglas del juego
##
## Responsabilidades:
## - Mantener el estado actual del tablero (qué equipo está en cada celda)
## - Validar movimientos y ataques según reglas del juego
## - Tracking de conteo de pawns por equipo
## - Gestionar la fase de placement (colocación inicial de piezas)
## - Detectar condiciones de victoria
##
## Este sistema NO renderiza el tablero — solo mantiene el estado lógico.
## Board.gd lee de aquí para visualizar.
##
## Acceso: `GameManager.get_team_at(pos)` desde cualquier script

# ═══════════════════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════════════════

## Se emite cuando el juego inicia (después de que ambos jugadores confirman placement)
signal game_started

## Se emite cuando un jugador gana
## @param winner: Jugador ganador (1 o 2)
signal game_over(winner: int)

## Se emite cuando un pawn es eliminado del tablero
## @param board_pos: Posición donde estaba el pawn
## @param team: Equipo del pawn eliminado (1 o 2)
signal pawn_removed(board_pos: Vector2i, team: int)

## Se emite cuando un pawn se mueve de una celda a otra
## @param from_pos: Posición origen
## @param to_pos: Posición destino
signal pawn_moved(from_pos: Vector2i, to_pos: Vector2i)

## Se emite cuando inicia la fase de placement para un jugador
## @param player: Jugador que debe colocar sus piezas (1 o 2)
signal placement_started(player: int)

# ═══════════════════════════════════════════════════════════════════════════
# ENUMS Y CONSTANTES
# ═══════════════════════════════════════════════════════════════════════════

## Estados del juego
enum State {
	SETUP,        ## Estado inicial antes de placement
	PLACEMENT_P1, ## Player 1 colocando piezas
	PLACEMENT_P2, ## Player 2 colocando piezas
	PLAYING,      ## Partida en curso
	GAME_OVER     ## Partida terminada
}

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES DE ESTADO
# ═══════════════════════════════════════════════════════════════════════════

## Estado actual del juego
var state: State = State.SETUP

## Representa el estado del tablero como Dictionary[Vector2i, int]
## Clave: Posición de la celda (Vector2i)
## Valor: Equipo que ocupa la celda (1 o 2). Si no está en el dict, celda vacía.
var board_state: Dictionary = {}

## Conteo de pawns por equipo [unused, player1_count, player2_count]
## Índice 0 no se usa. Índice 1 = P1, índice 2 = P2
## Cuando un conteo llega a 0 → game over
var pawn_count: Array[int] = [0, 6, 6]

## Diccionario temporal para placement del Player 1
## Se usa durante PLACEMENT_P1, luego se copia a board_state al finalizar
var placement_p1: Dictionary = {}

## Diccionario temporal para placement del Player 2
var placement_p2: Dictionary = {}

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS - Lifecycle
# ═══════════════════════════════════════════════════════════════════════════

## Resetea el estado del juego a inicial
## Limpia el tablero, placement dictionaries y reinicia contadores
func reset() -> void:
	state = State.SETUP
	board_state.clear()
	pawn_count = [0, 6, 6]
	placement_p1.clear()
	placement_p2.clear()

## Inicia la fase de placement
## Limpia el estado previo y comienza con Player 1
func start_placement() -> void:
	state = State.PLACEMENT_P1
	placement_p1.clear()
	placement_p2.clear()
	board_state.clear()
	pawn_count = [0, 6, 6]
	placement_started.emit(1)

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS - Placement
# ═══════════════════════════════════════════════════════════════════════════

## Retorna las celdas válidas para placement del jugador especificado
##
## Player 1: Filas 4-5 (parte inferior del tablero)
## Player 2: Filas 0-1 (parte superior del tablero)
## Cada zona tiene 12 celdas (2 filas × 6 columnas)
## El jugador debe colocar exactamente 6 pawns en su zona
##
## @param player: Jugador (1 o 2)
## @return: Array de posiciones válidas para colocar pawns
func get_placement_zone(player: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var rows: Array[int]
	if player == 1:
		rows = [4, 5]  # Filas inferiores
	else:
		rows = [0, 1]  # Filas superiores
	for row in rows:
		for col in 6:
			cells.append(Vector2i(col, row))
	return cells

## Coloca un pawn en la posición especificada durante placement
##
## Validaciones:
## - El jugador no puede tener más de 6 pawns
## - La posición debe estar dentro de su zona de placement
## - Si la posición ya tiene un pawn del jugador, no hace nada (permite "reseleccionar")
##
## @param player: Jugador colocando (1 o 2)
## @param pos: Posición donde colocar el pawn
func place_pawn(player: int, pos: Vector2i) -> void:
	var dict := placement_p1 if player == 1 else placement_p2

	# No permitir más de 6 pawns (a menos que esté reemplazando uno existente)
	if dict.size() >= 6 and not dict.has(pos):
		push_warning("[GameManager] place_pawn: player %d already has 6 pawns placed" % player)
		return

	# Validar que está en la zona del jugador
	var zone := get_placement_zone(player)
	if pos not in zone:
		push_warning("[GameManager] place_pawn: pos %s outside zone for player %d" % [str(pos), player])
		return

	dict[pos] = player

func remove_pawn_from_placement(player: int, pos: Vector2i) -> void:
	if player == 1:
		placement_p1.erase(pos)
	else:
		placement_p2.erase(pos)

func confirm_placement(player: int) -> void:
	var expected_state := State.PLACEMENT_P1 if player == 1 else State.PLACEMENT_P2
	if state != expected_state:
		push_error("[GameManager] confirm_placement: called for player %d in wrong state" % player)
		return
	var dict := placement_p1 if player == 1 else placement_p2
	if dict.size() != 6:
		push_error("[GameManager] confirm_placement: player %d has %d pawns, expected 6" % [player, dict.size()])
		return
	if player == 1:
		state = State.PLACEMENT_P2
		placement_started.emit(2)
	else:
		finalize_placement()

func finalize_placement() -> void:
	for pos in placement_p1:
		board_state[pos] = placement_p1[pos]
	for pos in placement_p2:
		board_state[pos] = placement_p2[pos]
	pawn_count = [0, placement_p1.size(), placement_p2.size()]
	state = State.PLAYING
	CardSystem.setup()
	TurnManager.start_game()
	game_started.emit()

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS - Consultas del tablero
# ═══════════════════════════════════════════════════════════════════════════

## Retorna el equipo que ocupa la posición especificada
##
## @param pos: Posición a consultar
## @return: 0 si vacía, 1 si Player 1, 2 si Player 2
func get_team_at(pos: Vector2i) -> int:
	return board_state.get(pos, 0)

## Verifica si una celda está ocupada por algún pawn
##
## @param pos: Posición a verificar
## @return: true si hay un pawn, false si está vacía
func is_occupied(pos: Vector2i) -> bool:
	return board_state.has(pos)

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS - Mutaciones del tablero
# ═══════════════════════════════════════════════════════════════════════════

## Mueve un pawn de una posición a otra
##
## IMPORTANTE: Esta función NO valida si el movimiento es legal.
## Debes validar con get_valid_moves() antes de llamar.
##
## Emite la señal pawn_moved para que Board actualice la visualización.
##
## @param from_pos: Posición origen (debe tener un pawn)
## @param to_pos: Posición destino
func move_pawn(from_pos: Vector2i, to_pos: Vector2i) -> void:
	if not board_state.has(from_pos):
		push_error("[GameManager] move_pawn: No pawn at %s" % str(from_pos))
		return

	var team: int = board_state[from_pos]
	board_state.erase(from_pos)
	board_state[to_pos] = team
	pawn_moved.emit(from_pos, to_pos)

## Elimina un pawn del tablero
##
## Esta función:
## 1. Quita el pawn del board_state
## 2. Decrementa el contador de pawns del equipo
## 3. Emite señal pawn_removed
## 4. Verifica condición de victoria
##
## @param pos: Posición del pawn a eliminar
func remove_pawn_at(pos: Vector2i) -> void:
	if not board_state.has(pos):
		push_warning("[GameManager] No pawn at %s" % str(pos))
		return

	var team: int = board_state[pos]
	board_state.erase(pos)
	pawn_count[team] -= 1
	pawn_removed.emit(pos, team)
	_check_win()  # Verificar si alguien ganó

## Cuenta el número de aliados adyacentes a una posición
##
## Fundamental para calcular el tamaño del dado en combate.
## Revisa las 8 celdas circundantes y cuenta cuántas tienen pawns del mismo equipo.
##
## @param pos: Posición central a revisar
## @param team: Equipo del cual contar aliados (1 o 2)
## @return: Número de aliados adyacentes (0-8)
func get_adjacent_allies(pos: Vector2i, team: int) -> int:
	var count := 0

	# Revisar 3×3 grid centrado en pos (excluyendo la celda central)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue  # Saltar celda central
			if get_team_at(Vector2i(pos.x + dx, pos.y + dy)) == team:
				count += 1

	return count

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS - Validación de acciones
# ═══════════════════════════════════════════════════════════════════════════

## Retorna todas las celdas válidas a las que un pawn puede moverse
##
## Movimiento tipo "rey de ajedrez": 1 celda en cualquier dirección (8 posibles)
## Solo puede moverse a celdas VACÍAS dentro de los límites del tablero.
##
## @param pos: Posición del pawn
## @return: Array de posiciones válidas para movimiento
func get_valid_moves(pos: Vector2i) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []

	# Revisar 3×3 grid
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue  # Saltar celda actual

			var neighbor := Vector2i(pos.x + dx, pos.y + dy)

			# Movimiento: solo a celdas vacías (team == 0)
			if _in_bounds(neighbor) and get_team_at(neighbor) == 0:
				moves.append(neighbor)

	return moves

## Retorna todos los pawns enemigos adyacentes que pueden ser atacados
##
## Un pawn solo puede atacar enemigos en celdas adyacentes (8 direcciones).
##
## @param pos: Posición del atacante
## @return: Array de posiciones de enemigos adyacentes
func get_valid_attack_targets(pos: Vector2i) -> Array[Vector2i]:
	var team := get_team_at(pos)
	var targets: Array[Vector2i] = []

	# Revisar 3×3 grid
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue

			var neighbor := Vector2i(pos.x + dx, pos.y + dy)
			var other := get_team_at(neighbor)

			# Ataque: solo a celdas con enemigos (other != 0 y other != team)
			if other != 0 and other != team:
				targets.append(neighbor)

	return targets

## Verifica si un equipo tiene al menos un pawn que puede atacar
##
## Útil para validar si una carta de ataque puede ser jugada.
##
## @param team: Equipo a verificar (1 o 2)
## @return: true si al menos un pawn tiene enemigos adyacentes
func has_valid_attacker(team: int) -> bool:
	for pos in board_state:
		if board_state[pos] == team:
			if not get_valid_attack_targets(pos).is_empty():
				return true  # Al menos un pawn puede atacar
	return false

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Verifica si una posición está dentro de los límites del tablero (6×6)
##
## @param pos: Posición a verificar
## @return: true si está dentro del tablero
func _in_bounds(pos: Vector2i) -> bool:
	# Tablero 6×6: columnas 0-5, filas 0-5
	return pos.x >= 0 and pos.x < 6 and pos.y >= 0 and pos.y < 6

## Verifica si algún jugador ganó (se queda sin pawns)
## Emite game_over si hay un ganador
func _check_win() -> void:
	if pawn_count[1] <= 0:
		state = State.GAME_OVER
		game_over.emit(2)  # Player 2 gana
	elif pawn_count[2] <= 0:
		state = State.GAME_OVER
		game_over.emit(1)  # Player 1 gana

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS - Tutorial/Puzzle support
# ═══════════════════════════════════════════════════════════════════════════

## Carga un estado customizado del tablero (usado por puzzles de tutorial)
##
## En lugar de usar el flujo normal de placement, carga directamente
## una configuración específica de pawns.
##
## @param custom_board: Dictionary con estado del tablero (Vector2i → int)
func load_custom_state(custom_board: Dictionary) -> void:
	board_state = custom_board.duplicate()

	# Recalcular conteo de pawns desde el estado
	pawn_count = [0, 0, 0]
	for pos in board_state:
		var team: int = board_state[pos]
		pawn_count[team] += 1

	state = State.PLAYING
