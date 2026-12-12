# Steam Launch Readiness — Executive Summary

**Game:** Bataz — Tactical board game with dice-driven combat
**Target Platform:** Steam (Windows/Linux/Mac) + potential mobile port
**Target Price:** $6.99 (launch: $5.99)
**Target Audience:** Strategy fans, board game players, quick-match seekers
**Estimated Development:** 6 months (team of 3) or 15–18 months (solo)

---

## Current State ✅

**COMPLETE:**
- Core mechanics (turn system, 3 card types, dice scaling, combat)
- Hot-seat local multiplayer (2 players, 1 device)
- Basic UI (hand display, dice results, turn history)
- Audio system (music + SFX exist, basic implementation)
- Board rendering (8×8 grid, pawn visuals)
- Placement phase, selective discard, defense system

**Prototype is fully playable.** All game rules implemented and functional.

---

## Critical Gaps ❌

| Category | Status | Risk Level |
|---|---|---|
| **Visual Identity** | Programmer art only | 🔴 HIGH |
| **Onboarding** | No tutorial, complex rules | 🔴 HIGH |
| **Solo Mode** | No AI opponent | 🔴 HIGH |
| **Polish** | No animations, instant feedback | 🟡 MEDIUM |
| **Steam Integration** | No Steamworks SDK | 🔴 HIGH |
| **Performance** | Untested on low-end / mobile | 🟡 MEDIUM |
| **Marketing** | No trailer, screenshots, store page | 🔴 HIGH |

---

## The 7 Must-Have Improvements

### 1. **Art Direction & Visuals** — 6 weeks
Replace all placeholder art. Choose theme (fantasy/sci-fi/abstract). Character sprites for pawns, illustrated cards, themed board tiles, UI skin. Add animations (movement, combat, dice rolls) and particle effects.

**Why critical:** Steam's algorithm rewards visual appeal. First screenshot determines wishlist conversion.

---

### 2. **AI Opponent** — 4 weeks
Implement 3 difficulty levels (Easy: random moves, Medium: greedy heuristic, Hard: minimax). Solo mode is non-negotiable — not everyone has a friend to play hot-seat.

**Why critical:** Without AI, game only works for 2-player households. Steam expects solo content.

---

### 3. **Interactive Tutorial** — 2 weeks
5-step guided flow teaching Movement → Attack → Defense → Adjacency → Win condition. Tooltips showing die ranges and strategic hints. Redesigned How to Play overlay with visual diagrams.

**Why critical:** Refund window is 2 hours. Players who don't "get it" in 10 minutes will bounce.

---

### 4. **Game Feel & Juice** — 3 weeks
Sound effects for every action (card play, dice roll, attack, defense, death, victory). 3D dice tumble animation. Combat sequences (attacker lunges, defender reacts). Screen shake. Victory screen with stats. Adaptive music layers.

**Why critical:** Games with satisfying feedback get positive reviews. Instant actions feel cheap.

---

### 5. **Settings & UX** — 2 weeks
Settings menu (audio sliders, graphics options, accessibility toggles). Pause menu. Keybinds. Auto-save/resume. Undo last move. Animation speed control.

**Why critical:** Players expect configurability. Missing volume control = instant bad review.

---

### 6. **Steam Integration** — 2 weeks
Steamworks SDK via GodotSteam plugin. 15–20 achievements (First Blood, Tactical Genius, Dice Master, etc.). Cloud saves. Controller support (Steam Deck validation). Rich Presence.

**Why critical:** Can't launch on Steam without SDK. Achievements drive engagement and visibility.

---

### 7. **Marketing Assets** — 2 weeks
Trailer (60–90s, hook → loop → features). 5 screenshots showing combat, board state, dice, victory, variety. Store page copy emphasizing "easy to learn, hard to master." Capsule images for all sizes. Press kit.

**Why critical:** No visibility = no wishlists = no launch sales. Marketing is half the work.

---

## Optional (Post-Launch Updates)

- **Online multiplayer** — WebSocket relay (design ready, 3 weeks implementation)
- **Campaign/Puzzle mode** — 10 scenarios with star ratings (2 weeks)
- **Ranked mode** — ELO matchmaking (Month 6+)
- **DLC** — New card types, cosmetics, game modes (Month 6+)

These increase replay value but aren't launch-blocking. Ship base game first, iterate based on player feedback.

---

## Budget Estimate (Solo Dev Outsourcing)

| Task | Cost (USD) |
|---|---|
| **Character sprites** (16 frames: 8 P1 + 8 P2) | $500–800 |
| **Card art** (3 types × 2 variants = 6 illustrations) | $300–600 |
| **Board tiles + UI skin** | $200–400 |
| **Sound effects** (20 SFX) | $200–400 |
| **Music** (3 adaptive tracks) | $300–600 |
| **Trailer editing** (if outsourced) | $200–500 |
| **TOTAL** | **$1,700–3,300** |

Add $100 for Steam Direct fee. Budget $2,000–3,500 if outsourcing all creative work.

---

## Revenue Projection (Conservative)

**Year 1:**
- 5,000 units @ $6.99 = $34,950 gross
- After Steam cut (30%) = **$24,465 net**
- DLC attach (20%, 1,000 units @ $2.99) = **$2,093 net**
- **Total Year 1: ~$26,500**

**Break-even:** If solo dev invests $3,000 + 6 months opportunity cost ($30,000 @ $5k/mo freelance rate) = $33,000 total cost. Need 6,750 units sold to break even.

**Realistic for indie tactics game with good marketing:** Yes, if you hit visibility threshold (500+ wishlists pre-launch, streamer coverage, press mentions).

---

## Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Players find game too shallow | Medium | High | Add puzzle mode, AI difficulty curve, ranked |
| Dice RNG frustrates players | Medium | Medium | Show probabilities, emphasize positioning, balance |
| No one to play with online | High | Low | Strong AI + hot-seat mode, prioritize solo content |
| Clone beats you to market | Low | High | Fast execution, strong art identity, community |
| Poor Steam Deck performance | Medium | Medium | Early testing, target 30 FPS minimum for turn-based |

**Biggest risk:** Launching without marketing buildup. Solution: 3 months of devlogs, Discord community, closed beta before launch.

---

## Go / No-Go Checklist

**MUST HAVE (P0):**
- [ ] All placeholder art replaced (cohesive theme)
- [ ] AI opponent (3 difficulties, solo mode functional)
- [ ] Interactive tutorial (5 steps, tested with non-gamers)
- [ ] Sound effects + music (core actions have audio feedback)
- [ ] Settings menu (audio, graphics, basic accessibility)
- [ ] Steam SDK + achievements (15 minimum)
- [ ] Trailer + 5 screenshots (store page ready)
- [ ] Zero hard crashes (100+ hours playtesting)

**CAN SHIP WITHOUT (add post-launch):**
- Online multiplayer (Month 2 free update)
- Campaign mode (Month 1 free update)
- Ranked mode (Month 6+)
- DLC (Month 6+)

---

## Timeline (Solo Developer, Part-Time)

**Fast track (40 hrs/week):** 6 months
**Realistic (20 hrs/week):** 12 months
**Safe (10 hrs/week):** 18 months

**Critical path milestones:**
1. **Month 1:** Art direction defined, sprites commissioned
2. **Month 2:** AI Easy + Medium implemented, tutorial built
3. **Month 3:** All art integrated, animations complete
4. **Month 4:** Sound design, polish pass, juice
5. **Month 5:** Steam integration, testing, optimization
6. **Month 6:** Marketing assets, closed beta, launch prep

**Launch Month 7.** Post-launch content (online MP, puzzles) in Month 8–9.

---

## Competitive Positioning

**Direct competitors on Steam:**
- Into the Breach ($14.99) — deeper tactics, higher price
- Dicey Dungeons ($14.99) — dice focus, solo roguelike
- Armello ($19.99) — board game feel, longer matches

**Bataz advantage:** Faster matches (10–15 min), simpler rules, lower price, direct PvP tension.

**Marketing hook:** "Chess meets backgammon with exploding dice. Out-think your opponent in 15 minutes."

---

## Recommendation

**PROCEED TO LAUNCH** with the following conditions:

1. **Hire or commission artist** — Visual identity is the biggest gap. Budget $500–1,000 minimum.
2. **Build AI first** — Solo mode is mandatory. Start with Easy bot (1 week), iterate to Medium/Hard.
3. **Start marketing NOW** — Set up Discord, post weekly devlogs, build wishlist momentum 3 months before launch.
4. **Test on Steam Deck early** — Performance issues are easier to fix in Month 3 than Month 6.
5. **Cut scope ruthlessly** — Launch with hot-seat + AI + tutorial. Add online MP as free update if game finds audience.

**Expected outcome:** Small but profitable indie launch ($20k–40k Year 1) with long-tail potential if reviews are positive (>80% on Steam). Foundation for DLC and sequel if successful.

---

**Status:** ✅ Core game is solid. Execution risk is LOW if art + onboarding + marketing are addressed. **Greenlight for production.**
