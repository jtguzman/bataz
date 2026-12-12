# Tutorial System Testing Checklist

## Prerequisites
- Godot 4.6.1 editor must be open with project loaded
- All new files are in place and scripts compile without errors
- No syntax errors in puzzle resource files

---

## Test Plan

### Phase 1: Basic Integration Test
**Goal**: Verify system doesn't crash

1. **Launch Godot Editor**
   - Open project at `/home/jtguzman/Documents/games/bataz`
   - Check Output console for any script compilation errors
   - Verify no errors on startup

2. **Check Autoloads**
   - Go to Project → Project Settings → Autoload
   - Verify `PuzzleProgress` is listed
   - Check Script path: `res://scripts/tutorial/puzzle_progress.gd`

3. **Verify Resource Files**
   - Navigate to `res://resources/puzzles/` in FileSystem
   - Verify all 12 beginner_XX.tres files exist
   - Click on `beginner_01.tres`
   - In Inspector, verify all properties are set correctly
   - Check `board_state` has Vector2i(2, 5): 1
   - Check `victory_type` = 3 (POSITION_REACHED)

### Phase 2: Lobby Integration Test
**Goal**: Verify UI appears and puzzle selection works

1. **Run Game**
   - Press F5 or click Play button
   - Lobby scene should load with capybaras

2. **Check Tutorial Button**
   - Verify "Tutorial Puzzles" button appears in menu
   - Button should be between "Play Online" and separator

3. **Open Puzzle Selection**
   - Click "Tutorial Puzzles" button
   - Puzzle selection UI should appear with dark backdrop
   - Should show "Tutorial Puzzles" title
   - Should show "Beginner (12 puzzles)" button
   - Intermediate and Advanced buttons should be disabled

4. **Open Beginner Tier**
   - Click "Beginner (12 puzzles)" button
   - Should show grid of 12 puzzle buttons
   - Puzzle 1 should be unlocked (no lock icon)
   - Puzzles 2-12 should show 🔒 (locked)
   - Progress should show "0/12 completed • 0★ total"

5. **Select Puzzle 1**
   - Click puzzle button "1"
   - Game scene should load
   - Music should play

### Phase 3: Puzzle 1 Playthrough Test
**Goal**: Complete first puzzle end-to-end

**Expected State**:
- Board shows single pawn at (2,5) - row 6, column 3
- Objective panel shows "Puzzle: First Steps"
- Objective: "Move your pawn one space forward"
- Turn label: "Turn: 1 / 1"
- Hand shows 1 green MOVEMENT card
- "Show Hint" button visible
- "Restart" button (top-right)
- "Back to Menu" button (top-right)

**Actions**:
1. **Initial State Check**
   - Verify board renders with 1 blue pawn at (2,5)
   - Verify no red pawns
   - Verify objective panel shows correctly

2. **Request Hint**
   - Click "Show Hint" button
   - Popup should appear with hint text
   - Close popup

3. **Play Movement Card**
   - Click green MOVEMENT card in hand
   - Card should be played automatically (1 point fixed)
   - Movement phase should activate

4. **Select Pawn**
   - Click the pawn at (2,5)
   - Pawn should highlight/select
   - Adjacent cells should highlight

5. **Move Pawn**
   - Click adjacent cell (3,4) - one space diagonally forward-right
   - Pawn should move to (3,4)
   - **EXPECTED**: Victory should trigger
   - Victory screen should appear: "Puzzle Complete! 3 ★" (if no hints, within turn limit)
   - After 2 seconds, should return to lobby

6. **Verify Progress**
   - Back in lobby, click "Tutorial Puzzles" again
   - Click "Beginner (12 puzzles)"
   - Puzzle 1 should show "1\n★★★" (3 stars)
   - Puzzle 2 should now be unlocked (no lock)
   - Progress: "1/12 completed • 3★ total"

### Phase 4: Puzzle 2 Test (Sequential Movement)
**Goal**: Test multi-step movement

**Expected State**:
- Board shows single pawn at (2,5)
- Hand shows 1 MOVEMENT card
- Movement points: 2 (fixed)
- Victory: Reach (2,3) - two spaces forward

**Actions**:
1. Play MOVEMENT card
2. Click pawn at (2,5)
3. Move to (2,4) - one space forward
4. Movement points: 1 remaining
5. Click pawn again at (2,4)
6. Move to (2,3) - one space forward
7. **EXPECTED**: Victory triggers

### Phase 5: Puzzle 3 Test (First Attack)
**Goal**: Test attack flow with fixed rolls

**Expected State**:
- Board shows P1 pawn at (2,4), P2 pawn at (3,3)
- Hand shows 1 red ATTACK card
- Fixed attack roll: 4

**Actions**:
1. Play ATTACK card
2. Click P1 pawn at (2,4)
3. Enemy at (3,3) should highlight
4. Click enemy at (3,3)
5. Attack should execute with roll=4 (auto-win)
6. Enemy pawn should be removed
7. **EXPECTED**: Victory triggers

### Phase 6: Restart Test
**Goal**: Verify restart functionality

1. Load any puzzle (e.g., Puzzle 1)
2. Click "Restart" button
3. Board should reset to initial state
4. Turn counter should reset
5. Hints should remain available (not reset)
6. Can complete puzzle normally

### Phase 7: Hint System Test
**Goal**: Verify progressive hints

1. Load Puzzle 1
2. Click "Show Hint" - should show hint 1
3. Click "Restart"
4. Let turn limit expire (do nothing for 1 turn)
5. Should show failure message
6. Hint 2 should auto-unlock
7. Click "Show Hint" - should show hint 2

### Phase 8: Progress Persistence Test
**Goal**: Verify progress saves across sessions

1. Complete Puzzle 1 (get 3 stars)
2. Complete Puzzle 2 (get any stars)
3. Close game (F8 or stop)
4. Relaunch game (F5)
5. Go to Tutorial Puzzles → Beginner
6. Verify Puzzle 1 shows 3 stars
7. Verify Puzzle 2 shows stars
8. Verify Puzzle 3 is unlocked
9. Verify progress count is correct

---

## Known Issues to Watch For

### Critical (Blockers)
- [ ] **Scripts don't compile**: Check Output for errors
- [ ] **Puzzle resources don't load**: Check paths in puzzle_manager.gd
- [ ] **Victory never triggers**: Check victory condition logic in puzzle_manager.gd
- [ ] **Game crashes on puzzle load**: Check board_state initialization

### High Priority
- [ ] **Fixed dice rolls don't work**: Verify TurnManager.fixed_attack_roll is used
- [ ] **Defense puzzles don't work**: Puzzles 5, 6, 11 may need special handling
- [ ] **Progress doesn't save**: Check PuzzleProgress autoload is registered
- [ ] **Hints don't appear**: Check puzzle_ui.gd signal connections

### Medium Priority
- [ ] **Turn counter doesn't update**: Check turn_ended callback
- [ ] **Locked puzzles can be clicked**: Check is_puzzle_unlocked logic
- [ ] **Stars don't calculate correctly**: Check star rating formula
- [ ] **Back button doesn't work**: Check scene transition

### Low Priority (Polish)
- [ ] UI positioning incorrect on different resolutions
- [ ] Hint popup styling needs improvement
- [ ] Victory screen too plain
- [ ] No sound effects

---

## Debug Commands (For Console)

If testing reveals issues, use these commands in Godot's debug console:

```gdscript
# Check if PuzzleProgress loaded
print(PuzzleProgress.completed_puzzles)

# Manually mark puzzle complete
PuzzleProgress.mark_completed("beginner_01", 3)

# Reset all progress
PuzzleProgress.reset_progress()

# Check current game mode
print(GameConfig.game_mode)
print(GameConfig.current_puzzle_id)

# Load puzzle directly (in game scene)
if has_node("PuzzleManager"):
    $PuzzleManager.load_puzzle("beginner_01")
```

---

## Success Criteria

### Minimum Viable (MVP)
- ✅ Puzzles 1-3 can be completed end-to-end
- ✅ Progress saves and persists
- ✅ Unlock system works (complete 1 → unlock 2)
- ✅ Victory detection works correctly
- ✅ Can restart puzzles
- ✅ Can return to lobby

### Full Success
- ✅ All 12 beginner puzzles work correctly
- ✅ Hints appear and work as expected
- ✅ Star ratings calculate correctly
- ✅ Fixed dice rolls work in attack puzzles
- ✅ Turn limits enforced properly
- ✅ No crashes or errors in any flow

### Excellence
- ✅ UI is polished and responsive
- ✅ Transitions are smooth
- ✅ All victory types work (not just ELIMINATE_ALL)
- ✅ Defense phase puzzles work correctly
- ✅ Progress tracking is accurate
- ✅ Hints unlock automatically on failure

---

## Fixes Required (Pre-Testing)

### Before First Test
1. ✅ Fixed dice rolls integrated in TurnManager
2. ✅ PuzzleProgress registered as autoload
3. ✅ All puzzle resources created
4. ✅ Lobby button added
5. ✅ Puzzle UI builds fallback UI

### If Basic Tests Fail
1. Check `board.render_board()` accepts Dictionary parameter
2. Verify CardType enum values match (0=MOV, 1=ATK, 2=DEF)
3. Check victory condition types match enum values
4. Verify scene transitions don't break signals

### If Advanced Tests Fail
1. Defense phase puzzles may need `pending_attack` setup
2. Multi-turn puzzles may need turn tracking fix
3. Formation puzzles may need adjacency calculation fix
4. Position puzzles may need coordinate system validation

---

## Post-Testing Action Items

After completing testing, create issues for:
1. Any critical bugs found
2. Missing features discovered
3. Polish improvements needed
4. UX pain points identified

Then proceed with:
- Phase 4: Create intermediate puzzles (if basic system works)
- Phase 5: Add victory animations and polish
- Phase 6: Final documentation update

---

## Test Results Template

```
Date: 
Tester: 
Godot Version: 4.6.1

Phase 1 (Integration): [ PASS / FAIL ]
  - Scripts compile: [ YES / NO ]
  - Autoloads registered: [ YES / NO ]
  - Resources load: [ YES / NO ]
  Notes: 

Phase 2 (Lobby UI): [ PASS / FAIL ]
  - Tutorial button appears: [ YES / NO ]
  - Puzzle selection opens: [ YES / NO ]
  - Grid shows correctly: [ YES / NO ]
  Notes: 

Phase 3 (Puzzle 1): [ PASS / FAIL ]
  - Puzzle loads: [ YES / NO ]
  - Movement works: [ YES / NO ]
  - Victory triggers: [ YES / NO ]
  - Returns to lobby: [ YES / NO ]
  Notes: 

Phase 4 (Puzzle 2): [ PASS / FAIL ]
  Notes: 

Phase 5 (Puzzle 3): [ PASS / FAIL ]
  Notes: 

Phase 6 (Restart): [ PASS / FAIL ]
  Notes: 

Phase 7 (Hints): [ PASS / FAIL ]
  Notes: 

Phase 8 (Persistence): [ PASS / FAIL ]
  Notes: 

Overall Result: [ PASS / FAIL / PARTIAL ]
Blocking Issues: 
Next Steps: 
```
