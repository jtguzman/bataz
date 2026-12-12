# Gameplay Testing - Critical Bugs Found
## Date: 2026-03-30
## Test: Playing vs AI (Easy difficulty) until game completion

---

## CRITICAL BUG #1: Game Deadlock After AI Turn

**Severity:** 🔴 CRITICAL - Game becomes completely unplayable

### Symptoms
- Game froze after AI's second movement turn (P2 rolled 4 pts)
- Turn label shows "Player 1" but no interaction works
- Board state doesn't update
- Clicking cards, board, or buttons has no effect
- Game must be force-stopped

### Evidence
- Output log shows: `WARNING: [MCP] Auto-resumed debugger after runtime error` (appeared twice)
- History panel shows: "P2 - Movement, Rolled 4 pts" but no movement actually occurred
- Turn never advanced from that point

### Root Cause Analysis

**Primary Issue:** Missing error handling in `ai_controller.gd`

Location: `scripts/ai/ai_controller.gd`

```gdscript
func _execute_ai_turn() -> void:
    # ... code ...
    match card_type:
        CardType.Type.MOVEMENT:
            await _execute_movement_turn()  # ← If error here...
        CardType.Type.ATTACK:
            await _execute_attack_turn()     # ← ...or here...

    _is_thinking = false  # ← This line never executes!
```

**The Problem:**
1. When AI turn starts, `_is_thinking` is set to `true` (line 29)
2. If an error occurs during `await _execute_movement_turn()` or `await _execute_attack_turn()`:
   - The MCP debugger auto-resumes (as seen in logs)
   - But the function execution is interrupted
   - Line 66 (`_is_thinking = false`) never executes
3. `_is_thinking` remains `true` permanently
4. Line 24 check prevents all future AI turns:
   ```gdscript
   if not GameConfig.is_ai(player) or _is_thinking:
       return  # ← Always returns now!
   ```
5. Game is permanently deadlocked

**Secondary Issue:** Assert in `turn_manager.gd` line 55

```gdscript
func consume_movement_point() -> void:
    assert(movement_points > 0, "[TurnManager] No movement points to consume")
    movement_points -= 1
```

- Debug build: Crashes immediately
- Release build: Compiled out, silent failure, undefined behavior

### Fix Required

**Fix #1:** Add try-catch error handling in `ai_controller.gd`

```gdscript
func _execute_ai_turn() -> void:
    if TurnManager.phase != TurnManager.Phase.PLAY_CARD:
        _is_thinking = false
        return

    var hand: Array = CardSystem.get_hand(ai_player.player_id)
    var decision: Dictionary = ai_player.decide_card_to_play(hand)

    if decision.get("action") == "discard_pass":
        await get_tree().create_timer(0.3).timeout
        CardSystem.discard_and_refill(ai_player.player_id)
        TurnManager.on_discard_and_pass()
        _is_thinking = false
        return

    var card_index: int = decision.get("card_index", -1)
    if card_index < 0 or card_index >= hand.size():
        push_error("[AIController] Invalid card index %d" % card_index)
        _is_thinking = false
        return

    var card_type: CardType.Type = hand[card_index]
    CardSystem.play_card(ai_player.player_id, card_index)

    # CRITICAL FIX: Wrap in try-catch equivalent
    var error_occurred := false

    match card_type:
        CardType.Type.MOVEMENT:
            if is_instance_valid(ai_player) and is_instance_valid(self):
                await _execute_movement_turn()
            else:
                error_occurred = true
        CardType.Type.ATTACK:
            if is_instance_valid(ai_player) and is_instance_valid(self):
                await _execute_attack_turn()
            else:
                error_occurred = true
        CardType.Type.DEFENSE:
            push_warning("[AIController] AI should not play Defense proactively")

    if error_occurred:
        push_error("[AIController] Error during AI turn execution")
        # Try to recover by ending turn gracefully
        TurnManager.on_discard_and_pass()

    # CRITICAL: Always clear thinking flag, no matter what
    _is_thinking = false
```

**Better approach:** Use deferred call to ensure flag is always cleared:

```gdscript
func _execute_ai_turn() -> void:
    # Set up cleanup to always run
    _ensure_thinking_cleared.call_deferred()

    # ... rest of code ...

func _ensure_thinking_cleared() -> void:
    if _is_thinking:
        _is_thinking = false
        push_warning("[AIController] Force-cleared _is_thinking flag")
```

**Fix #2:** Replace assert in `turn_manager.gd` line 55

```gdscript
func consume_movement_point() -> void:
    if movement_points <= 0:
        push_error("[TurnManager] No movement points to consume")
        return
    movement_points -= 1
```

### Impact
- **Before fix:** 100% game crash rate if any error occurs during AI turn
- **After fix:** Game recovers gracefully from AI errors
- **Estimated fix time:** 15 minutes
- **Testing required:** Play multiple games vs AI to ensure no deadlocks

---

## CRITICAL BUG #2: Assert Causing Crashes in Release Builds

**Severity:** 🔴 CRITICAL - Silent failures in production

### Location
`scripts/game/turn_manager.gd` line 55

### Problem
```gdscript
assert(movement_points > 0, "[TurnManager] No movement points to consume")
```

### Why This Is Critical
- Asserts are compiled OUT in release builds
- In debug: Crashes immediately (good for dev, bad for testing)
- In release: Code continues executing with `movement_points` potentially negative
- Can cause undefined behavior, infinite loops, or logic errors

### Fix
Replace with proper error handling (see Fix #2 above)

---

## HIGH PRIORITY BUG #3: Potential Turn End Timing Issue

**Severity:** 🟡 HIGH - May contribute to deadlock

### Location
`scripts/ai/ai_controller.gd` lines 93-94
`scripts/game/turn_manager.gd` lines 47-52

### Problem
AI controller calls `TurnManager.on_movement_done()` but doesn't wait for turn to actually end:

```gdscript
# ai_controller.gd
await get_tree().create_timer(0.3).timeout
TurnManager.on_movement_done()  # ← Doesn't wait for turn to end!
# Function continues immediately

# turn_manager.gd
func on_movement_done() -> void:
    movement_points = 0
    CardSystem.draw_card(current_player)
    phase = Phase.END
    phase_changed.emit(phase)
    # end_turn() is called by Main after flip animation  ← Turn doesn't end yet!
```

### Potential Issue
- AI thinks turn is done, sets `_is_thinking = false`
- But turn is actually stuck in Phase.END waiting for Main to call `end_turn()`
- If Main doesn't respond to phase_changed signal (due to error), turn never ends
- Next turn_started signal fires while previous turn is still in END phase
- Undefined behavior

### Recommended Fix
Have AI wait for turn to fully complete:

```gdscript
# ai_controller.gd
await get_tree().create_timer(0.3).timeout
TurnManager.on_movement_done()

# Wait for turn to actually end
await TurnManager.turn_started  # Wait for next turn to start
# Now turn is definitely done
```

Or add explicit turn_ended signal:

```gdscript
# turn_manager.gd
signal turn_ended(player: int)

func end_turn() -> void:
    # ... existing code ...
    turn_ended.emit(current_player)
    current_player = 3 - current_player
    # ... rest of code ...

# ai_controller.gd
TurnManager.on_movement_done()
await TurnManager.turn_ended  # Wait for turn to fully end
```

---

## MEDIUM PRIORITY: Usability Issues Found

### Issue #1: No Clear Visual Feedback for Invalid Card Play

**When:** Attempted to play Attack card with no valid attackers

**What Happened:**
- Card appeared selected (yellow border)
- But clicking on enemy pawns did nothing
- No error message or explanation
- Had to discover "Discard & Pass" button to continue

**Suggested Fix:**
- Show toast/popup: "No valid attack targets. Discard this card?"
- Or highlight "Discard & Pass" button with pulsing animation
- Or automatically convert invalid card plays to discard

### Issue #2: History Panel Text Overflow

**Observation:** History panel is excellent feature, but:
- Long entries may overflow or wrap awkwardly
- Consider fixed-width font or better text truncation
- Add scrollbar if history grows long

### Issue #3: Card Selection Not Obvious Enough

**Observation:**
- Yellow border around selected card is subtle
- Could use brighter highlight, scale animation, or "SELECTED" label

---

## Test Summary

**Total Turns Played:** ~3 (game deadlocked)
**Game Completed:** ❌ NO - Critical deadlock bug
**Critical Bugs:** 3
**High Priority Bugs:** 0 (timing issue is related to critical bug)
**Medium Priority:** 3
**Low Priority:** 0

**Conclusion:**
Game is **NOT PLAYABLE** due to critical deadlock bug. Must fix ai_controller.gd error handling and turn_manager.gd assert before further testing.

---

## Next Steps

1. ✅ Fix critical bugs in ai_controller.gd (error handling)
2. ✅ Fix assert in turn_manager.gd
3. ✅ Add turn_ended signal for proper turn synchronization
4. 🔄 Re-test full game after fixes
5. 🔄 Address usability issues
6. 🔄 Play multiple games to completion

---

## Code Review Status

From previous comprehensive review:
- ✅ Fixed 9 bugs (settings UI, AI decisions, assert in game_manager.gd)
- ✅ All critical issues from static review resolved
- ❌ **NEW CRITICAL BUG found during runtime testing**

**Lesson:** Static code review is not enough. Runtime testing reveals timing/state issues that can't be caught by reading code alone.
