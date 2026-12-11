# res://scripts/controllers/defense_controller.gd
class_name DefenseController extends Node

## Controller para la lógica de defensa y resolución de ataques
##
## Características:
## - Maneja respuesta del defensor (jugar carta o pasar)
## - Coordina rolls de dados en modo online
## - Resuelve ataques con rolls
## - Tracking de stats
##
## Uso:
## ```gdscript
## var defense := DefenseController.new()
## defense.setup(board, hud, tutorial_overlay)
## add_child(defense)
## await defense.handle_defense_choice(true, 2)  # Played defense, card index 2
## ```

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Referencias a nodos del juego
var _board: Node2D
var _hud: CanvasLayer
var _tutorial_overlay: CanvasLayer = null

## Estado de defensa online
var _online_defense_was_played: bool = false
var _online_def_die_sides: int = 0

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

## Maneja la elección del defensor (jugar defensa o pasar)
##
## Esta función coordina todo el flujo de defensa y ataque, incluyendo rolls.
##
## @param played_defense: true si el defensor jugó carta de defensa
## @param card_index: Índice de la carta de defensa (-1 si no se jugó)
## Guard against re-entrant defense flows: a second call while one is in
## progress previously corrupted the roll pipeline and froze the game.
var _defense_flow_busy: bool = false

func handle_defense_choice(played_defense: bool, card_index: int) -> void:
	if TurnManager.pending_attack.is_empty():
		return
	if _defense_flow_busy:
		push_warning("[DefenseController] Ignoring defense choice: flow already in progress")
		return

	# Modo online
	if NetworkManager.is_online:
		_handle_online_defense_choice(played_defense, card_index)
		return

	# Modo hot-seat: rolls locales
	_defense_flow_busy = true
	await _handle_local_defense_choice(played_defense, card_index)
	_defense_flow_busy = false

## Maneja la respuesta del defensor en modo online (como atacante)
##
## Se llama cuando el atacante recibe la respuesta del defensor.
func handle_defense_response_received(played: bool, _card_index: int) -> void:
	# I am the attacker. Defender has chosen. Now I roll.
	var die_sides: int = TurnManager.pending_attack.get("die_sides", 4)
	var atk_roll: int = await _hud.request_roll(die_sides)
	NetworkManager.send_attack_roll(atk_roll, die_sides)
	if not played:
		# Defender passed — resolve immediately
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		NetworkManager.send_attack_resolved(defender_pos, false, atk_roll, 0, 0, false)
		TurnManager.on_defense_resolved_with_rolls(false, atk_roll, 0, 0)

## Maneja el roll de ataque recibido en modo online (como defensor)
##
## Se llama cuando el defensor recibe el roll del atacante.
func handle_attack_roll_received(atk_roll: int, die_sides: int) -> void:
	# I am the defender. Show the attacker's roll, then roll my own if defending.
	var remote_slot: int = 3 - NetworkManager.my_player_slot
	await _hud.show_opponent_roll("P%d attacks: 1d%d" % [remote_slot, die_sides], die_sides, atk_roll)
	if _online_defense_was_played:
		var def_roll: int = await _hud.request_roll(_online_def_die_sides)
		NetworkManager.send_defense_roll(def_roll, _online_def_die_sides)

## Maneja el roll de defensa recibido en modo online (como atacante)
##
## Se llama cuando el atacante recibe el roll del defensor.
func handle_defense_roll_received(def_roll: int, def_die_sides: int) -> void:
	# I am the attacker. Show the defender's roll, then resolve.
	var remote_slot: int = 3 - NetworkManager.my_player_slot
	await _hud.show_opponent_roll("P%d defends: 1d%d" % [remote_slot, def_die_sides], def_die_sides, def_roll)
	var atk_roll: int = TurnManager.pending_attack.get("atk_roll", 0)
	var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
	var survives: bool = def_roll >= atk_roll
	NetworkManager.send_attack_resolved(defender_pos, survives, atk_roll, def_roll, def_die_sides, true)
	TurnManager.on_defense_resolved_with_rolls(true, atk_roll, def_roll, def_die_sides)

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Maneja la elección de defensa en modo online
func _handle_online_defense_choice(played_defense: bool, card_index: int) -> void:
	if played_defense and card_index >= 0:
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		var adjacent := GameManager.get_adjacent_allies(defender_pos, NetworkManager.my_player_slot)
		_online_defense_was_played = true
		_online_def_die_sides = DiceRoller.get_die_sides(adjacent)
		NetworkManager.play_defense(card_index)
	else:
		_online_defense_was_played = false
		_online_def_die_sides = 0
		NetworkManager.pass_defense()

## Maneja la elección de defensa en modo hot-seat
func _handle_local_defense_choice(played_defense: bool, card_index: int) -> void:
	# Local mode — attacker rolls first, then defender (if played)
	var defender := 2 if TurnManager.current_player == 1 else 1
	var atk_die_sides: int = TurnManager.pending_attack["die_sides"]
	var atk_roll: int = await _hud.request_roll(atk_die_sides)
	var def_roll := 0
	var def_die_sides := 0

	if played_defense and card_index >= 0:
		var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
		var hand := CardSystem.get_hand(defender)
		assert(card_index < hand.size() and hand[card_index] == CardType.Type.DEFENSE,
			"Defense card index %d is stale or invalid" % card_index)
		CardSystem.play_card(defender, card_index)
		if _board.pawn_nodes.has(defender_pos):
			_board.pawn_nodes[defender_pos].play_defense_anim()
		def_die_sides = DiceRoller.get_die_sides(
			GameManager.get_adjacent_allies(defender_pos, defender))
		def_roll = await _hud.request_roll(def_die_sides)

	TurnManager.on_defense_resolved_with_rolls(played_defense, atk_roll, def_roll, def_die_sides)
	if _tutorial_overlay:
		_tutorial_overlay.on_action_performed("defense_resolved")
