# Índice de Documentación - Bataz

**Última actualización**: 2026-04-17 ✅ Refactoring completado

---

## 🎉 NUEVO: Refactoring Completado (2026-04-17)

El código ha sido completamente refactorizado:
- **Main.gd**: 679 → 375 líneas (-44.8%)
- **HUD.gd**: 1008 → 666 líneas (-34.0%)
- **9 módulos nuevos**: 5 Controllers + 4 Componentes UI
- **Documentos nuevos**:
  - [REFACTORING_SUMMARY.md](development/REFACTORING_SUMMARY.md) - Resumen completo del refactoring
  - [REFACTORING_VERIFICATION.md](REFACTORING_VERIFICATION.md) - Verificación y aprobación
  - [architecture.md](development/architecture.md) - Actualizado con nueva arquitectura

---

## 🎯 Inicio rápido

¿No sabes por dónde empezar? Usa esta guía:

| Quiero... | Lee esto |
|-----------|----------|
| **Entender el proyecto** | [DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §1-2 |
| **Añadir una feature** | [DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §4 |
| **Arreglar un bug** | [DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §5 |
| **Mejorar el código** | [CODE_REVIEW_COMPLETE.md](code-review/CODE_REVIEW_COMPLETE.md) + [REFACTORING_PLAN.md](code-review/REFACTORING_PLAN.md) |
| **Ver qué hay** | Este archivo ([INDEX.md](INDEX.md)) |

---

## 📚 Documentos principales

### 1. 📘 DEVELOPER_GUIDE.md
**Tamaño**: ~200KB | **Secciones**: 7 | **Lectura**: 45 min

**Lo más importante del proyecto**. Empieza aquí.

**Contenido**:
- ✅ Arquitectura del sistema
- ✅ Flujo de datos y señales
- ✅ API de cada sistema (GameManager, TurnManager, CardSystem, etc.)
- ✅ Ejemplos prácticos de cómo añadir features
- ✅ Debugging y troubleshooting
- ✅ Convenciones de código
- ✅ FAQ

**Cuándo leer**:
- 🟢 **Primera vez** → Lee §1-3 (30 min)
- 🟢 **Antes de añadir feature** → Lee §4 (10 min)
- 🟢 **Tienes un bug** → Lee §5 (5 min)
- 🟢 **Dudas de estilo** → Lee §6 (5 min)

[→ Abrir DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md)

---

### 2. 🔍 CODE_REVIEW_COMPLETE.md
**Tamaño**: ~80KB | **Secciones**: 13 | **Lectura**: 30 min

**Análisis profundo del código actual**. Issues, oportunidades, métricas.

**Contenido**:
- ⚠️ Problemas identificados por archivo
- ⚠️ Main.gd: el "god object" (679 líneas)
- ⚠️ HUD.gd: otro "god object" (1008 líneas)
- ⚠️ Acoplamiento con NetworkManager
- ⚠️ Falta de testing
- ✅ Ejemplos de código problemático → soluciones

**Hallazgos clave**:
- Main.gd tiene **8+ responsabilidades** → dividir en controllers
- HUD.gd tiene **10+ responsabilidades** → dividir en componentes
- `if NetworkManager.is_online` aparece **25+ veces** → usar Adapter pattern

**Cuándo leer**:
- 🟡 **Antes de refactorizar** → Lee completo (30 min)
- 🟡 **Entender por qué algo es complejo** → Lee sección específica (5 min)

[→ Abrir CODE_REVIEW_COMPLETE.md](code-review/CODE_REVIEW_COMPLETE.md)

---

### 3. 🔧 REFACTORING_PLAN.md
**Tamaño**: ~60KB | **Secciones**: 5 fases | **Lectura**: 20 min

**Plan de acción para mejorar el código**. Paso a paso, con código ejemplo.

**Contenido**:
- 📋 **Fase 1**: Extraer componentes UI (HUD → 5 archivos) — 1-2 días
- 📋 **Fase 2**: Extraer Controllers de Main — 2-3 días
- 📋 **Fase 3**: Abstraer NetworkManager — 1 día
- 📋 **Fase 4**: Extraer configuración — 0.5 días
- 📋 **Fase 5**: Añadir testing — 2 días

**Total**: 6-8 días de trabajo

**Cada fase incluye**:
- ✅ Código ejemplo de cómo debe quedar
- ✅ Pasos específicos de migración
- ✅ Beneficios de hacerlo
- ✅ Checklist para verificar

**Cuándo leer**:
- 🟡 **Vas a refactorizar** → Lee la fase específica (5-10 min)
- 🟡 **Planear trabajo** → Lee completo para estimar tiempo (20 min)

[→ Abrir REFACTORING_PLAN.md](code-review/REFACTORING_PLAN.md)

---

### 4. 📄 DOCUMENTACION_COMPLETA.md
**Tamaño**: ~40KB | **Secciones**: 10 | **Lectura**: 15 min

**Resumen de toda la documentación**. Meta-documento que explica los otros documentos.

**Contenido**:
- 📊 Estado actual del código (métricas, calificaciones)
- 🎯 Cómo usar cada documento
- 📝 Checklist de onboarding
- 🚀 Próximos pasos recomendados
- 📞 Cómo pedir ayuda

**Cuándo leer**:
- 🟢 **Acabas de recibir esta documentación** → Lee primero (10 min)
- 🟢 **No sabes qué leer** → Lee §3 "Cómo usar esta documentación" (2 min)

[→ Abrir DOCUMENTACION_COMPLETA.md](development/DOCUMENTACION_COMPLETA.md)

---

## 📂 Archivos de código documentados

### ✅ Completamente documentados

| Archivo | Líneas | Doc comments | Estado |
|---------|--------|--------------|--------|
| `scripts/global/card_type.gd` | 15 | ✅ Completo | Doc class + enum |
| `scripts/global/dice_roller.gd` | 25 | ✅ Completo | Doc class + funciones |
| `scripts/game/game_manager.gd` | 176 | ✅ Completo | Secciones organizadas, todas las funciones |

### 🟡 Pendientes de documentar (prioridad alta)

| Archivo | Líneas | Complejidad | Prioridad |
|---------|--------|-------------|-----------|
| `scripts/game/turn_manager.gd` | 137 | MEDIA | 🔴 ALTA |
| `scripts/cards/card_system.gd` | 115 | BAJA | 🔴 ALTA |
| `scripts/board/board.gd` | 195 | MEDIA | 🟡 MEDIA |
| `scripts/pieces/pawn.gd` | 130 | BAJA | 🟢 BAJA |

### ⏸️ Documentar después de refactorizar

| Archivo | Líneas | Razón |
|---------|--------|-------|
| `scripts/game/main.gd` | 679 | Será dividido en controllers |
| `scripts/ui/hud.gd` | 1008 | Será dividido en componentes |

---

## 🗂️ Estructura de la documentación

```
docs/
├── INDEX.md                          # ← Estás aquí
│
├── development/                      # 📘 Guías de desarrollo
│   ├── DEVELOPER_GUIDE.md           # Guía principal (¡IMPORTANTE!)
│   ├── DOCUMENTACION_COMPLETA.md    # Meta-guía
│   ├── architecture.md              # Arquitectura de sistemas
│   ├── scenes.md                    # Estructura de escenas
│   └── decisions.md                 # Decisiones de diseño
│
├── code-review/                     # 🔍 Análisis y mejoras
│   ├── CODE_REVIEW_COMPLETE.md     # Review completo
│   ├── REFACTORING_PLAN.md         # Plan de refactorización
│   ├── COMPREHENSIVE_CODE_REVIEW.md # Review comprehensivo
│   └── CODE_REVIEW_FIXES.md        # Fixes aplicados
│
├── planning/                        # 📋 Planificación
│   ├── progress.md                  # Progreso del desarrollo
│   ├── implementation-summary.md    # Resumen de implementación
│   ├── launch-checklist.md          # Checklist de lanzamiento
│   └── features/                    # Planes de features (24 docs)
│       ├── 2026-03-08-dice-roll-ui.md
│       └── ...
│
├── testing/                         # 🧪 Testing y bugs
│   ├── GAMEPLAY_TEST_BUGS.md
│   ├── AI_FIX_NEEDED.md
│   └── AI_DISCARD_FIX.md
│
├── tutorials/                       # 🎓 Sistema tutorial
│   ├── TUTORIAL_IMPLEMENTATION_COMPLETE.md
│   └── tutorial-system-implementation.md
│
└── steam/                           # 🚀 Lanzamiento Steam
	├── steam-readiness-analysis.md
	└── steam-readiness-summary.md
```

---

## 🎓 Ruta de aprendizaje

### Nivel 1: Novato (0-2 horas)
**Objetivo**: Entender qué es Bataz y cómo está organizado el código

1. ✅ Lee `README.md` (5 min)
2. ✅ Lee `CLAUDE.md` (10 min)
3. ✅ Lee `DEVELOPER_GUIDE.md` §1-2 (30 min)
4. ✅ Abre y lee `game_manager.gd` con comentarios (15 min)
5. ✅ Corre el juego y juega una partida (15 min)
6. ✅ Lee `DEVELOPER_GUIDE.md` §3 — API de sistemas (30 min)

**Hito**: Puedes explicar qué hace GameManager, TurnManager y CardSystem

---

### Nivel 2: Contribuidor (2-4 horas)
**Objetivo**: Ser capaz de añadir features pequeñas

1. ✅ Lee `CODE_REVIEW_COMPLETE.md` §1-5 (15 min)
2. ✅ Lee `DEVELOPER_GUIDE.md` §4 — Ejemplos de features (20 min)
3. ✅ Haz un cambio pequeño:
   - Cambia un color del tablero
   - Añade un print de debug
   - Modifica un texto de UI
4. ✅ Lee `DEVELOPER_GUIDE.md` §6 — Convenciones (10 min)
5. ✅ Practica: Implementa una feature simple del §4 (2 horas)

**Hito**: Añadiste una feature pequeña y funciona

---

### Nivel 3: Refactor Master (4-6 horas)
**Objetivo**: Poder mejorar la arquitectura del código

1. ✅ Lee `CODE_REVIEW_COMPLETE.md` completo (30 min)
2. ✅ Lee `REFACTORING_PLAN.md` completo (20 min)
3. ✅ Practica: Implementa Fase 1.1 (Extraer DiceNode) (2 horas)
4. ✅ Lee sobre patrones de diseño:
   - Controller pattern
   - Adapter pattern
   - Command pattern
5. ✅ Practica: Implementa un controller pequeño (2 horas)

**Hito**: Refactorizaste código sin romper funcionalidad

---

## 📊 Estado de la documentación

### Cobertura

| Tipo de documento | Completo | Pendiente |
|-------------------|----------|-----------|
| **Guías generales** | 4/4 (100%) | — |
| **Code review** | 1/1 (100%) | — |
| **Planes de refactorización** | 1/1 (100%) | — |
| **Archivos .gd documentados** | 3/23 (13%) | 20 archivos |
| **Tests unitarios** | 0/0 (0%) | Todos |

### Calidad

| Aspecto | Calificación | Objetivo |
|---------|--------------|----------|
| **Completitud** | 8/10 | Falta documentar archivos .gd restantes |
| **Claridad** | 9/10 | Ejemplos prácticos, bien organizado |
| **Actualización** | 10/10 | Todo recién creado (2026-04-16) |
| **Usabilidad** | 9/10 | Índices, secciones claras, buscable |

---

## 🔍 Búsqueda rápida

### "Cómo hago X?"

| Pregunta | Respuesta en |
|----------|--------------|
| ¿Cómo añado una carta nueva? | [DEVELOPER_GUIDE.md §4.1](DEVELOPER_GUIDE.md) |
| ¿Cómo añado una fase nueva? | [DEVELOPER_GUIDE.md §4.2](DEVELOPER_GUIDE.md) |
| ¿Cómo añado power-ups? | [DEVELOPER_GUIDE.md §4.3](DEVELOPER_GUIDE.md) |
| ¿Cómo guardo/cargo partida? | [DEVELOPER_GUIDE.md §7 FAQ](DEVELOPER_GUIDE.md) |
| ¿Cómo añado undo/redo? | [DEVELOPER_GUIDE.md §7 FAQ](DEVELOPER_GUIDE.md) |
| ¿Cómo añado modo 3 jugadores? | [DEVELOPER_GUIDE.md §7 FAQ](DEVELOPER_GUIDE.md) |

### "Tengo un problema con X"

| Problema | Solución en |
|----------|-------------|
| La carta no se juega | [DEVELOPER_GUIDE.md §5.1](DEVELOPER_GUIDE.md) |
| El pawn no se mueve | [DEVELOPER_GUIDE.md §5.2](DEVELOPER_GUIDE.md) |
| Online mode no sincroniza | [DEVELOPER_GUIDE.md §5.3](DEVELOPER_GUIDE.md) |
| Main.gd es demasiado grande | [CODE_REVIEW_COMPLETE.md §6](CODE_REVIEW_COMPLETE.md) + [REFACTORING_PLAN.md Fase 2](REFACTORING_PLAN.md) |
| HUD.gd es demasiado complejo | [CODE_REVIEW_COMPLETE.md §7](CODE_REVIEW_COMPLETE.md) + [REFACTORING_PLAN.md Fase 1](REFACTORING_PLAN.md) |

### "Quiero entender X"

| Sistema | Documentación en |
|---------|------------------|
| GameManager | [DEVELOPER_GUIDE.md §3.1](DEVELOPER_GUIDE.md) + `scripts/game/game_manager.gd` (doc comments) |
| TurnManager | [DEVELOPER_GUIDE.md §3.2](DEVELOPER_GUIDE.md) |
| CardSystem | [DEVELOPER_GUIDE.md §3.3](DEVELOPER_GUIDE.md) |
| Board | [DEVELOPER_GUIDE.md §3.4](DEVELOPER_GUIDE.md) |
| Main.gd | [DEVELOPER_GUIDE.md §3.5](DEVELOPER_GUIDE.md) + [CODE_REVIEW_COMPLETE.md §6](CODE_REVIEW_COMPLETE.md) |
| HUD.gd | [DEVELOPER_GUIDE.md §3.6](DEVELOPER_GUIDE.md) + [CODE_REVIEW_COMPLETE.md §7](CODE_REVIEW_COMPLETE.md) |
| Flujo de señales | [DEVELOPER_GUIDE.md §2](DEVELOPER_GUIDE.md) |

---

## 🎯 Checklist de tareas pendientes

### Documentación
- [ ] Documentar `turn_manager.gd`
- [ ] Documentar `card_system.gd`
- [ ] Documentar `board.gd`
- [ ] Documentar `pawn.gd`
- [ ] Actualizar `architecture.md` con nuevos sistemas
- [ ] Crear tutorial en video (opcional)

### Refactorización
- [ ] Fase 1.1: Extraer DiceNode
- [ ] Fase 1.2: Extraer HandPanel
- [ ] Fase 1.3: Extraer InfoPanel
- [ ] Fase 1.4: Extraer HistoryPanel
- [ ] Fase 1.5: Refactorizar HUD.gd
- [ ] Fase 2: Crear controllers
- [ ] Fase 3: Abstraer NetworkManager
- [ ] Fase 4: Extraer configuración
- [ ] Fase 5: Añadir tests

### Testing
- [ ] Instalar GUT (Godot Unit Test)
- [ ] Escribir tests para CardSystem
- [ ] Escribir tests para GameManager
- [ ] Escribir tests para DiceRoller
- [ ] Configurar CI/CD para auto-tests

---

## 📞 Contacto y soporte

### Reportar errores en documentación

Si encuentras:
- Links rotos
- Información desactualizada
- Ejemplos que no funcionan
- Typos o errores gramaticales

→ Crea un issue etiquetado con `documentation`

### Solicitar más documentación

Si necesitas documentación sobre:
- Un sistema específico
- Un patrón de diseño
- Un flujo complejo

→ Crea un issue etiquetado con `documentation` y `enhancement`

### Contribuir a la documentación

1. Lee `DEVELOPER_GUIDE.md` §6 — Convenciones
2. Sigue el formato de doc comments de `game_manager.gd`
3. Actualiza este INDEX.md si añades documentos nuevos
4. Crea un PR con tus cambios

---

## 🚀 Próximos pasos

**Si eres nuevo**: Lee [DEVELOPER_GUIDE.md §1-2](DEVELOPER_GUIDE.md) (30 min)

**Si vas a programar**: Lee [DEVELOPER_GUIDE.md §4](DEVELOPER_GUIDE.md) (10 min) y busca tu caso de uso

**Si vas a refactorizar**: Lee [CODE_REVIEW_COMPLETE.md](code-review/CODE_REVIEW_COMPLETE.md) (30 min) y [REFACTORING_PLAN.md](code-review/REFACTORING_PLAN.md) (20 min)

**Si tienes dudas**: Lee [DEVELOPER_GUIDE.md §7 FAQ](DEVELOPER_GUIDE.md) (5 min)

---

**Última actualización**: 2026-04-16  
**Versión de Godot**: 4.6.1  
**Estado del proyecto**: En desarrollo activo  

**¡Bienvenido a Bataz! 🎮**
