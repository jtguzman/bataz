# 🎓 Tutorials - Sistema de Tutoriales

Documentación del sistema de tutoriales y puzzles de entrenamiento.

## 📄 Archivos

### TUTORIAL_IMPLEMENTATION_COMPLETE.md ⭐
**Documentación completa de la implementación**

Incluye:
- Arquitectura del sistema
- Cómo funciona el TutorialPuzzle resource
- PuzzleManager y flujo de estado
- Integración con Main.gd
- Sistema de progreso y desbloqueos

**Lee esto para entender el sistema tutorial.**

---

### tutorial-system-implementation.md
Documentación técnica del sistema de tutoriales.

Detalles de implementación y API.

---

## 🎮 Sistema de Puzzles

El juego tiene 3 tiers de puzzles de entrenamiento:

### Beginner (12 puzzles) ✅
Enseñan mecánicas básicas:
- Movimiento
- Ataque simple
- Defensa
- Conteo de aliados adyacentes

### Intermediate (12 puzzles) ⏳
Tácticas intermedias:
- Posicionamiento estratégico
- Cadenas de ataque
- Uso eficiente de cartas

### Advanced (8 puzzles) ⏸️
Puzzles complejos:
- Múltiples soluciones
- Timing preciso
- Estrategia avanzada

---

## 🔧 Cómo añadir un puzzle nuevo

1. **Crear resource TutorialPuzzle**
```gdscript
var puzzle := TutorialPuzzle.new()
puzzle.id = "beginner_05"
puzzle.title = "Ataque en grupo"
puzzle.description = "Usa aliados para aumentar tu dado de ataque"
puzzle.board_state = {
    Vector2i(2, 2): 1,  # Tu pawn
    Vector2i(3, 2): 1,  # Aliado
    Vector2i(2, 1): 2   # Enemigo
}
puzzle.starting_hand_p1 = [CardType.Type.ATTACK]
puzzle.max_turns = 1
puzzle.hints = ["Ataca desde la posición con más aliados"]
```

2. **Registrar en PuzzleProgress**
```gdscript
PuzzleProgress.register_puzzle(puzzle)
```

3. **Testear en modo tutorial**
```gdscript
GameConfig.game_mode = GameConfig.GameMode.TUTORIAL
GameConfig.current_puzzle_id = "beginner_05"
```

---

## 🎯 Cuándo usar esta carpeta

- **Entender tutoriales** → Lee TUTORIAL_IMPLEMENTATION_COMPLETE.md
- **Añadir puzzle nuevo** → Sigue ejemplo arriba
- **Modificar sistema** → Consulta tutorial-system-implementation.md
