# Bug Fix: Puzzle Entry Error

**Date**: April 9, 2026  
**Issue**: Runtime error when entering first puzzle  
**Status**: FIXED

## Errors Found

### 1. puzzle_ui.gd - Syntax Error (Line 16)
**Problem**: Invalid syntax `@ontml:parameter name="back_button: Button = $BackButton"`
- Typo in annotation
- All @onready declarations would fail since UI is built dynamically

**Fix**: Removed all @onready declarations and converted to regular variables:
```gdscript
var objective_panel: PanelContainer
var title_label: Label
var objective_label: Label
var turn_label: Label
var hint_button: Button
var restart_button: Button
var back_button: Button
```

**Files Modified**: `scripts/tutorial/puzzle_ui.gd`

### 2. board.gd - Missing render_board() Method
**Problem**: main.gd calls `board.render_board(Dictionary)` but method didn't exist
- Board only had `_on_game_started()` which reads from GameManager.board_state
- No way to render from a custom board dictionary

**Fix**: Added render_board() method to board.gd:
```gdscript
## Render board from a custom board state dictionary (used by tutorial puzzles)
func render_board(board_state: Dictionary) -> void:
	# Clear existing pawns
	for pawn in pawn_nodes.values():
		pawn.queue_free()
	pawn_nodes.clear()
	# Spawn pawns from provided board state
	for pos in board_state:
		var team: int = board_state[pos]
		_spawn_pawn(pos, team)
	queue_redraw()
```

**Files Modified**: `scripts/board/board.gd`

## Verification Checklist

### System Integration ✓
- [x] PuzzleProgress autoload registered in project.godot
- [x] GameConfig.GameMode.TUTORIAL enum exists
- [x] GameConfig.setup_tutorial() function exists
- [x] All 12 beginner puzzle .tres files exist
- [x] lobby.gd connects puzzle_selected signal
- [x] main.gd has tutorial mode branch

### Code Flow ✓
```
User clicks "Tutorial Puzzles"
  → puzzle_select_ui is created
  → User clicks puzzle button
  → puzzle_selected signal emitted
  → lobby calls GameConfig.setup_tutorial(puzzle_id)
  → Scene changes to main.tscn
  → main._ready() detects tutorial mode
  → PuzzleManager.load_puzzle() called
  → Puzzle resource loaded from .tres file
  → GameManager.board_state initialized
  → board.render_board() called ← (NOW WORKS)
  → puzzle_ui.build_ui_fallback() called
  → puzzle_ui.set_puzzle() called ← (NOW WORKS)
  → Game ready to play
```

### Fixed Files
1. `/scripts/tutorial/puzzle_ui.gd` - Removed @onready declarations
2. `/scripts/board/board.gd` - Added render_board() method

## Expected Behavior After Fix

1. **Launch game** → Lobby appears
2. **Click "Tutorial Puzzles"** → Puzzle selection UI appears
3. **Click "Beginner (12 puzzles)"** → Grid of 12 puzzles appears
4. **Click puzzle "1"** → Main scene loads with:
   - Board showing 1 blue pawn at (2,5)
   - Objective panel: "Puzzle: First Steps"
   - Objective text: "Move your pawn one space forward"
   - Turn counter: "Turn: 1 / 1"
   - Hand showing 1 green MOVEMENT card
   - Hint, Restart, and Back buttons visible
5. **Play movement card** → Movement phase activates
6. **Click pawn → Click adjacent cell** → Pawn moves
7. **Victory condition triggers** → "Puzzle Complete! 3★" appears
8. **After 2 seconds** → Returns to lobby

## Testing Status

- **Manual testing required**: User needs to verify in Godot editor
- **Compilation**: All scripts should compile without errors
- **Runtime**: No crashes expected on puzzle entry

## Remaining Work

If basic system works:
- [ ] Test all 12 beginner puzzles
- [ ] Verify fixed dice rolls work correctly
- [ ] Verify star ratings calculate correctly
- [ ] Test hint system
- [ ] Test restart functionality
- [ ] Test progress persistence

## Notes

- The original error was reported as "al entrar al primer puzle da un error"
- Both errors would have blocked puzzle loading completely
- Now the system should load and display correctly
- Additional runtime issues may exist but these were the critical blockers
