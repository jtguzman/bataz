# res://scripts/global/dice_roller.gd
class_name DiceRoller

## Utilidad para rolling de dados y cálculo de dados según mecánica del juego
##
## El sistema de dados de Bataz escala según el número de aliados adyacentes:
## - 0 aliados → 1d4
## - 1 aliado  → 1d6
## - 2 aliados → 1d8
## - 3 aliados → 1d10
## - 4 aliados → 1d12
## - 5+ aliados → 1d20

## Tira un dado con el número de lados especificado
## Retorna un valor entre 1 y sides (inclusive)
static func roll(sides: int) -> int:
	return randi_range(1, sides)

## Calcula el tamaño del dado según el número de aliados adyacentes
## Esta es la mecánica core del combate: más aliados = dados más poderosos
##
## @param adjacent_allies: Número de pawns aliados en celdas adyacentes (0-8 máximo)
## @return: Número de lados del dado (4, 6, 8, 10, 12, o 20)
static func get_die_sides(adjacent_allies: int) -> int:
	match adjacent_allies:
		0: return 4   # Solo, dado más débil
		1: return 6   # Un aliado
		2: return 8   # Dos aliados
		3: return 10  # Tres aliados
		4: return 12  # Cuatro aliados
		_: return 20  # 5+ aliados, dado más poderoso
