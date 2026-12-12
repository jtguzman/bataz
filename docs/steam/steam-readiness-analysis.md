# Steam Readiness Analysis — Bataz

> Created: 2026-03-30
> Status: Product evaluation for Steam publication

---

## Executive Summary

**Current State:** Functional prototype with complete core mechanics (turn system, cards, dice-based combat, hot-seat multiplayer). UI is utilitarian. Graphics are programmer art. No tutorial, settings, or retention features.

**Target:** Simple but polished tactical game on Steam — think "Into the Breach meets a board game". Price point: $4.99–$9.99.

**Gap:** ~3–6 months of work across visual polish, UX refinement, online multiplayer, Steam integration, and content depth.

---

## Critical Path — Must-Have for Launch

### 1. Visual Identity & Art Direction

**Problem:** Current visuals are placeholder (colored circles for pawns, solid color buttons for cards, checkerboard grid). No thematic cohesion.

**Target:** Cohesive art style that communicates game state at a glance and creates visual appeal for Steam store page.

**Required:**
- [ ] **Art style definition** — Choose theme (medieval fantasy, sci-fi, abstract/minimalist, animals/creatures). Consider: what makes pawns memorable? What makes cards feel tactile?
- [ ] **Pawn sprites** — Replace circles with character sprites (8 frames min: idle, 8-direction movement preview). Consider: silhouette recognition, team colors clearly distinguishable.
- [ ] **Card art** — Each card type needs distinct visual:
  - Movement: icon + flavor (boot, compass, wind)
  - Attack: weapon/strike visual (sword, claw, energy blast)
  - Defense: shield/barrier visual
  - Consider: card backs, wear/shuffle animations
- [ ] **Board theme** — Replace flat checkerboard with themed tiles (stone, grass, hex-tech, etc.). Subtle texture, not distracting.
- [ ] **UI skinning** — Custom button styles, panel backgrounds, font choices. Match game theme.
- [ ] **Particle effects** — Movement trails, attack impacts, defense shields, dice roll sparkles, pawn death effects.
- [ ] **Animations:**
  - Pawn movement (smooth slide, not teleport)
  - Attack/defense (attacker lunges, defender reacts)
  - Card play (card flies from hand to center, expands, then fades)
  - Dice roll (3D dice tumble animation, not instant result)
  - Turn transition (screen flip is good, add visual flair)

**Benchmark:** Look at Slay the Spire (card polish), Into the Breach (board clarity), Dicey Dungeons (dice joy).

**Priority:** P0 — Steam's algorithm favors games with strong visual hooks. First screenshot must communicate game feel.

---

### 2. Onboarding & Tutorial

**Problem:** New players see the board with no guidance. Game rules are complex (3 card types, die scaling, adjacency bonuses, defense timing).

**Target:** Player understands core loop within 5 minutes without reading external docs.

**Required:**
- [ ] **Interactive tutorial** — 5-step guided experience:
  1. "Play a Movement card" → Roll dice → Move 1 pawn
  2. "Attack an enemy" → Explain adjacency bonus → Roll attack
  3. "Defend!" → Opponent attacks you → Play Defense card or Pass
  4. "Strategic positioning" → Show how 2 adjacent allies boost die to 1d8
  5. "Win condition" → Eliminate all enemy pawns
- [ ] **Tooltips** — Hover over any card → show die range based on current board state. Hover over pawn → show adjacent ally count.
- [ ] **First-time flow** — On first launch, automatically start tutorial (skippable).
- [ ] **How to Play overlay** — Currently exists, needs redesign:
  - Visual diagrams (not just text)
  - Searchable/tabbed (Movement, Attack, Defense, Dice)
  - Accessible mid-game (pause menu)

**Priority:** P0 — Steam's refund window is 2 hours. If players bounce in first 10 minutes, retention is dead.

---

### 3. Game Modes & Replay Value

**Problem:** Only 1v1 hot-seat exists. No single-player, no AI, no progression, no variety.

**Target:** 3 modes minimum. Players should feel "one more match" pull.

**Required:**
- [ ] **AI opponent** (solo mode) — 3 difficulty levels:
  - Easy: Random valid moves
  - Medium: Greedy heuristic (maximize adjacent allies, prioritize attacks when safe)
  - Hard: Minimax 2-ply lookahead (or Monte Carlo Tree Search if performance allows)
- [ ] **Campaign / Puzzle mode** — 10–20 preset scenarios:
  - "Eliminate 3 pawns in 4 turns"
  - "Win with only 2 pawns remaining"
  - "Survive 5 turns against 8 enemies"
  - Unlocks sequentially, rewards stars (3-star rating per puzzle)
- [ ] **Custom match setup** — Before game starts:
  - Board size (6×6, 8×8, 10×10)
  - Pawn count per side (4, 6, 8, 10)
  - Deck composition (more Movement? All Attack?)
  - Time limit per turn (blitz mode: 30s per turn)
- [ ] **Online multiplayer** — WebSocket relay (design already exists in `docs/plans/2026-03-08-multiplayer-relay-design.md`):
  - Matchmaking: room code system (4-letter codes)
  - Reconnection handling
  - Spectator mode (optional, nice-to-have)
- [ ] **Daily challenge** — 1 puzzle per day, shared across all players. Leaderboard for fastest completion.

**Priority:** P0 for AI (solo mode is essential). P1 for online (can launch without it if hot-seat + AI exist). P2 for puzzles/daily.

---

### 4. Game Feel & Juice

**Problem:** Actions happen instantly with no feedback. Dice rolls are numbers. Wins feel flat.

**Target:** Every action feels satisfying. Dice rolls are exciting. Wins feel earned.

**Required:**
- [ ] **Screen shake** — On attack hit, on pawn death.
- [ ] **Slow-motion** — Final blow that wins the game slows to 50% speed for 0.5s.
- [ ] **Sound design:**
  - Card play: satisfying "thwap"
  - Dice roll: tumble sound (pitch varies by die size)
  - Attack hit: impact (different per die result — d20 crit is louder)
  - Defense block: metallic clang or energy hum
  - Pawn death: appropriate to theme (fantasy: sword clash, sci-fi: explosion)
  - Movement: light footstep or whoosh
  - Turn transition: dramatic orchestral hit
  - Victory fanfare: triumphant theme (10s)
- [ ] **Music layers** — Adaptive music:
  - Calm layer: when 6+ pawns per side remain
  - Tense layer: when either side has ≤3 pawns
  - Final battle: when either side has 1 pawn
- [ ] **Dice roll ceremony** — 3D dice tumble animation (1–2s), result appears with particle burst.
- [ ] **Combat animation** — Attacker pawn lunges toward defender, freeze-frame on contact, damage number floats up.
- [ ] **Victory screen** — Full-screen overlay with:
  - Winner announcement
  - Match stats (turns taken, cards played, pawns lost)
  - Rematch / Return to Menu buttons
  - Optional: confetti particles, champion pose animation

**Priority:** P0 for sound + dice animation. P1 for everything else.

---

### 5. Settings & Accessibility

**Problem:** No settings menu. No volume control. No keybinds. No accessibility options.

**Target:** Players can configure game to their preferences.

**Required:**
- [ ] **Settings menu:**
  - Audio: Master, Music, SFX sliders
  - Graphics: Fullscreen toggle, VSync, resolution dropdown
  - Gameplay: Animation speed (0.5x, 1x, 2x), confirm actions toggle
  - Accessibility: Colorblind modes (deuteranopia, protanopia, tritanopia), high contrast mode, text size
- [ ] **Keybinds** — Rebindable keyboard shortcuts:
  - 1–4: Play card from hand
  - Space: End turn / Confirm
  - Esc: Pause / Back
  - Z: Undo last move (within current turn)
- [ ] **Pause menu** — Mid-game menu:
  - Resume, Settings, How to Play, Forfeit, Quit to Menu
- [ ] **Save/load** — Auto-save match state every turn. On relaunch, offer "Resume match?"

**Priority:** P0 for settings + pause. P1 for keybinds/undo. P2 for colorblind modes.

---

### 6. Steam Integration

**Problem:** No Steamworks SDK integration. Can't launch on Steam without it.

**Target:** Full Steam feature set — achievements, cloud saves, leaderboards.

**Required:**
- [ ] **Steamworks SDK** — Integrate via GDExtension or GodotSteam plugin.
- [ ] **Achievements** — 15–20 achievements:
  - "First Blood" — Win your first match
  - "Tactical Genius" — Win with all 8 pawns alive
  - "Against All Odds" — Win with only 1 pawn remaining
  - "Dice Master" — Roll a natural 20 on a d20
  - "Defender" — Block 10 attacks with Defense cards
  - "Speedrun" — Win in under 10 turns
  - "Campaign Complete" — Finish all puzzle scenarios
  - "Daily Streak" — Complete 7 daily challenges in a row
- [ ] **Cloud saves** — Sync player progress (campaign unlocks, stats, settings) via Steam Cloud.
- [ ] **Leaderboards** — Per puzzle scenario: fastest completion time.
- [ ] **Steam Input** — Controller support (Xbox, PlayStation, Steam Deck):
  - D-pad/stick: Navigate board
  - A/X: Select pawn, play card
  - B/Circle: Cancel
  - Start: Pause
- [ ] **Rich Presence** — Show in Steam friends list: "In match — 5 pawns vs 3 pawns, Turn 12"
- [ ] **Trading cards** (optional, nice-to-have) — 5 card set featuring key game art.

**Priority:** P0 for SDK + achievements. P1 for cloud saves. P2 for leaderboards/controller/cards.

---

### 7. Performance & Stability

**Problem:** Not tested on low-end hardware or mobile devices. No crash reporting. No analytics.

**Target:** 60 FPS on Steam Deck, 30 FPS on 5-year-old Android phones. Zero hard crashes.

**Required:**
- [ ] **Performance profiling:**
  - Test on Steam Deck (720p, 15W TDP)
  - Test on Intel integrated graphics (2015 laptop)
  - Test on mid-range Android (Snapdragon 660)
  - Optimize: Reduce draw calls, batch sprite rendering, cull offscreen nodes
- [ ] **Memory usage** — Keep under 200MB RAM (mobile constraint).
- [ ] **Crash reporting** — Integrate Sentry or similar. Track:
  - Crash logs with stack traces
  - Session length
  - Device specs
- [ ] **Analytics** — Track (respecting privacy):
  - Match completion rate
  - Average match duration
  - Drop-off points (tutorial steps, campaign puzzles)
  - Card play frequency (is Defense underused?)
- [ ] **Testing:**
  - 100 AI vs AI matches (ensure no softlocks)
  - Stress test: 1000 turns in a single match
  - Network flakiness: Disconnect/reconnect during online match

**Priority:** P0 for profiling + crash reporting. P1 for analytics. P2 for stress tests.

---

## Important but Not Launch-Blocking

### 8. Meta-Progression & Retention

**Why:** Players should feel progress across matches, not just within them.

**Options:**
- [ ] **Cosmetics unlocks** — Earn by playing:
  - Pawn skins (knight, robot, animal variants)
  - Card backs (themes: fantasy, neon, wooden)
  - Board themes (forest, desert, cyberpunk)
- [ ] **Profile stats** — Lifetime tracking:
  - Matches played/won
  - Win streak (current + best)
  - Favorite card type
  - Highest d20 crit
- [ ] **Ranked mode** — ELO-based matchmaking:
  - Bronze → Silver → Gold → Platinum → Diamond
  - Season resets every 3 months
  - Rewards: exclusive cosmetics per rank

**Priority:** P1 for stats. P2 for cosmetics/ranked (can be post-launch update).

---

### 9. Spectator & Social Features

**Why:** Games that enable sharing/streaming get organic marketing.

**Options:**
- [ ] **Replay system** — Save match as JSON, replay at 2x speed. Share via code or file.
- [ ] **Streaming overlays** — Twitch integration:
  - Viewers vote on next move (democracy mode)
  - Overlay shows current hand, dice probabilities
- [ ] **Emotes** — In-match communication (good game, thinking, oops)
- [ ] **Friend invites** — Steam friends list integration: "Invite to match" button.

**Priority:** P2 (post-launch). Replay system is highest value here.

---

### 10. Content Expansion Hooks

**Why:** Plan for DLC/updates to extend tail revenue.

**Options:**
- [ ] **New card types** — E.g., "Swap" (teleport two pawns), "Freeze" (skip opponent's next turn)
- [ ] **New game modes** — E.g., "King of the Hill" (control center 4 tiles), "Assassination" (each side has 1 VIP pawn)
- [ ] **New board layouts** — E.g., obstacles, hazard tiles, choke points
- [ ] **Seasonal events** — Halloween: spooky theme, Christmas: winter board, etc.

**Priority:** P2 (design DLC pipeline before launch, ship DLC 3–6 months post-launch).

---

## Marketing & Store Presence

### 11. Steam Store Page Assets

**Required:**
- [ ] **Capsule images** — 5 sizes (header, main, small, hero, library). Must show gameplay clearly.
- [ ] **Screenshots** — 5 minimum:
  1. Dramatic combat moment (attacker rolling d12, defender reacting)
  2. Full board state mid-game (clear team positions, card hands visible)
  3. Dice roll closeup (emphasize dice mechanic)
  4. Victory screen (satisfying win moment)
  5. Puzzle mode or tutorial (show variety)
- [ ] **Trailer** — 60–90 seconds:
  - 0–10s: Hook (dramatic combat sequence)
  - 10–30s: Core loop (play card → resolve → draw)
  - 30–50s: Features (AI, online, puzzles)
  - 50–60s: Release date, wishlist CTA
- [ ] **Description** — Emphasize:
  - "Easy to learn, hard to master"
  - "Every match plays differently"
  - "Quick matches (10–15 minutes)"
- [ ] **Tags** — Strategy, Turn-Based, Board Game, Tactical, Dice, Multiplayer, Singleplayer, Controller Support

**Priority:** P0 — Store page is the funnel top. Bad page = no wishlists = no launch sales.

---

### 12. Community Building

**Why:** Launch day sales come from wishlists. Wishlists come from awareness.

**Options:**
- [ ] **Devlog series** — Weekly updates on TikTok/Twitter/YouTube:
  - "Here's how dice scaling works"
  - "Watch this comeback from 1 pawn vs 5"
  - Time-lapse of art creation
- [ ] **Closed beta** — 100 Steam keys to testers 4–6 weeks before launch. Gather feedback, build hype.
- [ ] **Press outreach** — Target indie game journalists (PC Gamer, Rock Paper Shotgun, Kotaku). Pitch: "Tactical chess meets dice poker."
- [ ] **Streamer kits** — Prepare key pack with game copy + overlay assets. Target small-to-mid streamers who play strategy games.
- [ ] **Discord server** — Pre-launch community hub. Channels: #announcements, #feedback, #strategy-discussion, #bug-reports.

**Priority:** P1 — Start 3 months before launch. Focus on devlogs + Discord.

---

## Quality Benchmarks (vs. Steam Competitors)

| Game | Price | What They Do Well | Where Bataz Can Compete |
|---|---|---|---|
| **Into the Breach** | $14.99 | Perfect information, deep tactics, amazing feedback | Simpler rules, faster matches, dice add excitement |
| **Slay the Spire** | $24.99 | Roguelike depth, card synergy, replay value | Direct PvP, no RNG card draw stress, board positioning |
| **Dicey Dungeons** | $14.99 | Dice manipulation is core joy, charming art | PvP instead of solo, tactical depth from positioning |
| **Armello** | $19.99 | Board game feel, beautiful art, online MP | Faster matches, clearer rules, no "kingmaker" issues |

**Target positioning:** "Quick tactical duels with dice-driven combat — chess meets backgammon."

---

## Estimated Timeline (3 Developers, Full-Time)

| Phase | Duration | Deliverables |
|---|---|---|
| **Art & Animation** | 6 weeks | Pawn sprites, card art, board theme, particles, animations |
| **Game Modes** | 4 weeks | AI (3 difficulties), 10 puzzle scenarios, custom match setup |
| **Polish & Juice** | 3 weeks | Sound effects, music layers, dice animations, screen shake, victory screen |
| **Onboarding** | 2 weeks | Interactive tutorial, tooltips, How to Play redesign |
| **Settings & UX** | 2 weeks | Settings menu, pause menu, keybinds, accessibility |
| **Steam Integration** | 2 weeks | Steamworks SDK, achievements, cloud saves, controller support |
| **Online Multiplayer** | 3 weeks | WebSocket relay server, lobby UI, matchmaking, reconnect handling |
| **Testing & Optimization** | 3 weeks | Performance profiling, crash testing, Steam Deck validation, analytics |
| **Marketing Assets** | 2 weeks | Trailer, screenshots, store page copy, presskit |
| **Closed Beta** | 2 weeks | 100 testers, feedback iteration, bug fixes |
| **Total** | **~6 months** | Launch-ready build |

**Solo developer:** Multiply by 2.5–3× → ~15–18 months realistic timeline.

---

## Monetization Strategy

### Base Game — $6.99 (launch discount: $5.99)

**Justification:**
- Comparable to Dicey Dungeons ($14.99) but simpler scope
- Higher than mobile games ($0–2.99) due to depth + online MP
- Room for sale pricing (50% off → $3.49 is impulse buy territory)

### DLC (Post-Launch, +6 months)

**"Bataz: Expansion Pack" — $2.99**
- 3 new card types
- 10 new puzzle scenarios
- 2 new board themes
- 1 new game mode (King of the Hill)

**"Bataz: Cosmetics Pack" — $1.99**
- 5 pawn skin sets
- 5 card back designs
- 3 board themes

### Free Updates (Retention)

- Monthly balance patches
- New daily challenges
- Seasonal events (cosmetic rewards)

**Projected Revenue (Conservative):**
- 5,000 units sold in first year @ $6.99 = $34,950 gross (before Steam's 30% cut = ~$24,465 net)
- 20% DLC attach rate = 1,000 units @ $2.99 = $2,990 gross (~$2,093 net)
- **Year 1 total: ~$26,558**

---

## Risks & Mitigation

| Risk | Impact | Mitigation |
|---|---|---|
| **"Too simple"** — players complain game is shallow | Low retention, bad reviews | Add puzzle mode (increases depth), AI difficulty curve, ranked mode |
| **"RNG feels bad"** — dice rolls swing games unfairly | Players feel skill doesn't matter | Show probabilities pre-roll, tutorial emphasizes positioning over luck, balance die ranges |
| **"No one to play with"** — online MP dead on launch | Game feels empty | Ensure AI is robust, hot-seat mode is polished, Discord community active |
| **Performance issues on Steam Deck** | Bad press, refunds | Test early, optimize aggressively, 30 FPS is acceptable for turn-based |
| **Clone appears before launch** | Market saturation | Strong art identity, faster development pace, community engagement |

---

## Go / No-Go Criteria

**Must have before Steam launch:**
- ✅ AI opponent (3 difficulties)
- ✅ Interactive tutorial
- ✅ Cohesive art style (all placeholder art replaced)
- ✅ Sound effects + music
- ✅ Settings menu (audio, graphics, accessibility basics)
- ✅ Steam achievements (15 minimum)
- ✅ Trailer + 5 screenshots
- ✅ Zero known hard crashes

**Can launch without (but plan for post-launch):**
- Online multiplayer (can ship as free update Month 2)
- Puzzle/campaign mode (can ship as free update Month 1)
- Ranked mode (Month 6+)
- DLC content (Month 6+)

---

## Next Steps

1. **Prioritize art direction** — Create mood board, choose theme, commission concept art.
2. **Build tutorial ASAP** — Onboarding makes or breaks retention. Test with non-gamers.
3. **Implement AI** — Start with Easy bot, iterate to Medium/Hard. Solo mode is critical.
4. **Prototype online MP** — Validate relay server works cross-platform before full integration.
5. **Start marketing now** — Devlogs, Twitter presence, Discord server. 3 months of visibility before launch.

---

**Bottom line:** Bataz has strong core mechanics. With 3–6 months of focused work on polish, onboarding, and content variety, it can be a $6.99 indie success story on Steam.
