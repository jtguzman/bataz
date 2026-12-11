# res://scripts/ui/components/history_panel.gd
class_name HistoryPanel extends PanelContainer

## Panel de historial (columna derecha superior) que muestra el log de acciones
##
## Características:
## - Muestra historial de cartas jugadas y resultados
## - Auto-scroll al final cuando se añaden entradas
## - Soporte para modo hot-seat y online
## - Tracking de historia pendiente (se completa al final del turno)
##
## Uso:
## ```gdscript
## var history := HistoryPanel.new()
## history.position = Vector2(910, 0)
## history.size = Vector2(242, 480)
## add_child(history)
## history.add_event("Player 1 played Movement card")
## history.start_turn_entry(1, CardType.Type.MOVEMENT)
## history.add_detail("Rolled 3 pts")
## history.finish_turn_entry()
## ```

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Referencias a nodos de la escena (editables en Inspector)
@onready var _scroll: ScrollContainer = $VBox/ScrollContainer
@onready var _list: VBoxContainer = $VBox/ScrollContainer/List

## Historial pendiente (se acumula durante el turno y se escribe al final)
var _pending_player: int = 0
var _pending_card: int = -1
var _pending_detail: String = ""
var _has_pending: bool = false

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

## Añade un evento instantáneo (usado en modo online)
##
## Añade inmediatamente una entrada al historial sin tracking pendiente.
## Usado para eventos del servidor en modo multijugador.
##
## @param text: Texto del evento
func add_event(text: String) -> void:
	_list.add_child(HSeparator.new())
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(lbl)
	_scroll_to_bottom()

## Inicia una entrada de historial pendiente (hot-seat)
##
## La entrada se acumula durante el turno y se escribe al llamar finish_turn_entry().
##
## @param player: Jugador que juega la carta (1 o 2)
## @param card_type: Tipo de carta (CardType.Type.MOVEMENT, ATTACK, DEFENSE)
func start_turn_entry(player: int, card_type: int) -> void:
	_pending_player = player
	_pending_card = card_type
	_pending_detail = ""
	_has_pending = true

## Añade detalle a la entrada pendiente
##
## Se concatena al detalle existente. Llamar múltiples veces acumula información.
##
## @param detail: Texto adicional (ej: "Rolled 4 pts", "1d6=5 → Hit!")
func add_detail(detail: String) -> void:
	if _has_pending:
		_pending_detail = detail

## Marca que el jugador pasó su turno descartando cartas
##
## @param player: Jugador que pasó
## @param discard_count: Número de cartas descartadas
func mark_discard_pass(player: int, discard_count: int) -> void:
	_pending_player = player
	_pending_card = -1
	_pending_detail = "  Passed (discarded %d)" % discard_count
	_has_pending = true

## Finaliza y escribe la entrada pendiente al historial
func finish_turn_entry() -> void:
	if not _has_pending:
		return

	_list.add_child(HSeparator.new())

	var card_name: String
	match _pending_card:
		CardType.Type.MOVEMENT: card_name = "Movement"
		CardType.Type.ATTACK:   card_name = "Attack"
		CardType.Type.DEFENSE:  card_name = "Defense"
		_:                      card_name = "Passed"

	var lbl := Label.new()
	lbl.text = "P%d -- %s\n%s" % [_pending_player, card_name, _pending_detail]
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(lbl)

	_has_pending = false
	_pending_player = 0
	_pending_card = -1
	_pending_detail = ""

	_scroll_to_bottom()

## Limpia todo el historial
func clear() -> void:
	for child in _list.get_children():
		child.queue_free()
	_has_pending = false
	_pending_player = 0
	_pending_card = -1
	_pending_detail = ""

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Auto-scroll al final del historial
func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
