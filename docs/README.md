# Documentación del Proyecto Bataz

**Última actualización**: 2026-04-17

---

## 🎯 Inicio rápido

**¿Primera vez aquí?** Lee [INDEX.md](INDEX.md) — es el punto de entrada principal.

---

## 📂 Estructura de la documentación

La documentación está organizada en carpetas por propósito:

### 📘 [development/](development/)
**Guías de desarrollo y arquitectura**

- `DEVELOPER_GUIDE.md` — **Guía principal del desarrollador** (¡empieza aquí!)
- `DOCUMENTACION_COMPLETA.md` — Meta-guía de la documentación
- `architecture.md` — Arquitectura de sistemas
- `scenes.md` — Estructura de escenas de Godot
- `decisions.md` — Decisiones de diseño tomadas

**Cuándo usar**: Cuando necesites entender cómo funciona el código o cómo añadir features.

---

### 🔍 [code-review/](code-review/)
**Análisis del código y planes de mejora**

- `CODE_REVIEW_COMPLETE.md` — Análisis completo del código actual
- `REFACTORING_PLAN.md` — Plan de refactorización en 5 fases
- `COMPREHENSIVE_CODE_REVIEW.md` — Review comprehensivo
- `CODE_REVIEW_FIXES.md` — Fixes ya aplicados

**Cuándo usar**: Cuando vayas a refactorizar o mejorar la arquitectura del código.

---

### 📋 [planning/](planning/)
**Planificación del proyecto**

- `progress.md` — Estado actual del desarrollo (roadmap)
- `implementation-summary.md` — Resumen de lo implementado
- `launch-checklist.md` — Checklist para lanzamiento
- `features/` — 24 planes detallados de features específicas

**Cuándo usar**: Para ver qué se ha hecho, qué falta, y cómo se planificaron las features.

---

### 🧪 [testing/](testing/)
**Testing, bugs y fixes**

- `GAMEPLAY_TEST_BUGS.md` — Bugs encontrados en testing de gameplay
- `AI_FIX_NEEDED.md` — Issues con sistema de AI
- `AI_DISCARD_FIX.md` — Fix del sistema de descarte

**Cuándo usar**: Cuando encuentres un bug o estés testeando el juego.

---

### 🎓 [tutorials/](tutorials/)
**Sistema de tutoriales y puzzles**

- `TUTORIAL_IMPLEMENTATION_COMPLETE.md` — Implementación completa del sistema
- `tutorial-system-implementation.md` — Documentación técnica del sistema

**Cuándo usar**: Cuando trabajes con el sistema de tutoriales o puzzles.

---

### 🚀 [steam/](steam/)
**Preparación para lanzamiento en Steam**

- `steam-readiness-analysis.md` — Análisis de preparación
- `steam-readiness-summary.md` — Resumen ejecutivo

**Cuándo usar**: Cuando prepares el juego para lanzamiento en Steam.

---

## 🗺️ Rutas de navegación

### Soy nuevo en el proyecto
1. Lee [INDEX.md](INDEX.md) (5 min)
2. Lee [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §1-3 (30 min)
3. Explora el código con los doc comments

### Quiero añadir una feature
1. Lee [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §4 (10 min)
2. Consulta [planning/progress.md](planning/progress.md) para ver el estado
3. Si es feature compleja, revisa [planning/features/](planning/features/) por ejemplos

### Quiero refactorizar
1. Lee [code-review/CODE_REVIEW_COMPLETE.md](code-review/CODE_REVIEW_COMPLETE.md) (30 min)
2. Lee [code-review/REFACTORING_PLAN.md](code-review/REFACTORING_PLAN.md) (20 min)
3. Elige una fase y sigue el checklist

### Encontré un bug
1. Busca en [testing/](testing/) si ya está documentado
2. Lee [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §5 para debugging
3. Si es nuevo, documéntalo en testing/

---

## 📊 Estadísticas de documentación

| Categoría | Archivos | Total KB |
|-----------|----------|----------|
| **development/** | 5 | ~250 KB |
| **code-review/** | 4 | ~150 KB |
| **planning/features/** | 24 | ~300 KB |
| **planning/** (root) | 3 | ~30 KB |
| **testing/** | 3 | ~20 KB |
| **tutorials/** | 2 | ~15 KB |
| **steam/** | 2 | ~20 KB |
| **TOTAL** | **44 archivos** | **~785 KB** |

---

## 🔍 Búsqueda rápida de temas

| Tema | Documento |
|------|-----------|
| Arquitectura general | [development/architecture.md](development/architecture.md) |
| API de GameManager | [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §3.1 |
| Flujo de señales | [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §2 |
| Cómo añadir cartas | [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §4 |
| Problemas de Main.gd | [code-review/CODE_REVIEW_COMPLETE.md](code-review/CODE_REVIEW_COMPLETE.md) §6 |
| Plan de refactorización | [code-review/REFACTORING_PLAN.md](code-review/REFACTORING_PLAN.md) |
| Estado del proyecto | [planning/progress.md](planning/progress.md) |
| Bugs conocidos | [testing/GAMEPLAY_TEST_BUGS.md](testing/GAMEPLAY_TEST_BUGS.md) |
| Sistema de tutoriales | [tutorials/TUTORIAL_IMPLEMENTATION_COMPLETE.md](tutorials/TUTORIAL_IMPLEMENTATION_COMPLETE.md) |
| Preparación Steam | [steam/steam-readiness-summary.md](steam/steam-readiness-summary.md) |

---

## 🆘 Ayuda

**¿No encuentras lo que buscas?**
1. Busca en [INDEX.md](INDEX.md) — tiene búsqueda por pregunta
2. Lee [development/DEVELOPER_GUIDE.md](development/DEVELOPER_GUIDE.md) §7 FAQ
3. Pregunta al equipo

**¿Encontraste información desactualizada?**
- Actualiza el documento
- Añade fecha de actualización al inicio
- Haz commit con mensaje descriptivo

---

## 📝 Convenciones

### Nombres de archivos

- `UPPERCASE.md` — Documentos principales (guías, reviews)
- `lowercase-with-dashes.md` — Documentos de soporte
- `YYYY-MM-DD-feature-name.md` — Planes de features (en planning/features/)

### Estructura de documentos principales

```markdown
# Título del Documento

**Fecha**: YYYY-MM-DD  
**Autor**: Nombre (opcional)

---

## Sección 1
...

## Sección 2
...
```

### Enlaces relativos

Usa rutas relativas desde la ubicación del documento:
- Desde `INDEX.md`: `[texto](development/DEVELOPER_GUIDE.md)`
- Desde `development/`: `[texto](../planning/progress.md)`

---

## 🔄 Última actualización

**Fecha**: 2026-04-17  
**Cambios**: Reorganización de documentación en subcarpetas por categoría

**Historial**:
- 2026-04-17 — Reorganización en subcarpetas
- 2026-04-16 — Creación de documentación completa
- 2026-03-XX — Documentación inicial del proyecto

---

**¡Bienvenido a la documentación de Bataz! 🎮**
