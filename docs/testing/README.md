# 🧪 Testing - Bugs y Testing

Documentación de bugs encontrados y estrategias de testing.

## 📄 Archivos

### GAMEPLAY_TEST_BUGS.md
Bugs encontrados durante testing de gameplay.

Incluye:
- Descripción del bug
- Pasos para reproducir
- Severidad
- Estado (pending/fixed)

---

### AI_FIX_NEEDED.md
Issues específicos con el sistema de AI (si aplica).

---

### AI_DISCARD_FIX.md
Fix documentado del sistema de descarte relacionado con AI.

---

## 🎯 Cuándo usar esta carpeta

- **Encontraste un bug** → Documéntalo aquí
- **Vas a testear** → Revisa bugs conocidos primero
- **Bug relacionado con AI** → Busca en AI_*.md

---

## 📝 Formato para documentar bugs

```markdown
## Bug: Título descriptivo

**Fecha**: YYYY-MM-DD
**Severidad**: Critical / High / Medium / Low
**Estado**: Pending / In Progress / Fixed

### Descripción
Qué ocurre exactamente

### Pasos para reproducir
1. Paso 1
2. Paso 2
3. ...

### Comportamiento esperado
Qué debería pasar

### Comportamiento actual
Qué pasa realmente

### Solución (si se encontró)
Cómo se arregló o se puede arreglar
```

---

## 🚀 Testing futuro

Actualmente no hay tests automatizados.

**Plan** (ver code-review/REFACTORING_PLAN.md Fase 5):
- Instalar GUT (Godot Unit Test)
- Tests para CardSystem
- Tests para GameManager
- Tests para lógica de dados
- CI/CD para auto-testing
