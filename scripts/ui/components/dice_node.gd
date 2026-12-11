# res://scripts/ui/components/dice_node.gd
class_name DiceNode extends Control

## Componente visual que representa un dado con animación
##
## Este nodo dibuja un polígono que representa visualmente un dado de diferentes
## tamaños (d4, d6, d8, d10, d12, d20). Cada tipo tiene:
## - Color distintivo
## - Forma geométrica específica
## - Animación de roll con rotación y escala
##
## Uso típico:
## ```gdscript
## var dice := DiceNode.new()
## dice.setup(6)  # d6
## add_child(dice)
## await dice.play_animation(4)  # Roll resultado 4
## ```

## Número de lados del dado actual
var _sides: int = 6

## Color del dado (varía según el tipo)
var _color: Color = Color(0.30, 0.60, 1.00, 0.90)

## Label que muestra el número resultado
var _number_label: Label

func _init() -> void:
	custom_minimum_size = Vector2(80.0, 80.0)

	# Crear label para el número
	_number_label = Label.new()
	_number_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number_label.add_theme_font_size_override("font_size", 20)
	_number_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_number_label.text = ""
	_number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_number_label)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		# Mantener pivot en el centro para rotaciones suaves
		pivot_offset = size / 2.0

## Configura el dado con el número de lados especificado
##
## Establece el color y forma según el tipo de dado.
## Colores:
## - d4 = Verde
## - d6 = Azul
## - d8 = Púrpura
## - d10 = Naranja
## - d12 = Amarillo (no usado en juego actual)
## - d20 = Amarillo brillante
##
## @param sides: Número de lados (4, 6, 8, 10, 12, 20)
func setup(sides: int) -> void:
	_sides = sides

	# Asignar color según tipo de dado
	match sides:
		4:  _color = Color(0.20, 0.80, 0.40, 0.90)  # Verde - d4
		6:  _color = Color(0.30, 0.60, 1.00, 0.90)  # Azul - d6
		8:  _color = Color(0.70, 0.30, 1.00, 0.90)  # Púrpura - d8
		10: _color = Color(1.00, 0.60, 0.20, 0.90)  # Naranja - d10
		20: _color = Color(1.00, 0.85, 0.10, 0.90)  # Amarillo - d20
		_:  _color = Color(0.30, 0.60, 1.00, 0.90)  # Default azul

	queue_redraw()

## Retorna los vértices del polígono según el tipo de dado
##
## Cada tipo de dado tiene una forma geométrica distintiva:
## - d4: Triángulo
## - d6: Cuadrado (rombo rotado)
## - d8: Rombo
## - d10: Pentágono
## - d20: Hexágono
func _get_vertices() -> PackedVector2Array:
	var center := size / 2.0
	var radius := minf(size.x, size.y) * 0.42
	var verts := PackedVector2Array()

	match _sides:
		4:  # Triángulo (d4)
			var angles_d4: Array[float] = [-90.0, 30.0, 150.0]
			for deg in angles_d4:
				var rad := deg_to_rad(deg)
				verts.append(center + Vector2(cos(rad), sin(rad)) * radius)

		6:  # Cuadrado rotado (d6)
			var angles_d6: Array[float] = [-45.0, 45.0, 135.0, 225.0]
			for deg in angles_d6:
				var rad := deg_to_rad(deg)
				verts.append(center + Vector2(cos(rad), sin(rad)) * radius)

		8:  # Rombo (d8)
			var angles_d8: Array[float] = [-90.0, 0.0, 90.0, 180.0]
			for deg in angles_d8:
				var rad := deg_to_rad(deg)
				verts.append(center + Vector2(cos(rad), sin(rad)) * radius)

		10:  # Pentágono (d10)
			for i in 5:
				var deg := -90.0 + float(i) * 72.0
				var rad := deg_to_rad(deg)
				verts.append(center + Vector2(cos(rad), sin(rad)) * radius)

		20:  # Hexágono (d20)
			for i in 6:
				var deg := -90.0 + float(i) * 60.0
				var rad := deg_to_rad(deg)
				verts.append(center + Vector2(cos(rad), sin(rad)) * radius)

		_:  # Default hexágono
			for i in 6:
				var deg := -90.0 + float(i) * 60.0
				var rad := deg_to_rad(deg)
				verts.append(center + Vector2(cos(rad), sin(rad)) * radius)

	return verts

func _draw() -> void:
	var verts := _get_vertices()
	if verts.size() < 3:
		return

	# Dibujar polígono relleno
	draw_colored_polygon(verts, _color)

	# Dibujar borde blanco
	var outline_color := Color(1.0, 1.0, 1.0, 0.6)
	for i in verts.size():
		draw_line(verts[i], verts[(i + 1) % verts.size()], outline_color, 2.0)

## Clears the displayed result (used when a new roll popup opens)
func clear_result() -> void:
	_number_label.text = ""
	queue_redraw()

## Anima el dado "rodando" y muestra el resultado
##
## Animación en 3 pasos:
## 1. Rotación completa (360°) con "?" mostrado
## 2. Escala hacia arriba (pop)
## 3. Escala elástica de vuelta a normal
##
## @param result: Valor del dado (1 a sides)
func play_animation(result: int) -> void:
	# Fase 1: Preparar animación
	_number_label.text = "?"
	scale = Vector2.ONE
	rotation_degrees = 0.0
	queue_redraw()

	# Fase 2: Rotar 360° (simulando el roll)
	var tween1 := create_tween()
	tween1.tween_property(self, "rotation_degrees", 360.0, 0.55)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween1.finished

	# Fase 3: Mostrar resultado
	rotation_degrees = 0.0
	_number_label.text = str(result)
	queue_redraw()

	# Fase 4: Pop hacia arriba
	var tween2 := create_tween()
	tween2.tween_property(self, "scale", Vector2(1.30, 1.30), 0.12)\
		.set_ease(Tween.EASE_OUT)
	await tween2.finished

	# Fase 5: Bounce elástico de vuelta
	var tween3 := create_tween()
	tween3.tween_property(self, "scale", Vector2(1.0, 1.0), 0.20)\
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await tween3.finished
