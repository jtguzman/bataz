# Tutorial Puzzle System Implementation Plan - MCP Commands

## Overview
Replace the AI opponent system with a 32-puzzle tutorial system in Bataz. All work done through Godot MCP Pro tools with Godot 4.6.1 editor open.

---

## PHASE 0: Preparation & AI Removal (1 day)

### Step 0.1: Verify Existing Systems Work
**Goal**: Baseline check before changes

**MCP Commands**:
```gdscript
# Test hot-seat mode still works
mcp__godot-mcp-pro__open_scene("res://scenes/main.tscn")
mcp__godot-mcp-pro__get_scene_tree()
```

**Manual Testing**: Launch game in hot-seat mode, verify placement and one turn works.

### Step 0.2: Remove AI System
**Goal**: Delete AI files and all references

**MCP Commands**:
```bash
# Check for all AI references first
mcp__godot-mcp-pro__search_in_files("ai_controller", "*.gd")
mcp__godot-mcp-pro__search_in_files("ai_player", "*.gd")
mcp__godot-mcp-pro__search_in_files("VS_AI", "*.gd")
```

**Files to Delete** (use filesystem operations):
- `/home/jtguzman/Documents/games/bataz/scripts/ai/ai_player.gd`
- `/home/jtguzman/Documents/games/bataz/scripts/ai/ai_controller.gd`
- `/home/jtguzman/Documents/games/bataz/scripts/tests/test_ai_discard.gd`
- `/home/jtguzman/Documents/games/bataz/scripts/tests/ai_diagnostic.gd`
- `/home/jtguzman/Documents/games/bataz/scripts/tests/ai_integration_test.gd`
- `/home/jtguzman/Documents/games/bataz/scripts/tests/ai_test.gd`

**Code Changes**:

**1. Remove AI mode from game_config.gd**:
```gdscript
# Remove these lines (lines 7-8, 12-13, 21-26):
# enum GameMode { HOT_SEAT, VS_AI, ONLINE }  → { HOT_SEAT, ONLINE }
# enum AIDifficulty { EASY, MEDIUM, HARD }  → DELETE entire enum
# var ai_difficulty: AIDifficulty = AIDifficulty.MEDIUM  → DELETE
# func setup_vs_ai(difficulty: AIDifficulty) → DELETE entire function
```

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__edit_script(
  path="res://scripts/game/game_config.gd",
  edits=[{
    "start_line": 7,
    "end_line": 8,
    "new_text": "enum GameMode { HOT_SEAT, ONLINE }\n"
  }]
)
```

**2. Remove AI references from main.gd**:
```gdscript
# Remove lines 16-17 (AI controller variable)
# Remove lines 123-129 (AI setup in _ready)
# Remove lines 145-149 (_exit_tree cleanup)
# Remove lines 194-197 (_on_placement_started AI placement)
# Remove lines 620-636 (_do_ai_placement function)
```

**3. Remove AI button from lobby.gd**:
```gdscript
# Remove lines 235-243 (AI button creation and callback)
# Remove lines 373-375 (_on_ai_btn_pressed)
# Remove lines 531-646 (AI difficulty selector)
```

**Risk Areas**: Ensure hot-seat and online modes still work after AI removal.

**Testing Checkpoint**: Launch hot-seat game, verify no errors. Check lobby doesn't show AI button.

---

## PHASE 1: Core Tutorial Infrastructure (5-7 days)

### Step 1.1: Create TutorialPuzzle Resource Class
**Goal**: Define puzzle data structure

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__create_script(
  path="res://scripts/tutorial/tutorial_puzzle.gd",
  template="class"
)
```

**Script Content**:
```gdscript
# res://scripts/tutorial/tutorial_puzzle.gd
class_name TutorialPuzzle extends Resource

enum Tier { BEGINNER, INTERMEDIATE, ADVANCED }
enum Category { MOVEMENT, ATTACK, DEFENSE, TACTICS, STRATEGY }
enum VictoryType { 
	ELIMINATE_ALL, 
	ELIMINATE_TARGET, 
	SURVIVE_TURNS, 
	POSITION_REACHED,
	FORMATION_ACHIEVED,
	ADVANTAGE_GAINED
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
@export var hand_p1: Array[int] = []  # CardType.Type as int
@export var hand_p2: Array[int] = []
@export var movement_points: int = -1  # -1 = normal roll, else fixed
@export var fixed_attack_roll: int = -1  # -1 = normal roll
@export var fixed_defense_roll: int = -1

# Victory condition
@export var victory_type: VictoryType = VictoryType.ELIMINATE_ALL
@export var victory_params: Dictionary = {}
@export var max_turns: int = -1  # -1 for unlimited

# Hints
@export var hints: Array[String] = []
@export var solution_description: String = ""
```

**Testing**: Verify script compiles with no errors.

### Step 1.2: Create PuzzleManager Controller
**Goal**: Load puzzles, validate victory, manage state

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__create_script(
  path="res://scripts/tutorial/puzzle_manager.gd",
  template="node"
)
```

**Key Functions**:
```gdscript
# res://scripts/tutorial/puzzle_manager.gd
extends Node

signal puzzle_started(puzzle: TutorialPuzzle)
signal puzzle_completed(puzzle_id: String, stars: int)
signal puzzle_failed
signal hint_unlocked(hint_text: String)

var current_puzzle: TutorialPuzzle = null
var turn_count: int = 0
var attempt_count: int = 0
var hints_used: int = 0

func load_puzzle(puzzle_id: String) -> void:
	# Load from resources/puzzles/
	var path := "res://resources/puzzles/%s.tres" % puzzle_id
	current_puzzle = load(path) as TutorialPuzzle
	turn_count = 0
	attempt_count = 0
	hints_used = 0
	_initialize_game_state()
	puzzle_started.emit(current_puzzle)

func _initialize_game_state() -> void:
	GameManager.reset()
	GameManager.state = GameManager.State.PLAYING
	GameManager.board_state = current_puzzle.board_state.duplicate()
	_update_pawn_counts()
	
	# Convert int arrays to CardType.Type arrays
	var p1_hand: Array[CardType.Type] = []
	for card_int in current_puzzle.hand_p1:
		p1_hand.append(card_int as CardType.Type)
	var p2_hand: Array[CardType.Type] = []
	for card_int in current_puzzle.hand_p2:
		p2_hand.append(card_int as CardType.Type)
	
	CardSystem.hand_p1 = p1_hand
	CardSystem.hand_p2 = p2_hand
	CardSystem.hand_changed.emit(1, p1_hand.duplicate())
	CardSystem.hand_changed.emit(2, p2_hand.duplicate())
	
	TurnManager.current_player = current_puzzle.current_player
	TurnManager.phase = TurnManager.Phase.PLAY_CARD
	
	if current_puzzle.movement_points >= 0:
		TurnManager.movement_points = current_puzzle.movement_points

func _update_pawn_counts() -> void:
	GameManager.pawn_count = [0, 0, 0]
	for pos in GameManager.board_state:
		var team: int = GameManager.board_state[pos]
		GameManager.pawn_count[team] += 1

func check_victory() -> bool:
	match current_puzzle.victory_type:
		TutorialPuzzle.VictoryType.ELIMINATE_ALL:
			var enemy := 2 if current_puzzle.current_player == 1 else 1
			return GameManager.pawn_count[enemy] == 0
		
		TutorialPuzzle.VictoryType.POSITION_REACHED:
			var target: Vector2i = current_puzzle.victory_params.get("target_pos", Vector2i(-1, -1))
			var player: int = current_puzzle.victory_params.get("player", 1)
			return GameManager.get_team_at(target) == player
		
		TutorialPuzzle.VictoryType.SURVIVE_TURNS:
			var player: int = current_puzzle.victory_params.get("player", 1)
			var min_pawns: int = current_puzzle.victory_params.get("min_pawns", 1)
			return turn_count >= current_puzzle.max_turns and GameManager.pawn_count[player] >= min_pawns
		
	return false

func on_turn_ended() -> void:
	turn_count += 1
	if current_puzzle.max_turns > 0 and turn_count >= current_puzzle.max_turns:
		if not check_victory():
			puzzle_failed.emit()
			attempt_count += 1
			_unlock_hint_if_eligible()

func request_hint() -> String:
	if hints_used >= current_puzzle.hints.size():
		return "No more hints available."
	var hint := current_puzzle.hints[hints_used]
	hints_used += 1
	hint_unlocked.emit(hint)
	return hint

func _unlock_hint_if_eligible() -> void:
	if attempt_count >= hints_used + 1 and hints_used < current_puzzle.hints.size():
		var hint := current_puzzle.hints[hints_used]
		hints_used += 1
		hint_unlocked.emit(hint)

func restart_puzzle() -> void:
	attempt_count += 1
	_initialize_game_state()
	puzzle_started.emit(current_puzzle)

func calculate_stars() -> int:
	if not check_victory():
		return 0
	var stars := 1
	if current_puzzle.max_turns > 0 and turn_count <= current_puzzle.max_turns:
		stars = 2
	if hints_used == 0 and turn_count <= current_puzzle.max_turns * 0.75:
		stars = 3
	return stars
```

**Testing**: Verify PuzzleManager compiles.

### Step 1.3: Add State Loading Methods to Core Systems
**Goal**: Allow puzzle system to inject board states

**1. GameManager.gd - Add load_custom_state()**:
```gdscript
# Add at end of game_manager.gd (after line 167)
func load_custom_state(custom_board: Dictionary, p1_pawns: int, p2_pawns: int) -> void:
	board_state = custom_board.duplicate()
	pawn_count = [0, p1_pawns, p2_pawns]
	state = State.PLAYING
```

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__edit_script(
  path="res://scripts/game/game_manager.gd",
  edits=[{
    "start_line": 167,
    "end_line": 167,
    "new_text": "\nfunc load_custom_state(custom_board: Dictionary, p1_pawns: int, p2_pawns: int) -> void:\n\tboard_state = custom_board.duplicate()\n\tpawn_count = [0, p1_pawns, p2_pawns]\n\tstate = State.PLAYING\n"
  }]
)
```

**2. TurnManager.gd - Add set_phase_direct()**:
```gdscript
# Add at end of turn_manager.gd (after line 128)
func set_phase_direct(new_phase: Phase) -> void:
	phase = new_phase
	phase_changed.emit(phase)
```

**3. CardSystem.gd - Add set_hands_direct()**:
```gdscript
# Add at end of card_system.gd (after line 108)
func set_hands_direct(p1: Array[CardType.Type], p2: Array[CardType.Type]) -> void:
	hand_p1 = p1.duplicate()
	hand_p2 = p2.duplicate()
	hand_changed.emit(1, hand_p1.duplicate())
	hand_changed.emit(2, hand_p2.duplicate())
```

**Testing**: Compile all scripts, verify no errors.

### Step 1.4: Update main.gd for Tutorial Mode
**Goal**: Branch game logic to support puzzle mode

**Key Changes**:
```gdscript
# Add at top of main.gd (after line 13)
var _tutorial_mode: bool = false
var _puzzle_manager: Node = null

# In _ready(), after tutorial overlay setup (line 140):
if GameConfig.game_mode == GameConfig.GameMode.TUTORIAL:
	_tutorial_mode = true
	var pm_script := load("res://scripts/tutorial/puzzle_manager.gd")
	_puzzle_manager = pm_script.new()
	add_child(_puzzle_manager)
	_puzzle_manager.puzzle_completed.connect(_on_puzzle_completed)
	_puzzle_manager.puzzle_failed.connect(_on_puzzle_failed)
	# Load puzzle from GameConfig.current_puzzle_id
	_puzzle_manager.load_puzzle(GameConfig.current_puzzle_id)
	return  # Skip normal placement

# In _on_phase_changed(), check victory after each phase:
if _tutorial_mode and TurnManager.phase == TurnManager.Phase.END:
	if _puzzle_manager.check_victory():
		var stars := _puzzle_manager.calculate_stars()
		_on_puzzle_completed(stars)
```

**Dependencies**: Requires GameConfig.GameMode.TUTORIAL enum and current_puzzle_id variable.

**Risk Areas**: Don't break hot-seat/online flows. Use early returns for tutorial mode.

---

## PHASE 2: First 3 Beginner Puzzles (3-4 days)

### Step 2.1: Add Tutorial Mode to GameConfig
**Goal**: Support new game mode

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__edit_script(
  path="res://scripts/game/game_config.gd",
  edits=[{
    "start_line": 7,
    "end_line": 7,
    "new_text": "enum GameMode { HOT_SEAT, ONLINE, TUTORIAL }\n"
  }, {
    "start_line": 10,
    "end_line": 10,
    "new_text": "var current_puzzle_id: String = \"\"\n"
  }]
)
```

Add setup function:
```gdscript
func setup_tutorial(puzzle_id: String) -> void:
	game_mode = GameMode.TUTORIAL
	current_puzzle_id = puzzle_id
	player1_type = PlayerType.HUMAN
	player2_type = PlayerType.HUMAN  # No AI
```

### Step 2.2: Create Puzzle Resource Files
**Goal**: Define puzzles 1-3 as .tres files

**Directory Setup** (via bash):
```bash
mkdir -p /home/jtguzman/Documents/games/bataz/resources/puzzles
```

**Puzzle 1: "First Steps"**:
```gdscript
# Create via execute_editor_script
mcp__godot-mcp-pro__execute_editor_script(
  script="""
var puzzle := TutorialPuzzle.new()
puzzle.id = "beginner_01"
puzzle.tier = TutorialPuzzle.Tier.BEGINNER
puzzle.category = TutorialPuzzle.Category.MOVEMENT
puzzle.title = "First Steps"
puzzle.objective = "Move your pawn one space forward"
puzzle.learning_goal = "Learn basic king-like movement"

puzzle.board_state = {Vector2i(2, 5): 1}
puzzle.current_player = 1
puzzle.hand_p1 = [CardType.Type.MOVEMENT]
puzzle.hand_p2 = []
puzzle.movement_points = 1

puzzle.victory_type = TutorialPuzzle.VictoryType.POSITION_REACHED
puzzle.victory_params = {"target_pos": Vector2i(3, 4), "player": 1}
puzzle.max_turns = 1

puzzle.hints = [
	"Click your pawn to select it",
	"Then click an adjacent empty cell",
	"Pawns move like a chess king - one cell in any direction"
]

ResourceSaver.save(puzzle, "res://resources/puzzles/beginner_01.tres")
print("Created beginner_01.tres")
"""
)
```

**Puzzle 2: "Two Steps Forward"**:
```gdscript
puzzle.id = "beginner_02"
puzzle.title = "Two Steps Forward"
puzzle.objective = "Move your pawn to the marked cell in two moves"
puzzle.board_state = {Vector2i(2, 5): 1}
puzzle.movement_points = 2
puzzle.victory_params = {"target_pos": Vector2i(2, 3), "player": 1}
puzzle.hints = [
	"You have 2 movement points",
	"Click your pawn, move once, then move it again",
	"You can move the same pawn multiple times per turn"
]
```

**Puzzle 3: "The Hunt Begins"**:
```gdscript
puzzle.id = "beginner_03"
puzzle.category = TutorialPuzzle.Category.ATTACK
puzzle.title = "The Hunt Begins"
puzzle.objective = "Attack the enemy pawn"
puzzle.board_state = {Vector2i(2, 4): 1, Vector2i(3, 3): 2}
puzzle.hand_p1 = [CardType.Type.ATTACK]
puzzle.victory_type = TutorialPuzzle.VictoryType.ELIMINATE_ALL
puzzle.fixed_attack_roll = 4  # Auto-win
puzzle.hints = [
	"Play the Attack card from your hand",
	"Your pawn must be next to an enemy to attack",
	"Click your pawn, then click the enemy"
]
```

**Testing**: Load each puzzle in PuzzleManager, verify board state appears correctly.

### Step 2.3: Build Basic Puzzle UI
**Goal**: Show objective, hints, restart button

**Create Scene**:
```gdscript
mcp__godot-mcp-pro__create_scene(
  path="res://scenes/ui/puzzle_ui.tscn",
  root_type="CanvasLayer"
)
```

**Add Nodes**:
```gdscript
mcp__godot-mcp-pro__open_scene("res://scenes/ui/puzzle_ui.tscn")

# Add objective panel (top-left)
mcp__godot-mcp-pro__add_node(
  parent_path=".",
  node_type="PanelContainer",
  node_name="ObjectivePanel"
)
mcp__godot-mcp-pro__batch_set_property(
  node_path="ObjectivePanel",
  properties={
    "position": Vector2(20, 20),
    "custom_minimum_size": Vector2(400, 120)
  }
)

# Add VBox inside panel
mcp__godot-mcp-pro__add_node(
  parent_path="ObjectivePanel",
  node_type="VBoxContainer",
  node_name="VBox"
)

# Add title label
mcp__godot-mcp-pro__add_node(
  parent_path="ObjectivePanel/VBox",
  node_type="Label",
  node_name="TitleLabel"
)
mcp__godot-mcp-pro__update_property(
  node_path="ObjectivePanel/VBox/TitleLabel",
  property="text",
  value="Puzzle: First Steps"
)

# Add objective label
mcp__godot-mcp-pro__add_node(
  parent_path="ObjectivePanel/VBox",
  node_type="Label",
  node_name="ObjectiveLabel"
)

# Add hint button
mcp__godot-mcp-pro__add_node(
  parent_path="ObjectivePanel/VBox",
  node_type="Button",
  node_name="HintButton"
)
mcp__godot-mcp-pro__update_property(
  node_path="ObjectivePanel/VBox/HintButton",
  property="text",
  value="Show Hint"
)

# Add restart button (top-right)
mcp__godot-mcp-pro__add_node(
  parent_path=".",
  node_type="Button",
  node_name="RestartButton"
)
mcp__godot-mcp-pro__batch_set_property(
  node_path="RestartButton",
  properties={
    "position": Vector2(1050, 20),
    "text": "Restart Puzzle"
  }
)

mcp__godot-mcp-pro__save_scene()
```

**Attach Script**:
```gdscript
mcp__godot-mcp-pro__create_script(
  path="res://scripts/tutorial/puzzle_ui.gd",
  template="canvas_layer"
)

mcp__godot-mcp-pro__attach_script(
  scene_path="res://scenes/ui/puzzle_ui.tscn",
  node_path=".",
  script_path="res://scripts/tutorial/puzzle_ui.gd"
)
```

**Script Content**:
```gdscript
# res://scripts/tutorial/puzzle_ui.gd
extends CanvasLayer

signal hint_requested
signal restart_requested

@onready var title_label: Label = $ObjectivePanel/VBox/TitleLabel
@onready var objective_label: Label = $ObjectivePanel/VBox/ObjectiveLabel
@onready var hint_button: Button = $ObjectivePanel/VBox/HintButton
@onready var restart_button: Button = $RestartButton

func _ready() -> void:
	hint_button.pressed.connect(_on_hint_pressed)
	restart_button.pressed.connect(_on_restart_pressed)

func set_puzzle(puzzle: TutorialPuzzle) -> void:
	title_label.text = "Puzzle: %s" % puzzle.title
	objective_label.text = puzzle.objective

func show_hint(hint_text: String) -> void:
	# Show hint in a popup or label
	var popup := AcceptDialog.new()
	popup.dialog_text = hint_text
	popup.title = "Hint"
	add_child(popup)
	popup.popup_centered()

func _on_hint_pressed() -> void:
	hint_requested.emit()

func _on_restart_pressed() -> void:
	restart_requested.emit()
```

**Testing**: Open puzzle UI scene, verify layout looks correct.

### Step 2.4: Integrate Puzzle UI with Main Scene
**Goal**: Show puzzle UI in tutorial mode

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__open_scene("res://scenes/main.tscn")

mcp__godot-mcp-pro__add_scene_instance(
  parent_path=".",
  scene_path="res://scenes/ui/puzzle_ui.tscn",
  instance_name="PuzzleUI"
)

mcp__godot-mcp-pro__update_property(
  node_path="PuzzleUI",
  property="visible",
  value=false
)

mcp__godot-mcp-pro__save_scene()
```

**Update main.gd**:
```gdscript
# Add reference to puzzle UI
@onready var puzzle_ui = $PuzzleUI

# In _ready(), after puzzle_manager setup:
if _tutorial_mode:
	puzzle_ui.visible = true
	puzzle_ui.set_puzzle(_puzzle_manager.current_puzzle)
	puzzle_ui.hint_requested.connect(_on_hint_requested)
	puzzle_ui.restart_requested.connect(_on_restart_requested)
	_puzzle_manager.hint_unlocked.connect(puzzle_ui.show_hint)

func _on_hint_requested() -> void:
	var hint := _puzzle_manager.request_hint()
	puzzle_ui.show_hint(hint)

func _on_restart_requested() -> void:
	_puzzle_manager.restart_puzzle()
	board.render_board(_puzzle_manager.current_puzzle.board_state)
```

**Testing**: Launch puzzle mode, verify UI shows, hint/restart buttons work.

---

## PHASE 3: Complete Beginner Tier (5-6 days)

### Step 3.1: Create Puzzles 4-12
**Goal**: Implement remaining beginner puzzles

**Use Batch Script**:
```gdscript
mcp__godot-mcp-pro__execute_editor_script(
  script="""
var puzzles := [
  # Puzzle 4: Safety in Numbers
  {
    "id": "beginner_04",
    "title": "Safety in Numbers",
    "board": {Vector2i(2,4): 1, Vector2i(3,4): 1, Vector2i(3,5): 1, Vector2i(4,4): 2},
    "hand_p1": [CardType.Type.ATTACK],
    "objective": "Attack with 2 adjacent allies for 1d8",
    "hints": ["The pawn at (3,4) has two allies", "More allies = bigger die"]
  },
  # Puzzle 5-12 definitions...
]

for data in puzzles:
  var puzzle := TutorialPuzzle.new()
  puzzle.id = data["id"]
  puzzle.title = data["title"]
  puzzle.board_state = data["board"]
  puzzle.hand_p1 = data["hand_p1"]
  puzzle.objective = data["objective"]
  puzzle.hints = data["hints"]
  # Set other fields...
  ResourceSaver.save(puzzle, "res://resources/puzzles/%s.tres" % puzzle.id)
  print("Created %s.tres" % puzzle.id)
"""
)
```

**Testing**: Load each puzzle, verify board setup and victory conditions.

### Step 3.2: Add Turn Counter to Puzzle UI
**Goal**: Show turn limit progress

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__open_scene("res://scenes/ui/puzzle_ui.tscn")

mcp__godot-mcp-pro__add_node(
  parent_path="ObjectivePanel/VBox",
  node_type="Label",
  node_name="TurnLabel"
)

mcp__godot-mcp-pro__save_scene()
```

**Update puzzle_ui.gd**:
```gdscript
@onready var turn_label: Label = $ObjectivePanel/VBox/TurnLabel

func update_turn_count(current: int, max_turns: int) -> void:
	if max_turns > 0:
		turn_label.text = "Turn: %d / %d" % [current, max_turns]
		turn_label.visible = true
	else:
		turn_label.visible = false
```

### Step 3.3: Implement Progress Saving
**Goal**: Remember completed puzzles

**Create Progress Manager**:
```gdscript
mcp__godot-mcp-pro__create_script(
  path="res://scripts/tutorial/puzzle_progress.gd",
  template="node"
)
```

**Script Content**:
```gdscript
# res://scripts/tutorial/puzzle_progress.gd
extends Node

const SAVE_PATH := "user://tutorial_progress.save"

var completed_puzzles: Dictionary = {}  # puzzle_id -> {stars: int, attempts: int}

func _ready() -> void:
	load_progress()

func save_progress() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(completed_puzzles)
		file.close()

func load_progress() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			completed_puzzles = file.get_var()
			file.close()

func mark_completed(puzzle_id: String, stars: int) -> void:
	if not completed_puzzles.has(puzzle_id):
		completed_puzzles[puzzle_id] = {"stars": stars, "attempts": 1}
	else:
		completed_puzzles[puzzle_id]["stars"] = max(stars, completed_puzzles[puzzle_id]["stars"])
		completed_puzzles[puzzle_id]["attempts"] += 1
	save_progress()

func is_puzzle_unlocked(puzzle_id: String) -> bool:
	# Linear unlock: puzzle N unlocked if N-1 completed
	var puzzle_num := int(puzzle_id.split("_")[1])
	if puzzle_num <= 1:
		return true
	var prev_id := "%s_%02d" % [puzzle_id.split("_")[0], puzzle_num - 1]
	return completed_puzzles.has(prev_id)

func get_stars(puzzle_id: String) -> int:
	return completed_puzzles.get(puzzle_id, {}).get("stars", 0)
```

**Add as Autoload**:
```gdscript
mcp__godot-mcp-pro__set_project_setting(
  setting="autoload/PuzzleProgress",
  value="*res://scripts/tutorial/puzzle_progress.gd"
)
```

**Testing**: Complete puzzle 1, restart game, verify progress persists.

---

## PHASE 4: Intermediate & Advanced Tiers (8-10 days)

### Step 4.1: Create Puzzles 13-32
**Goal**: Implement all remaining puzzles

**Process**: Similar to Phase 3 Step 3.1, but with more complex victory conditions.

**Example Complex Puzzle (13 - Fork Attack)**:
```gdscript
puzzle.id = "intermediate_13"
puzzle.tier = TutorialPuzzle.Tier.INTERMEDIATE
puzzle.title = "Fork Attack"
puzzle.board_state = {
	Vector2i(2,4): 1, Vector2i(3,5): 1,
	Vector2i(3,3): 2, Vector2i(4,4): 2
}
puzzle.hand_p1 = [CardType.Type.MOVEMENT, CardType.Type.ATTACK, CardType.Type.ATTACK]
puzzle.victory_type = TutorialPuzzle.VictoryType.ELIMINATE_ALL
puzzle.max_turns = 2
puzzle.hints = [
	"Position your pawn to threaten both enemies",
	"Move to (3,4) to be adjacent to both",
	"Attack twice over 2 turns"
]
```

**Batch Creation via Editor Script**:
```gdscript
mcp__godot-mcp-pro__execute_editor_script(
  script="""
# Load puzzle definitions from array
var intermediate_puzzles := [ /* 12 puzzle dicts */ ]
var advanced_puzzles := [ /* 8 puzzle dicts */ ]

for data in intermediate_puzzles + advanced_puzzles:
  var puzzle := TutorialPuzzle.new()
  # Populate from data dict...
  ResourceSaver.save(puzzle, "res://resources/puzzles/%s.tres" % puzzle.id)
"""
)
```

### Step 4.2: Implement Star Rating System
**Goal**: Visual feedback for performance

**Update puzzle_ui.gd**:
```gdscript
func show_victory_screen(stars: int, puzzle_title: String) -> void:
	var victory_panel := PanelContainer.new()
	# Build UI showing stars earned
	var star_label := Label.new()
	star_label.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	victory_panel.add_child(star_label)
	add_child(victory_panel)
	victory_panel.popup_centered()
```

### Step 4.3: Add Tier Selection UI
**Goal**: Menu to choose puzzle tier and specific puzzle

**Create Scene**:
```gdscript
mcp__godot-mcp-pro__create_scene(
  path="res://scenes/ui/puzzle_select.tscn",
  root_type="Control"
)
```

**Structure**:
- VBoxContainer with 3 buttons (Beginner, Intermediate, Advanced)
- Each opens sub-menu with puzzle grid (12 or 8 buttons)
- Buttons show lock icon if not unlocked
- Completed puzzles show star rating

**Script**:
```gdscript
# res://scripts/tutorial/puzzle_select_ui.gd
extends Control

signal puzzle_selected(puzzle_id: String)

func _ready() -> void:
	_build_tier_selection()

func _build_tier_selection() -> void:
	# Create tier buttons
	for tier in ["Beginner", "Intermediate", "Advanced"]:
		var btn := Button.new()
		btn.text = tier
		btn.pressed.connect(_show_puzzle_grid.bind(tier.to_lower()))
		$VBox.add_child(btn)

func _show_puzzle_grid(tier: String) -> void:
	# Show grid of puzzles for this tier
	var grid := GridContainer.new()
	grid.columns = 4
	var count := 12 if tier != "advanced" else 8
	for i in range(1, count + 1):
		var puzzle_id := "%s_%02d" % [tier, i]
		var btn := Button.new()
		btn.text = str(i)
		if not PuzzleProgress.is_puzzle_unlocked(puzzle_id):
			btn.disabled = true
			btn.text += " 🔒"
		else:
			var stars := PuzzleProgress.get_stars(puzzle_id)
			if stars > 0:
				btn.text += " " + "★".repeat(stars)
		btn.pressed.connect(_on_puzzle_selected.bind(puzzle_id))
		grid.add_child(btn)
	# Show grid...

func _on_puzzle_selected(puzzle_id: String) -> void:
	puzzle_selected.emit(puzzle_id)
```

### Step 4.4: Create Tutorial Entry Point in Lobby
**Goal**: Replace AI button with Tutorial button

**MCP Command**:
```gdscript
mcp__godot-mcp-pro__open_scene("res://scenes/ui/lobby.tscn")

# Find where AI button was (if not yet removed)
mcp__godot-mcp-pro__get_scene_tree()

# Add tutorial button after local button
# This requires editing lobby.gd to add tutorial button creation
```

**Update lobby.gd**:
```gdscript
# Add after local_btn (around line 234):
var tutorial_btn := Button.new()
tutorial_btn.text = "Tutorial Puzzles"
tutorial_btn.custom_minimum_size = Vector2(320, 64)
tutorial_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
tutorial_btn.add_theme_font_size_override("font_size", 20)
tutorial_btn.pressed.connect(_on_tutorial_btn_pressed)
center.add_child(tutorial_btn)
_main_buttons.append(tutorial_btn)

# Add handler:
func _on_tutorial_btn_pressed() -> void:
	var select_script := load("res://scripts/tutorial/puzzle_select_ui.gd")
	var select_ui: Control = select_script.new()
	select_ui.puzzle_selected.connect(_on_puzzle_chosen)
	add_child(select_ui)

func _on_puzzle_chosen(puzzle_id: String) -> void:
	GameConfig.setup_tutorial(puzzle_id)
	_active = false
	await _stop_music()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
```

**Testing**: Launch game, click Tutorial button, verify puzzle select UI appears.

---

## PHASE 5: Integration & Polish (4-5 days)

### Step 5.1: Add Victory Celebration Animations
**Goal**: Visual feedback on puzzle completion

**Update PuzzleUI**:
```gdscript
func show_victory_celebration(stars: int) -> void:
	var celebration := Control.new()
	celebration.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(celebration)
	
	# Particle effects, screen flash, etc.
	var label := Label.new()
	label.text = "PUZZLE COMPLETE!"
	label.add_theme_font_size_override("font_size", 64)
	label.position = Vector2(400, 200)
	celebration.add_child(label)
	
	# Animate in
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.5).from(0.0)
```

### Step 5.2: Implement Achievements System
**Goal**: Track player milestones

**Create Achievement Manager**:
```gdscript
mcp__godot-mcp-pro__create_script(
  path="res://scripts/tutorial/achievement_manager.gd",
  template="node"
)
```

**Achievements**:
- "First Blood" - Complete puzzle 1
- "Perfect Beginner" - 3-star all beginner puzzles
- "No Hints Needed" - Complete 5 puzzles without hints
- "Comeback Expert" - Complete Puzzle 26 (Comeback King)
- "Grand Master" - Complete all 32 puzzles with 3 stars

### Step 5.3: Add Hint Visualization
**Goal**: Visual callouts for hints

**Update PuzzleUI**:
```gdscript
func show_hint_with_highlight(hint_text: String, highlight_cells: Array[Vector2i] = []) -> void:
	show_hint(hint_text)
	# Emit signal to main.gd to highlight board cells
	if not highlight_cells.is_empty():
		get_tree().root.get_node("Main/Board").highlight_cells(highlight_cells)
```

### Step 5.4: Playtesting & Balance
**Goal**: Verify all puzzles are solvable and properly scoped

**Testing Checklist**:
- [ ] Each puzzle has clear objective
- [ ] Victory conditions trigger correctly
- [ ] Turn limits are achievable
- [ ] Hints are helpful but not solutions
- [ ] Star ratings feel fair
- [ ] Progression feels smooth (no difficulty spikes)

### Step 5.5: Final Integration Testing
**Goal**: Ensure all game modes work

**Test Matrix**:
- [x] Hot-seat mode (unchanged)
- [x] Online mode (unchanged)
- [x] Tutorial mode (new)
- [x] Tutorial → Hot-seat transition
- [x] Progress persistence
- [x] All 32 puzzles loadable

---

## PHASE 6: Documentation & Final Polish (1-2 days)

### Step 6.1: Update Documentation
**Goal**: Document new tutorial system

**Update Files**:
- `/docs/architecture.md` - Add tutorial system section
- `/docs/progress.md` - Mark AI removal and tutorial implementation complete
- `/README.md` - Update game modes list

### Step 6.2: Remove Old Tutorial System
**Goal**: Delete obsolete tutorial_manager.gd

**MCP Command**:
```bash
# Verify no references to old TutorialManager.should_show_tutorial_on_start()
mcp__godot-mcp-pro__search_in_files("TutorialManager", "*.gd")

# If clear, delete:
# - /scripts/tutorial/tutorial_manager.gd
# - /scripts/tutorial/tutorial_overlay.gd (if not reused)
```

### Step 6.3: Final Code Cleanup
**Goal**: Remove dead code, add comments

**Run Simplify Skill**:
```gdscript
# Review all modified files for:
# - Unused variables
# - Dead code paths
# - Missing documentation
```

---

## Summary Timeline

| Phase | Duration | Deliverable |
|-------|----------|-------------|
| 0: AI Removal | 1 day | AI system removed, hot-seat/online verified |
| 1: Core Infrastructure | 5-7 days | TutorialPuzzle, PuzzleManager, core integrations |
| 2: First 3 Puzzles | 3-4 days | Puzzles 1-3 playable, basic UI |
| 3: Beginner Tier | 5-6 days | All 12 beginner puzzles, progress saving |
| 4: All Tiers | 8-10 days | 32 puzzles, tier selection, lobby integration |
| 5: Polish | 4-5 days | Animations, achievements, final testing |
| 6: Documentation | 1-2 days | Docs updated, old code removed |
| **Total** | **27-35 days** | Complete tutorial system |

---

## Risk Mitigation

**Risk**: Breaking hot-seat/online modes during integration
**Mitigation**: Test after each phase, use early returns for tutorial-specific code

**Risk**: Puzzle balance issues (too hard/easy)
**Mitigation**: Playtesting phase 5.4, iterate on turn limits and hints

**Risk**: Performance issues with 32 puzzle resources
**Mitigation**: Lazy load puzzles on demand, don't load all at startup

**Risk**: Save file corruption
**Mitigation**: Use Godot's built-in serialization, validate before save/load

---

## Critical Files for Implementation

The following files are most critical for implementing this plan:

- /home/jtguzman/Documents/games/bataz/scripts/tutorial/puzzle_manager.gd
- /home/jtguzman/Documents/games/bataz/scripts/tutorial/tutorial_puzzle.gd
- /home/jtguzman/Documents/games/bataz/scripts/game/main.gd
- /home/jtguzman/Documents/games/bataz/scripts/ui/lobby.gd
- /home/jtguzman/Documents/games/bataz/scripts/game/game_config.gd
