# 📘 Development - Guías de Desarrollo

Documentación para desarrolladores que trabajan en el código de Bataz.

## 📄 Archivos

### DEVELOPER_GUIDE.md ⭐
**El documento más importante del proyecto**

Guía completa para desarrolladores con:
- Arquitectura del sistema
- Flujo de datos y señales
- API de cada sistema (GameManager, TurnManager, etc.)
- Ejemplos de cómo añadir features
- Debugging y troubleshooting
- Convenciones de código
- FAQ

**Lee esto primero si eres nuevo.**

---

### DOCUMENTACION_COMPLETA.md
Meta-guía que explica cómo usar toda la documentación del proyecto.

Incluye:
- Resumen de todos los documentos
- Cómo usar cada uno
- Estado actual del código
- Checklist de onboarding

---

### architecture.md
Describe la arquitectura de sistemas del juego:
- Separación de responsabilidades
- Autoloads (GameManager, TurnManager, CardSystem)
- Flujo de comunicación entre sistemas

---

### scenes.md
Estructura de escenas de Godot:
- Qué escenas existen
- Jerarquía de nodos
- Cómo están conectadas

---

### decisions.md
Registro de decisiones de diseño importantes:
- Por qué se eligió X en lugar de Y
- Trade-offs considerados
- Contexto histórico de decisiones

---

## 🎯 Cuándo usar esta carpeta

- **Eres nuevo** → Empieza con DEVELOPER_GUIDE.md
- **Añadiendo feature** → Consulta DEVELOPER_GUIDE.md §4
- **Entendiendo arquitectura** → Lee architecture.md
- **Decisión de diseño** → Documenta en decisions.md
