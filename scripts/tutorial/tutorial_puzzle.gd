# res://scripts/tutorial/tutorial_puzzle.gd
class_name TutorialPuzzle extends Resource

## Defines a single tutorial puzzle with board state, victory conditions, and hints

enum Tier { BEGINNER, INTERMEDIATE, ADVANCED }
enum Category { MOVEMENT, ATTACK, DEFENSE, TACTICS, STRATEGY }
enum VictoryType {
	ELIMINATE_ALL,         # Eliminate all enemy pawns
	ELIMINATE_TARGET,      # Eliminate specific pawn(s)
	SURVIVE_TURNS,         # Survive N turns without losing pawns
	POSITION_REACHED,      # Move pawn to target cell
	FORMATION_ACHIEVED,    # Create specific adjacency pattern
	ADVANTAGE_GAINED       # Achieve net pawn differential
}

@export var id: String = ""
@export var tier: Tier = Tier.BEGINNER
@export var category: Category = Category.MOVEMENT
@export var title: String = ""
@export var objective: String = ""
@export var learning_goal: String = ""

# Board setup
@export var board_state: Dictionary = {}  # Vector2i -> int (team)
@export var current_player: int = 1
@export var hand_p1: Array[int] = []  # CardType.Type as int (0=MOV, 1=ATK, 2=DEF)
@export var hand_p2: Array[int] = []
@export var movement_points: int = -1  # -1 = normal roll, else fixed
@export var fixed_attack_roll: int = -1  # -1 = normal roll
@export var fixed_defense_roll: int = -1

# Victory condition
@export var victory_type: VictoryType = VictoryType.ELIMINATE_ALL
@export var victory_params: Dictionary = {}  # Additional params for victory condition
@export var max_turns: int = -1  # -1 for unlimited

# Hints (progressive reveal)
@export var hints: Array[String] = []
@export var solution_description: String = ""
