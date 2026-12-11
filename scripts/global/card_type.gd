# res://scripts/global/card_type.gd
class_name CardType

## Tipos de cartas disponibles en el juego Bataz
##
## Esta clase define los tres tipos de cartas que componen el deck de 30 cartas:
## - MOVEMENT: Permite mover pawns (roll 1d4 para puntos de movimiento)
## - ATTACK: Inicia un ataque contra un pawn enemigo adyacente
## - DEFENSE: Carta reactiva que se juega durante un ataque enemigo
##
## El deck contiene 10 cartas de cada tipo (10 MOV + 10 ATK + 10 DEF = 30 total)

enum Type {
	MOVEMENT,   ## Carta de movimiento — roll 1d4, distribuye puntos entre tus pawns
	ATTACK,     ## Carta de ataque — declara atacante y objetivo, tira dado según aliados
	DEFENSE     ## Carta de defensa — reactiva, responde a un ataque enemigo
}
