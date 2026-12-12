# A Comprehensive Tutorial System for Bataz: A Pedagogical Design Document

## Executive Summary

This document presents a progressive tutorial architecture for Bataz, a tactical chess-like card game combining deterministic positioning with probabilistic combat resolution. The system transforms the existing linear 5-step tutorial into a structured curriculum of 32 puzzles across three difficulty tiers, grounded in learning theory and implemented through fixed board states with clear victory conditions.

---

## 1. Learning Theory Foundation

### 1.1 Pedagogical Framework

The tutorial design employs four core learning principles:

**Scaffolding (Vygotsky's Zone of Proximal Development)**: Each puzzle builds incrementally on prior knowledge, introducing one new concept at a time. Beginner puzzles provide maximum constraint (single valid solution), intermediate puzzles require tactical choice (2-3 solutions), and advanced puzzles demand strategic planning (open-ended).

**Deliberate Practice (Ericsson)**: Puzzles are designed as isolated micro-challenges targeting specific skills. Fixed board states eliminate randomness, allowing players to retry puzzles and internalize patterns without variance frustration.

**Flow State (Csikszentmihalyi)**: Difficulty progression maintains challenge-skill balance. Beginner tier establishes confidence through guaranteed success, intermediate tier introduces failure modes, advanced tier requires mastery synthesis.

**Constructivism (Bruner)**: Players discover tactical principles through experiential problem-solving rather than passive instruction. Hints guide discovery without explicit solutions.

### 1.2 Cognitive Load Management

The curriculum respects working memory constraints (Miller's 7±2) by:
- Teaching one mechanic per puzzle in beginner tier
- Combining 2-3 mechanics in intermediate tier
- Requiring simultaneous consideration of movement economy, die advantage, and positional control in advanced tier

---

## 2. Tutorial Architecture

### 2.1 System Components

**Puzzle Definition Structure** (JSON/Resource):
```gdscript
class_name TutorialPuzzle extends Resource

@export var id: String
@export var tier: Tier  # BEGINNER, INTERMEDIATE, ADVANCED
@export var category: Category  # MOVEMENT, ATTACK, DEFENSE, TACTICS, STRATEGY
@export var title: String
@export var objective: String
@export var learning_goal: String

# Board setup
@export var board_state: Dictionary  # Vector2i -> team_id
@export var current_player: int
@export var available_cards: Array[CardType.Type]
@export var hand_p1: Array[CardType.Type]
@export var hand_p2: Array[CardType.Type]
@export var movement_points: int  # Pre-rolled if fixed

# Victory condition
@export var victory_type: VictoryType  # ELIMINATE_ALL, ELIMINATE_TARGET, SURVIVE_TURNS, POSITION_REACHED
@export var victory_params: Dictionary
@export var max_turns: int  # -1 for unlimited

# Hints
@export var hints: Array[String]  # Progressive reveal
@export var solution_moves: Array[String]  # For validation (optional)
```

**Progression System**:
- 32 puzzles total (12 beginner, 12 intermediate, 8 advanced)
- Linear unlock: Complete puzzle N to unlock N+1
- Star rating per puzzle (1-3 stars based on efficiency/turns)
- Persistent save via `user://tutorial_progress.save`

**State Management**:
- `TutorialPuzzleManager` replaces current `TutorialManager`
- Loads puzzle definition from resource
- Initializes game state (board, hands, turn phase)
- Validates victory conditions after each turn
- Provides contextual hints on request

### 2.2 Integration with Existing Systems

**Minimal Core Changes**:
- `GameManager`: Add `load_custom_state(board: Dictionary, hands: Array)` method
- `TurnManager`: Add `set_phase()` to skip to specific phase (e.g., resolve attack)
- `CardSystem`: Add `set_hands(p1: Array, p2: Array)` for fixed hands
- `main.gd`: Add `tutorial_mode` branch that disables AI, uses puzzle state

**New Files Required**:
- `/scripts/tutorial/tutorial_puzzle.gd` (Resource class)
- `/scripts/tutorial/puzzle_manager.gd` (Controller)
- `/scripts/tutorial/puzzle_library.gd` (32 puzzle definitions)
- `/scripts/tutorial/puzzle_ui.gd` (Enhanced UI with hints, objectives, restart)
- `/resources/puzzles/*.tres` (Individual puzzle resources)

---

## 3. Curriculum Design

### 3.1 Beginner Tier (Puzzles 1-12): Core Mechanics

**Goal**: Teach isolated mechanics with single-solution puzzles.

#### Puzzle 1: "First Steps"
- **Board**: P1 pawn at (2,5), empty (3,4)
- **Hand**: [MOVEMENT] only
- **Pre-roll**: 1 movement point
- **Objective**: Move your pawn one space forward
- **Learning Goal**: King-like movement, cell adjacency
- **Hint 1**: Click your pawn, then click adjacent cell
- **Victory**: Pawn reaches (3,4)

#### Puzzle 2: "Two Steps Forward"
- **Board**: P1 pawn at (2,5), empty (2,3)
- **Hand**: [MOVEMENT]
- **Pre-roll**: 2 movement points
- **Objective**: Move your pawn to the marked cell in two moves
- **Learning Goal**: Sequential movement
- **Hint 1**: You can move the same pawn multiple times
- **Victory**: Pawn reaches (2,3)

#### Puzzle 3: "The Hunt Begins"
- **Board**: P1 pawn at (2,4), P2 pawn at (3,3)
- **Hand**: [ATTACK]
- **Objective**: Attack the enemy pawn
- **Learning Goal**: Adjacency requirement for attacks
- **Hint 1**: Attack cards require your pawn to be next to an enemy
- **Hint 2**: Select your pawn, then the enemy
- **Pre-rolled attack**: 4 vs 0 (auto-win)
- **Victory**: Enemy pawn eliminated

#### Puzzle 4: "Safety in Numbers"
- **Board**: P1 pawns at (2,4), (3,4), (3,5); P2 pawn at (4,4)
- **Hand**: [ATTACK]
- **Objective**: Attack with 2 adjacent allies for 1d8
- **Learning Goal**: Adjacent allies increase die size
- **Hint 1**: The pawn at (3,4) has two allies next to it
- **Hint 2**: More allies = bigger die (0→1d4, 2→1d8, 5+→1d20)
- **Pre-rolled**: 7 vs 0
- **Victory**: Enemy eliminated

#### Puzzle 5: "Last Stand"
- **Board**: P1 pawn at (2,5); P2 pawn at (3,4) with 2 allies at (3,3), (4,4)
- **Phase**: RESOLVE_DEFENSE (enemy attacking your pawn)
- **Hand**: [DEFENSE]
- **Objective**: Play defense to survive the attack
- **Learning Goal**: Defense cards react to enemy attacks
- **Pre-rolled**: Enemy 8 vs Your 6 (if you defend)
- **Twist**: Defense roll just fails (6 < 8), but puzzle highlights that defense was worth trying
- **Victory**: Tutorial advances even on "failure" with message: "Even though you lost the pawn, defense gave you a chance. Without it, the pawn dies automatically."

#### Puzzle 6: "Defensive Formation"
- **Board**: P1 pawn at (3,4) with 2 allies at (2,4), (3,5); P2 pawn at (4,4) with 1 ally
- **Phase**: RESOLVE_DEFENSE
- **Hand**: [DEFENSE]
- **Objective**: Defend successfully using your 2 allies
- **Learning Goal**: Defenders also benefit from adjacency
- **Pre-rolled**: Enemy 5 vs Your 7 (with 2 allies)
- **Victory**: Pawn survives

#### Puzzle 7: "The Long March"
- **Board**: P1 pawn at (0,5); Target cell (5,0) highlighted
- **Hand**: [MOVEMENT] × 3 in deck
- **Objective**: Move your pawn across the board in 3 turns
- **Learning Goal**: Movement point distribution, path planning
- **Hint 1**: Each movement card rolls 1d4 (1-4 points)
- **Hint 2**: Move diagonally to save distance
- **Max turns**: 3
- **Victory**: Pawn reaches (5,0)

#### Puzzle 8: "Divide and Conquer"
- **Board**: P1 pawns at (1,5), (4,5); P2 pawns at (2,3), (3,3)
- **Hand**: [MOVEMENT, ATTACK]
- **Objective**: Position one pawn adjacent, then attack
- **Learning Goal**: Sequencing movement before attack
- **Pre-roll**: 2 movement points, attack auto-wins
- **Victory**: Any P2 pawn eliminated

#### Puzzle 9: "No Escape"
- **Board**: P1 pawns at (1,4), (2,3), (3,4); P2 pawn at (2,4) (surrounded)
- **Hand**: [ATTACK]
- **Objective**: Attack the trapped enemy with maximum allies
- **Learning Goal**: Positioning maximizes die advantage
- **Hint 1**: Count adjacent allies before attacking
- **Pre-rolled**: 1d20 attack (5 adjacents)
- **Victory**: Enemy eliminated

#### Puzzle 10: "Choose Your Card"
- **Board**: P1 pawn at (2,5), enemy at (2,3)
- **Hand**: [MOVEMENT, ATTACK, DEFENSE]
- **Objective**: Play the right card to reach and attack the enemy
- **Learning Goal**: Card type selection
- **Pre-roll**: 2 movement points
- **Victory**: Enemy eliminated (requires playing MOVEMENT first, then ATTACK next turn)

#### Puzzle 11: "Pass or Defend?"
- **Board**: P1 pawn at (2,5) alone; P2 pawn at (2,4) with 3 allies
- **Phase**: RESOLVE_DEFENSE
- **Hand**: [DEFENSE]
- **Objective**: Decide whether to defend or pass
- **Learning Goal**: Sometimes passing is optimal
- **Pre-rolled**: Enemy 1d12 rolls 11, Your 1d4 can roll 1-4 (impossible to win)
- **Hint 1**: Look at the die sizes. Can you win?
- **Hint 2**: Passing saves your defense card for a better moment
- **Victory**: Player passes (correct choice)

#### Puzzle 12: "Victory Condition"
- **Board**: P1 pawn at (2,4); P2 pawns at (3,3) and (4,5) (far apart)
- **Hand**: [MOVEMENT, ATTACK, ATTACK]
- **Objective**: Eliminate all enemy pawns to win the game
- **Learning Goal**: Game win condition
- **Pre-rolls**: Fixed favorable rolls
- **Max turns**: 3
- **Victory**: Both P2 pawns eliminated

---

### 3.2 Intermediate Tier (Puzzles 13-24): Tactical Concepts

**Goal**: Multi-step problems requiring tactical decision-making.

#### Puzzle 13: "Fork Attack"
- **Board**: P1 pawns at (2,4), (3,5); P2 pawns at (3,3), (4,4)
- **Hand**: [MOVEMENT, ATTACK, ATTACK]
- **Objective**: Position to threaten both enemies
- **Learning Goal**: Positional threats
- **Victory**: Eliminate both enemies (2 turns)

#### Puzzle 14: "Sacrifice Play"
- **Board**: P1 pawns at (2,5), (3,4); P2 pawns at (3,3), (4,3)
- **Hand**: [MOVEMENT, ATTACK, DEFENSE]
- **Objective**: Trade one pawn to eliminate two enemies
- **Learning Goal**: Material advantage through sacrifice
- **Hint 1**: Position your first pawn to draw the enemy attack
- **Victory**: Net +1 pawn advantage

#### Puzzle 15: "The Waiting Game"
- **Board**: P1 pawns at (1,5), (2,5); P2 pawn at (3,3) with 4 allies nearby
- **Hand**: [MOVEMENT × 3]
- **Objective**: Regroup your scattered pawns before attacking
- **Learning Goal**: Patience, formation building
- **Turns**: 4
- **Victory**: Achieve 3+ adjacent allies configuration

#### Puzzle 16: "Breakthrough"
- **Board**: P1 pawns in defensive line; P2 pawns in defensive wall
- **Hand**: [MOVEMENT, ATTACK, DEFENSE] × 2
- **Objective**: Break through enemy formation
- **Learning Goal**: Concentrated force vs dispersed defense
- **Hint 1**: Attack the same target twice
- **Victory**: Create gap in enemy line, reach back row

#### Puzzle 17: "Counter-Attack"
- **Board**: P1 at (2,4); P2 at (3,3) with weak support
- **Phase**: RESOLVE_DEFENSE (enemy attacking)
- **Hand**: [DEFENSE, ATTACK]
- **Objective**: Survive, then strike back immediately
- **Learning Goal**: Tempo and initiative
- **Pre-rolled**: Narrow defense success
- **Victory**: Survive and eliminate attacker next turn

#### Puzzle 18: "Movement Economy"
- **Board**: P1 pawns at (0,5), (5,5); P2 pawn at (2,0)
- **Hand**: [MOVEMENT]
- **Pre-roll**: 3 points
- **Objective**: Distribute points optimally to converge on enemy
- **Learning Goal**: Point allocation strategy
- **Hint 1**: You can split points between multiple pawns
- **Turns**: 2
- **Victory**: Both pawns adjacent to enemy

#### Puzzle 19: "Die Differential"
- **Board**: P1 pawns at (2,4) alone, (3,5) with 1 ally; P2 pawn at (3,3)
- **Hand**: [ATTACK, ATTACK]
- **Objective**: Choose the better attacker
- **Learning Goal**: Comparing die advantages
- **Hint 1**: 1d6 vs 1d4 is a 50% advantage
- **Victory**: Attack with the pawn with allies (optimal choice tracked)

#### Puzzle 20: "Escape Artist"
- **Board**: P1 pawns at (2,3) surrounded by P2 pawns
- **Hand**: [MOVEMENT, DEFENSE]
- **Objective**: Extract your pawn from danger
- **Learning Goal**: Defensive movement
- **Turns**: 2
- **Victory**: Pawn survives and reaches safe zone

#### Puzzle 21: "Controlled Aggression"
- **Board**: Mixed formation, P1 slight advantage
- **Hand**: [MOVEMENT, ATTACK, DEFENSE]
- **Objective**: Eliminate 1 enemy without losing any pawns
- **Learning Goal**: Risk management
- **Turns**: 3
- **Victory**: +1 net pawn advantage maintained

#### Puzzle 22: "Zugzwang"
- **Board**: Symmetric position, both players have same setup
- **Hand**: [MOVEMENT, ATTACK]
- **Objective**: Move first without weakening your position
- **Learning Goal**: Positional disadvantage from forced moves
- **Hint 1**: Sometimes moving creates weaknesses
- **Victory**: Maintain formation strength while threatening enemy

#### Puzzle 23: "The Pincers"
- **Board**: P1 pawns on flanks; P2 pawns clustered center
- **Hand**: [MOVEMENT × 2, ATTACK]
- **Objective**: Converge from two sides and attack with maximum allies
- **Learning Goal**: Multi-axis coordination
- **Turns**: 3
- **Victory**: Attack with 4+ allies

#### Puzzle 24: "Desperate Defense"
- **Board**: P1 has 2 pawns vs P2 has 5 pawns
- **Hand**: [DEFENSE × 3, MOVEMENT]
- **Phase**: Multiple enemy attacks incoming
- **Objective**: Survive 3 attack phases
- **Learning Goal**: Defensive card management
- **Turns**: 3
- **Victory**: At least 1 pawn survives

---

### 3.3 Advanced Tier (Puzzles 25-32): Strategic Mastery

**Goal**: Open-ended problems requiring planning 3-5 turns ahead.

#### Puzzle 25: "The Endgame"
- **Board**: P1 has 3 pawns vs P2 has 2 pawns, scattered
- **Hand**: Random draws (realistic deck state)
- **Objective**: Win within 5 turns
- **Learning Goal**: Closing out advantages
- **Victory**: All P2 pawns eliminated

#### Puzzle 26: "Comeback King"
- **Board**: P1 has 1 pawn vs P2 has 4 pawns
- **Hand**: [MOVEMENT, ATTACK, DEFENSE] mix
- **Objective**: Win through perfect play
- **Learning Goal**: Exploiting enemy mistakes (P2 positions poorly)
- **Turns**: 7
- **Victory**: All P2 pawns eliminated

#### Puzzle 27: "Fortress Defense"
- **Board**: P1 pawns in tight cluster; P2 pawns attacking waves
- **Hand**: Full realistic deck
- **Objective**: Survive 5 enemy attacks without losing any pawns
- **Learning Goal**: Defensive formations
- **Turns**: 5
- **Victory**: All P1 pawns survive

#### Puzzle 28: "The Blitz"
- **Board**: Opening formation, both sides equal
- **Hand**: Attack-heavy hand
- **Objective**: Eliminate 3 enemy pawns before losing 1
- **Learning Goal**: Aggressive tempo
- **Turns**: 4
- **Victory**: 3+ eliminations, max 0 losses

#### Puzzle 29: "Positional Mastery"
- **Board**: Complex mid-game position
- **Hand**: Movement-heavy hand
- **Objective**: Achieve optimal formation (3 pawns with 3+ allies each)
- **Learning Goal**: Formation building under pressure
- **Turns**: 4
- **Victory**: Target formation achieved

#### Puzzle 30: "The Gambit"
- **Board**: P1 advantage, but enemy has strong cluster
- **Hand**: Mixed
- **Objective**: Win by sacrificing 2 pawns to destroy enemy cluster
- **Learning Goal**: Calculated sacrifice
- **Victory**: Net +2 pawn advantage after sacrifices

#### Puzzle 31: "Resource Management"
- **Board**: Equal pawns, known deck state (3 attacks, 2 defenses left)
- **Hand**: [MOVEMENT, MOVEMENT, DEFENSE, ATTACK]
- **Objective**: Win while managing limited attack cards
- **Learning Goal**: Deck state awareness
- **Turns**: 6
- **Victory**: Win the game

#### Puzzle 32: "Grand Master"
- **Board**: Complex asymmetric position
- **Hand**: Random draws
- **Objective**: Win from a difficult position requiring all skills
- **Learning Goal**: Synthesis of all concepts
- **Turns**: 8
- **Victory**: Complete victory

---

## 4. Puzzle Types & Mechanics

### 4.1 Victory Condition Types

**ELIMINATE_ALL**: Standard win condition (most puzzles)
**ELIMINATE_TARGET**: Specific pawn(s) must be eliminated
**SURVIVE_TURNS**: Last N turns without losing pawns
**POSITION_REACHED**: Move pawn to target cell(s)
**FORMATION_ACHIEVED**: Create specific adjacency pattern
**ADVANTAGE_GAINED**: Achieve net pawn differential

### 4.2 Constraint Mechanics

**Fixed Rolls**: Pre-determined dice outcomes for reproducible puzzles
**Limited Hands**: Specific card combinations to teach selection
**Turn Limits**: Force efficiency and planning
**Phase Injection**: Start mid-action (e.g., defense phase)
**Partial Board**: Highlight specific tactical situations

### 4.3 Adaptive Hints

Hints unlock progressively:
- **Hint 1** (free): Contextual nudge ("Consider your allies")
- **Hint 2** (after 1 failed attempt): Mechanical suggestion ("The pawn at (3,4) has best position")
- **Hint 3** (after 2 failures): Step-by-step guide ("First move here, then attack there")
- **Solution** (after 3 failures): Complete move sequence shown

---

## 5. Assessment & Feedback

### 5.1 Success Metrics

**Star Rating System**:
- ⭐ 1 Star: Puzzle completed
- ⭐⭐ 2 Stars: Completed within turn limit
- ⭐⭐⭐ 3 Stars: Optimal solution (fewest turns, no unnecessary risks)

**Skill Tracking**:
```gdscript
class SkillMetrics:
    var movement_efficiency: float  # Avg points wasted per puzzle
    var die_optimization: float     # % of attacks with max possible allies
    var defense_judgment: float     # % correct defend/pass choices
    var tactical_accuracy: float    # % optimal moves in multi-solution puzzles
```

### 5.2 Feedback Mechanisms

**Immediate Feedback**:
- ✓ Victory condition met → Visual celebration + stat summary
- ✗ Lost puzzle → "Try Again" with hint unlock
- ⚠ Sub-optimal move → Gentle suggestion ("You could have attacked with more allies")

**Progress Visualization**:
- Tier completion progress bar
- Skill radar chart (movement, attack, defense, tactics, strategy)
- Achievements ("Complete tier without hints", "3-star all beginner puzzles")

**Reflection Prompts** (post-puzzle):
- "You eliminated the enemy in 2 turns. The optimal solution was 1 turn. Can you find it?"
- "You passed on defense. This was correct because the enemy die was much larger."

---

## 6. Implementation Roadmap

### Phase 1: Core Infrastructure (Week 1)
- Create `TutorialPuzzle` resource class
- Implement `PuzzleManager` controller
- Add state loading methods to `GameManager`, `TurnManager`, `CardSystem`
- Build basic puzzle UI (objective display, restart button)

### Phase 2: Beginner Tier (Week 2)
- Design and implement puzzles 1-12
- Create puzzle resources (`.tres` files)
- Implement victory condition validation
- Add hint system (text-only)

### Phase 3: Intermediate Tier (Week 3)
- Design and implement puzzles 13-24
- Add turn limit enforcement
- Implement star rating system
- Add persistent progress saving

### Phase 4: Advanced Tier (Week 4)
- Design and implement puzzles 25-32
- Add skill metrics tracking
- Implement adaptive hint system
- Create progression UI (tier select, skill chart)

### Phase 5: Polish & Integration (Week 5)
- Replace linear tutorial with puzzle mode in main menu
- Add "Quick Tutorial" mode (puzzles 1-5 only for veterans)
- Implement achievements
- Balance puzzle difficulty based on playtesting
- Add visual polish (animations for victory, hint callouts)

### Phase 6: AI Removal (Week 6)
- Remove `/scripts/ai/` directory
- Remove AI-related code from `main.gd`
- Remove `GameConfig.VS_AI` mode
- Update lobby UI to remove AI option
- Remove AI test files from `/scripts/tests/`

---

## 7. Technical Considerations

### 7.1 Resource Format Example

```gdscript
# res://resources/puzzles/beginner_01.tres
[gd_resource type="Resource" script_class="TutorialPuzzle"]

[resource]
id = "beginner_01"
tier = 0  # BEGINNER
category = 0  # MOVEMENT
title = "First Steps"
objective = "Move your pawn one space forward"
learning_goal = "Learn basic king-like movement"

board_state = {
    Vector2i(2, 5): 1  # P1 pawn
}
current_player = 1
hand_p1 = [0]  # MOVEMENT card
hand_p2 = []
movement_points = 1  # Pre-rolled

victory_type = 3  # POSITION_REACHED
victory_params = { "target_pos": Vector2i(3, 4), "player": 1 }
max_turns = 1

hints = [
    "Click your pawn to select it",
    "Then click the adjacent empty cell",
    "Pawns move like a chess king - one cell in any direction"
]
```

### 7.2 Integration Points

**Menu Flow**:
```
Main Menu → [Play] → Mode Select:
  - Hot Seat (humans)
  - Online (matchmaking)
  - Tutorial (puzzle mode) ← NEW
    → Tier Select → Puzzle Select → Game Scene (tutorial mode)
```

**Victory Detection**:
```gdscript
# In PuzzleManager
func check_victory() -> bool:
    match current_puzzle.victory_type:
        VictoryType.ELIMINATE_ALL:
            return GameManager.pawn_count[enemy_team] == 0
        VictoryType.POSITION_REACHED:
            var target = current_puzzle.victory_params["target_pos"]
            return GameManager.get_team_at(target) == current_player
        # ... other types
```

### 7.3 Compatibility with Existing Systems

**Minimal Breaking Changes**:
- All puzzle logic isolated in new `/tutorial/` files
- Existing hot-seat and online modes unchanged
- GameManager methods additive only (`load_custom_state()`)
- Tutorial progress independent of player stats

**Migration Path**:
- Old tutorial completion flag still respected
- First-time players see new puzzle mode
- Returning players prompted: "New puzzle mode available! Try 32 lessons."

---

## Conclusion

This tutorial system transforms Bataz's onboarding from a passive 5-step guide into an active 32-puzzle curriculum grounded in learning science. By structuring puzzles as fixed scenarios with clear objectives, the system teaches game mastery through deliberate practice while eliminating the need for an AI opponent. The modular architecture integrates cleanly with existing code, requiring only additive changes to core systems.

The beginner tier ensures all players understand mechanics, the intermediate tier develops tactical thinking, and the advanced tier cultivates strategic mastery. Progressive hints and skill metrics provide scaffolded support and measurable learning outcomes. Upon completion, players will possess deep fluency with movement optimization, die advantage calculation, and risk assessment—transforming them from novices to competitors ready for online play.

---

## Appendix: AI Removal Checklist

### Files to Delete
- `/scripts/ai/ai_player.gd` (407 lines)
- `/scripts/ai/ai_controller.gd` (182 lines)
- `/scripts/tests/test_ai_discard.gd`
- `/scripts/tests/ai_diagnostic.gd`
- `/scripts/tests/ai_integration_test.gd`
- `/scripts/tests/ai_test.gd`
- `/docs/AI_DISCARD_FIX.md`
- `/docs/AI_FIX_NEEDED.md`

### Code Modifications Required

**scripts/ui/lobby.gd**: Remove AI mode button
**scripts/game/main.gd**: Remove AI controller instantiation and calls
**scripts/game/game_config.gd**: Remove `GameMode.VS_AI` enum value
**scripts/game/turn_manager.gd**: Remove AI-specific signal handling
**scripts/settings/settings_manager.gd**: Remove AI difficulty settings
**project.godot**: Remove AI autoload if present

### Testing Verification
1. Verify hot-seat mode still works
2. Verify online mode still works
3. Verify no references to AI classes remain in codebase
4. Verify lobby UI no longer shows AI option
5. Verify settings UI removes AI difficulty selector
