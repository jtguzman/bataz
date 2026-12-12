# Launch Checklist — Bataz Steam Release

> Priority levels: **P0** (must-have), **P1** (should-have), **P2** (nice-to-have)

---

## 🎨 VISUAL POLISH — P0

### Art Direction
- [ ] Choose cohesive theme (medieval / sci-fi / abstract / animal)
- [ ] Replace circle pawns with character sprites (8 frame variants min)
- [ ] Design 3 card faces (Movement, Attack, Defense) with icons
- [ ] Replace checkerboard with themed board tiles
- [ ] Custom UI skin (buttons, panels, fonts match theme)

### Animation & VFX
- [ ] Pawn movement (smooth slide, not teleport)
- [ ] Attack/defense combat sequence (lunge + react)
- [ ] Card play animation (hand → center → fade)
- [ ] 3D dice tumble (1–2s roll ceremony)
- [ ] Particle effects (movement trails, attack impacts, death)
- [ ] Screen shake on hit/death
- [ ] Victory screen with stats + confetti

**Estimated time:** 6 weeks (with artist)

---

## 🎮 GAMEPLAY DEPTH — P0 for AI, P1 for rest

### Game Modes
- [ ] **AI opponent** — 3 difficulties (Easy: random, Medium: greedy, Hard: minimax)
- [ ] **Campaign/Puzzle mode** — 10 scenarios with 3-star ratings
- [ ] **Online multiplayer** — WebSocket relay (design exists, needs implementation)
- [ ] **Custom match setup** — Board size, pawn count, deck composition, time limit

### Balance & Feel
- [ ] Dice probability tooltips (show % before roll)
- [ ] Undo last move (within current turn)
- [ ] Replay system (save match as JSON, playback at 2x)

**Estimated time:** 4 weeks AI + 3 weeks online + 2 weeks puzzles

---

## 📚 ONBOARDING — P0

### Tutorial
- [ ] 5-step interactive tutorial (skip if returning player)
  1. Play Movement card → roll → move pawn
  2. Attack enemy → explain adjacency bonus
  3. Defend against attack → play Defense or Pass
  4. Strategic positioning → show 2 allies = 1d8
  5. Win by eliminating all enemy pawns

### Help Systems
- [ ] Hover tooltips (card → die range, pawn → ally count)
- [ ] Redesign How to Play overlay (visual diagrams, searchable tabs)
- [ ] Context-sensitive hints ("Your pawn has 2 adjacent allies → 1d8 attack!")

**Estimated time:** 2 weeks

---

## 🔊 AUDIO & JUICE — P0

### Sound Effects
- [ ] Card play (thwap)
- [ ] Dice roll (tumble sound, pitch varies by die size)
- [ ] Attack hit (impact, louder for crits)
- [ ] Defense block (clang or energy hum)
- [ ] Pawn death (theme-appropriate)
- [ ] Movement (footstep/whoosh)
- [ ] Turn transition (orchestral hit)
- [ ] Victory fanfare (10s triumphant theme)

### Music
- [ ] Main menu theme
- [ ] In-game adaptive layers (calm → tense → final battle)

**Estimated time:** 3 weeks (with sound designer)

---

## ⚙️ SETTINGS & UX — P0

### Settings Menu
- [ ] Audio sliders (Master, Music, SFX)
- [ ] Graphics options (Fullscreen, VSync, Resolution)
- [ ] Gameplay tweaks (Animation speed, Confirm actions toggle)
- [ ] Accessibility (Colorblind modes, High contrast, Text size)

### Core UX
- [ ] Pause menu (Resume, Settings, How to Play, Forfeit, Quit)
- [ ] Keybinds (1–4 play card, Space confirm, Esc pause, Z undo)
- [ ] Auto-save every turn → "Resume match?" on relaunch

**Estimated time:** 2 weeks

---

## 🎖️ STEAM INTEGRATION — P0

### Steamworks SDK
- [ ] Integrate GodotSteam plugin
- [ ] 15–20 achievements:
  - First Blood, Tactical Genius, Against All Odds
  - Dice Master (roll nat 20), Defender (block 10 attacks)
  - Speedrun (<10 turns), Campaign Complete, Daily Streak
- [ ] Cloud saves (progress, stats, settings)
- [ ] Steam Input (controller support for Steam Deck)
- [ ] Rich Presence ("In match — 5 pawns vs 3, Turn 12")

**Estimated time:** 2 weeks

---

## 🚀 PERFORMANCE & STABILITY — P0

### Testing
- [ ] Profile on Steam Deck (60 FPS @ 720p)
- [ ] Profile on low-end PC (Intel integrated graphics 2015)
- [ ] Profile on mid-range Android (Snapdragon 660, 30 FPS)
- [ ] 100 AI vs AI stress test (no softlocks)
- [ ] Online reconnect handling (disconnect mid-match)

### Monitoring
- [ ] Crash reporting (Sentry or similar)
- [ ] Analytics (match completion rate, average duration, drop-off points)
- [ ] Memory usage <200MB

**Estimated time:** 3 weeks

---

## 📣 MARKETING ASSETS — P0

### Steam Store Page
- [ ] 5 capsule images (header, main, small, hero, library)
- [ ] 5 screenshots:
  1. Dramatic combat (d12 roll in action)
  2. Full board mid-game
  3. Dice roll closeup
  4. Victory screen
  5. Puzzle/tutorial mode
- [ ] 60–90s trailer (hook → loop → features → CTA)
- [ ] Store description ("Easy to learn, hard to master")
- [ ] Tags (Strategy, Turn-Based, Board Game, Tactical, Dice, Multiplayer)

### Community
- [ ] Discord server (#announcements, #feedback, #bug-reports)
- [ ] Weekly devlog (TikTok/Twitter/YouTube)
- [ ] Closed beta (100 keys, 4 weeks before launch)
- [ ] Press kit (game copy + screenshots + fact sheet)

**Estimated time:** 2 weeks assets + ongoing community

---

## 📊 METRICS TO TRACK (Post-Launch)

- **Refund rate** — Target <10% (Steam average is ~5–15%)
- **Session length** — Target 15–20 minutes average
- **Tutorial completion** — Target >70%
- **Day 1 retention** — Target >40%
- **Day 7 retention** — Target >20%
- **Wishlist → purchase conversion** — Target >20%

---

## 💰 LAUNCH PRICING

**Base game:** $6.99 (10% launch discount → $5.99 first week)

**Justification:** Higher than mobile ($0–2.99), lower than premium tactics ($14.99+). Room for sales.

---

## 🚦 GO / NO-GO

**Must have before launch:**
- ✅ AI opponent (all 3 difficulties functional)
- ✅ Interactive tutorial (tested with non-gamers)
- ✅ All placeholder art replaced (cohesive visual identity)
- ✅ Sound effects + music (core actions have audio)
- ✅ Settings menu (audio, graphics, basic accessibility)
- ✅ Steam achievements (15 minimum)
- ✅ Trailer + 5 screenshots (store page complete)
- ✅ Zero known hard crashes (100+ hours playtesting)

**Can ship as post-launch updates:**
- Online multiplayer (Month 2)
- Campaign/puzzle mode (Month 1)
- Ranked mode (Month 6)
- DLC content (Month 6)

---

## ⏱️ TIMELINE ESTIMATE

**Solo developer:** ~15–18 months full-time
**Small team (3):** ~6 months full-time

**Critical path:**
1. Art direction + asset creation (6 weeks) — BLOCKS EVERYTHING
2. AI implementation (4 weeks) — BLOCKS solo mode
3. Tutorial + onboarding (2 weeks) — BLOCKS retention
4. Polish + juice (3 weeks) — BLOCKS "feel"
5. Steam integration (2 weeks) — BLOCKS launch
6. Testing + optimization (3 weeks) — BLOCKS stability
7. Marketing prep (2 weeks) — BLOCKS visibility

**Parallelizable:**
- Online MP (3 weeks) — separate track
- Puzzle mode (2 weeks) — separate track
- Sound design (3 weeks) — parallel with polish

---

## 🎯 COMPETITIVE POSITIONING

**"Quick tactical duels with dice-driven combat — chess meets backgammon"**

| Strength | Weakness |
|---|---|
| Fast matches (10–15 min) | Less depth than Into the Breach |
| Easy rules, hard mastery | Dice RNG may frustrate some |
| Direct PvP tension | No roguelike variety like Slay the Spire |
| Accessible price point | Unknown IP, no existing fanbase |

**Marketing angle:** "Perfect information meets calculated risk. Out-think your opponent or trust the dice."

---

## 📋 NEXT ACTIONS (Priority Order)

1. **Define art direction** — Mood board, theme, concept art (Week 1)
2. **Commission artist** — Pawn sprites, card art, board tiles (Week 2–7)
3. **Build AI (Easy)** — Functional solo mode MVP (Week 3–4)
4. **Interactive tutorial** — 5-step flow + tooltips (Week 5–6)
5. **Sound design** — Core SFX + music (Week 7–9)
6. **Steam integration** — SDK + achievements (Week 10–11)
7. **Polish pass** — Animations, particles, juice (Week 12–14)
8. **Testing sprint** — Performance, crashes, balance (Week 15–17)
9. **Marketing assets** — Trailer, screenshots, store page (Week 18–19)
10. **Closed beta** — 100 testers, feedback iteration (Week 20–21)
11. **Launch** — Press outreach, community hype (Week 22)

---

**Last updated:** 2026-03-30
