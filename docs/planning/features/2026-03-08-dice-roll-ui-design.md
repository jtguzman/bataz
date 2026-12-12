# Dice Roll UI Design

## Goal
Before every dice roll the active player sees a "¡Tirar! (1dX)" button with a drawn die. Pressing it triggers a ~0.8s spin/bounce animation, then reveals the result. Applies to all 3 roll moments: movement, attack, defense.

## Components

### DiceNode (Node2D, programmatic)
Drawn with `_draw()`. Five shapes:
- d4 → equilateral triangle
- d6 → square
- d8 → diamond (square rotated 45°)
- d10 → irregular pentagon
- d20 → triangle with inner facet lines

Shows the roll number (or "?") centered inside. Animated via Tween: 360°+ rotation with TRANS_BACK/EASE_OUT, then scale bounce when result snaps in.

### DiceRollPanel (Control, programmatic)
Lives in HUD Zone 2 (x=420, w=150) — replaces the current static movement die text. Contains DiceNode + "¡Tirar! (1dX)" button. Hidden when no roll is pending.

## Central HUD method
```gdscript
func request_roll(die_sides: int) -> int
```
Uses `await` internally — shows panel, waits for button press, pre-computes roll value, plays animation, returns result. Caller uses `var roll = await hud.request_roll(sides)`.

## Animation sequence (~0.8s)
1. Panel appears with "?" shown on die
2. Button press → Tween: rotate 360°+ (TRANS_BACK, EASE_OUT, 0.6s)
3. At finish: snap number to result + small scale bounce (0.2s)
4. `request_roll` returns value to caller

## File changes

### hud.gd
- Add `DiceRollPanel` and `DiceNode` in `_ready()`
- Add `request_roll(die_sides: int) -> int` method
- Zone 2 now hosts the interactive panel instead of static labels

### main.gd
Three `await hud.request_roll(sides)` insertions:
1. After movement card played, before `TurnManager` phase change
2. After attacker selects target, before `on_attack_declared`
3. After defender plays card, before `on_defense_resolved`

### turn_manager.gd
- `on_card_played(MOVEMENT)`: remove internal `DiceRoller.roll(4)`, accept pre-rolled value via new signature or caller passes it directly
- `on_defense_resolved()`: remove internal rolls, unify with `on_defense_resolved_with_rolls()` pattern already used for online

### network_manager.gd
- `declare_attack()`: receive `atk_roll` as parameter instead of computing internally
- `play_defense()`: receive `def_roll` as parameter instead of computing internally

## Online compatibility
Online mode already pre-computes rolls locally before sending — the UI just pauses with `await` before calling NetworkManager, using the result from `request_roll()` as the value to send.
