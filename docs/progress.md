# Progress & Roadmap

> Maintained by Claude. Updated at the end of every development session.
> `[x]` done · `[~]` in progress · `[ ]` pending

---

## Milestone 0 — Project Setup
- [x] Godot 4.6.1 project created
- [x] Godot MCP Pro plugin installed and connected
- [x] CLAUDE.md written
- [x] README.md written (full game rules)
- [x] Local docs structure created (`docs/`)

---

## Milestone 1 — Board
- [x] Create `scenes/board/board.tscn` (8×8 grid)
- [x] Visual board rendering (checkerboard colors #F0D9B5 / #B58863)
- [x] Pawn placement on starting rows (P1 rows 6-7, P2 rows 0-1)
- [x] Pawn selection and highlight of valid moves
- [x] Pawn visual (filled circle, selection ring)

---

## Milestone 2 — Turn System
- [x] TurnManager autoload (phase tracking, current_player)
- [x] Turn phases: PLAY_CARD → RESOLVE → DRAW → END
- [x] Screen flip 180° between turns (Main handles via Tween)
- [x] Discard & Pass flow with confirm preview

---

## Milestone 3 — Card System
- [x] Deck: 30 cards (10 Movement, 10 Attack, 10 Defense)
- [x] Shuffle and draw logic
- [x] Hand: 4 cards per player
- [x] Discard pile with reshuffle before draw when pile insufficient
- [x] Card UI: colored buttons (MOV=green, ATK=red, DEF=blue)

---

## Milestone 4 — Movement
- [x] Movement card: roll 1d4, distribute points among pawns
- [x] Pawn moves king-style (8 directions, 1 square)
- [x] Multi-step movement within one card play
- [x] Board boundary and occupied-cell validation

---

## Milestone 5 — Combat
- [x] Attack card: adjacency check, declare attacker + target
- [x] Attack die scaling by adjacent allies (1d4 → 1d20)
- [x] Defense card: reactive response during opponent's attack
- [x] Defense die scaling by adjacent allies
- [x] Success condition: defense roll ≥ attack roll
- [x] Pawn removal on failed defense
- [x] Post-combat card draw (attacker always; defender if card played)

---

## Milestone 6 — UI
- [x] Hand display (4 cards, touch-friendly 100×80px min)
- [x] Active player indicator (TurnLabel)
- [x] Dice roll result display (DicePanel, fades after 1.5s)
- [x] Attack/defense declaration UI (DefensePanel)
- [x] Win screen (TurnLabel shows "Player X Wins!")
- [x] Turn overlay ("Player X's Turn" during flip)
- [x] Turn history sidebar (card played, dice result, outcome per turn)
- [x] Dice roll overlay on board (die type + result, fades after 1.5s)
- [x] Draw/discard pile panel left of board (live card counts, last discard color)

---

## Milestone 7 — Gameplay Refinements
- [x] Selective discard — player chooses which 1–4 cards to discard instead of all 4
- [x] Placement phase — each player places 8 pawns in home rows before turns begin (board flips between players, hidden info)
- [x] Attack/defense dice shown in history — `1d8=7 vs 1d6=3 → Hit!` format

---

## Milestone 8 — Tutorial Puzzle System
- [x] AI opponent system removed (Phase 0)
- [x] TutorialPuzzle resource class created
- [x] PuzzleManager controller implemented
- [x] Core systems updated for puzzle state loading
- [x] Tutorial mode added to GameConfig
- [x] Beginner tier puzzles created (12 puzzles)
- [x] Puzzle UI system with hints and restart
- [x] Progress saving system (PuzzleProgress autoload)
- [x] Puzzle selection UI with unlock system
- [x] Tutorial button integrated in lobby
- [ ] Intermediate tier puzzles (12 puzzles)
- [ ] Advanced tier puzzles (8 puzzles)
- [ ] Victory animations and polish
- [ ] Achievement system

---

## Milestone 9 — Polish & Platform
- [ ] Mobile touch input — touch events handled in board.gd (InputEventScreenTouch), needs real device test
- [ ] Screen scaling on portrait — untested
- [ ] Sound effects (dice roll, pawn remove, card play)
- [ ] Android export preset configured
- [ ] iOS export preset configured
- [ ] Tested on real mobile device

---

## Milestone 10 — Code Refactoring ✅ COMPLETADO
**Fecha**: 2026-04-17

### Objetivo
Eliminar "God Objects" (Main.gd y HUD.gd) extrayendo lógica a Controllers y Componentes UI.

### Resultados
- [x] **Main.gd**: 679 → 375 líneas (-304 líneas, -44.8%)
- [x] **HUD.gd**: 1008 → 666 líneas (-342 líneas, -34.0%)
- [x] **Total reducido**: -646 líneas (-38.3%)

### Controllers Creados (5)
- [x] MusicController (165 líneas) - Crossfade automático, 4 tracks, track de victoria
- [x] PlacementController (160 líneas) - Fase de colocación inicial de 6 pawns
- [x] MovementController (130 líneas) - Movimiento con validación y puntos
- [x] AttackController (248 líneas) - Ataques con carta o directos, animaciones
- [x] DefenseController (153 líneas) - Defensa reactiva, coordinación de rolls online/local

### Componentes UI Creados (4)
- [x] DiceNode (176 líneas) - Dado animado con formas geométricas (d4-d20)
- [x] HandPanel (251 líneas) - Cartas agrupadas, stacking, badges, modos de selección
- [x] InfoPanel (181 líneas) - Mensajes temporales, UI de defensa, auto-limpieza
- [x] HistoryPanel (160 líneas) - Log de acciones con auto-scroll

### Mejoras Arquitecturales
- [x] Separación de responsabilidades (SRP - Single Responsibility Principle)
- [x] Dependency Injection (controllers reciben referencias vía setup())
- [x] Component Pattern (UI reutilizable)
- [x] Signal-based communication (controllers emiten signals)
- [x] Código completamente documentado (doc comments en todos los archivos)
- [x] Testing facilitado (módulos independientes)

### Documentación Actualizada
- [x] `development/architecture.md` - Arquitectura actualizada con controllers
- [x] `development/REFACTORING_SUMMARY.md` - Resumen completo del refactoring
- [x] `code-review/REFACTORING_PLAN.md` - Plan original (ejecutado)
- [x] Todos los archivos nuevos con doc comments completos

**Estado**: ✅ Refactoring completado y documentado. Código limpio, modular y listo para desarrollo activo.

---

## Known Issues / Next Steps
- P2 face-down cards in TopBar appear compressed — cosmetic, no gameplay impact
- No sound effects yet (Milestone 9)
- Mobile not tested on real device yet
- Intermediate and advanced puzzle tiers need to be created (32 total puzzles planned)
