# AI Discard Fix

## Problem

AI no sabía descartar cuando:
- Solo tiene cartas Defense en la mano
- Solo tiene cartas Attack pero no tiene atacantes válidos adyacentes a enemigos

La IA intentaba jugar Defense proactivamente durante su turno, lo cual no es válido.

## Root Cause

Las tres funciones de decisión consideraban Defense como una carta válida para jugar durante el turno normal:

- `_decide_card_easy()`: Agregaba Defense a `valid_indices`
- `_decide_card_medium()`: Jugaba Defense si no había Movement/Attack
- `_decide_card_hard()`: Aunque penalizaba Defense con -50.0, no verificaba si el mejor score era negativo

## Solution Applied

### 1. Easy Mode (`_decide_card_easy`)
```gdscript
# ANTES:
CardType.Type.MOVEMENT, CardType.Type.DEFENSE:
    valid_indices.append(i)

# DESPUÉS:
CardType.Type.MOVEMENT:
    valid_indices.append(i)
CardType.Type.DEFENSE:
    # Defense can only be played reactively, not during normal turn
    pass
```

### 2. Medium Mode (`_decide_card_medium`)
```gdscript
# ANTES:
if not defense_indices.is_empty():
    var chosen: int = defense_indices[_rng.randi() % defense_indices.size()]
    return {"action": "play_card", "card_index": chosen, "card_type": hand[chosen]}

# DESPUÉS:
# Defense cards cannot be played proactively
# If we have no movement or attack options, discard & pass
return {"action": "discard_pass"}
```

### 3. Hard Mode (`_decide_card_hard`)
```gdscript
# ANTES:
if best_index == -1:
    return {"action": "discard_pass"}

# DESPUÉS:
# If no valid card found or best score is too negative (e.g., only Defense cards)
if best_index == -1 or best_score < -10.0:
    return {"action": "discard_pass"}
```

## Behavior Now

**Scenario 1: Hand = [Defense, Defense, Defense, Defense]**
- ✅ AI descarta y pasa

**Scenario 2: Hand = [Defense, Attack, Defense, Attack] + No valid attackers**
- ✅ AI descarta y pasa (Attack cards tienen score -100 sin atacantes válidos)

**Scenario 3: Hand = [Defense, Movement, Defense]**
- ✅ AI juega Movement

**Scenario 4: Hand = [Defense, Attack, Defense] + Valid attacker**
- ✅ AI juega Attack

## Test File

Created: `scripts/tests/test_ai_discard.gd`

Run via: `Tools > Execute EditorScript > test_ai_discard.gd`

## Files Modified

- `/home/jtguzman/Documents/games/bataz/scripts/ai/ai_player.gd`
  - Line ~40: Easy mode - removed Defense from valid cards
  - Line ~82: Medium mode - removed Defense fallback
  - Line ~105: Hard mode - added negative score check

## Defense Cards Usage

Defense cards are ONLY played reactively:
- When opponent attacks
- AI receives `decide_defense()` call from `ai_controller.gd:_on_defense_requested()`
- This happens during `TurnManager.Phase.RESOLVE_DEFENSE`

Defense should NEVER be played during:
- `TurnManager.Phase.PLAY_CARD` (normal turn)
- Any proactive decision making

## Testing

1. Close Godot completely
2. Reopen project
3. Play vs AI (any difficulty)
4. Wait until AI has only Defense cards or no valid moves
5. Verify AI says "Discard & Pass" instead of freezing

## Related Files

- `scripts/ai/ai_controller.gd` - Handles when to call decide_defense()
- `scripts/game/turn_manager.gd` - Manages game phases
- `scripts/tests/test_ai_discard.gd` - Unit test for this fix
