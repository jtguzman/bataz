# Testing Guide — Bataz New Systems

## 🔧 Setup Steps (IMPORTANT)

Los nuevos autoloads requieren reiniciar Godot completamente:

1. **Cierra Godot completamente** (si está abierto)
2. **Abre el proyecto de nuevo** desde Godot Project Manager
3. Espera a que compile todos los scripts (barra de progreso en la parte inferior)
4. Si ves errores, haz clic en **"Reload"** o **F5** para recargar scripts

---

## ✅ Verification Checklist

### 1. Autoloads Registered

Ve a **Project → Project Settings → Autoload** y verifica que estén:

- ✅ `GameConfig`
- ✅ `TutorialManager`
- ✅ `SettingsManager`
- ✅ `PlayerStats`
- ✅ `GameManager` (pre-existente)
- ✅ `TurnManager` (pre-existente)
- ✅ `CardSystem` (pre-existente)
- ✅ `NetworkManager` (pre-existente)

Si falta alguno, agrégalo manualmente:
- Click **Add** → Selecciona el script → Pon el nombre → Enable

---

### 2. Test Lobby UI

Ejecuta la escena: **F5** (o click Play)

**Deberías ver:**
```
BATAZ
Card-Driven Strategy
─────────────────────
[Play Local (Hot-Seat)]
[Play vs AI]           ← NUEVO
[Play Online]
─────────────────────
[View Stats]           ← NUEVO
[Replay Tutorial]      ← NUEVO
[How to Play]
[Settings]
```

---

### 3. Test AI Opponent

**Pasos:**
1. Click **"Play vs AI"**
2. Deberías ver selector de dificultad:
   ```
   Choose AI Difficulty
   ──────────────────
   [Easy]
   Random moves • Good for learning

   [Medium]
   Strategic positioning • Good challenge

   [Hard]
   Minimax evaluation • Tough opponent

   [Cancel]
   ```
3. Selecciona **Easy**
4. El juego debería iniciar
5. **P1 (tú):** Coloca tus 6 peones en filas 4-5
6. **P2 (IA):** Debería colocar automáticamente en 0.2s por peón
7. Juega un turno completo
8. **Verifica:** La IA juega automáticamente después de tu turno

**Comportamientos esperados:**
- Easy: Movimientos aleatorios, a veces no óptimos
- Medium: Agrupa peones, ataca cuando tiene ventaja
- Hard: Piensa más, evalúa trades, difícil de vencer

---

### 4. Test Tutorial System

**Primer lanzamiento (Fresh install):**
1. Borra `~/.local/share/godot/app_userdata/Bataz/tutorial_completed.save` (Linux)
   O `%APPDATA%/Godot/app_userdata/Bataz/tutorial_completed.save` (Windows)
2. Click **"Play Local (Hot-Seat)"**
3. **Deberías ver:** Tutorial overlay arriba con:
   ```
   ┌─────────────────────────────┐
   │        Tutorial             │
   │ Play a Movement card from   │
   │ your hand. Tap the green    │
   │ card at the bottom.         │
   │ [Skip Tutorial] [Continue]  │
   └─────────────────────────────┘
   ```
4. Sigue los 5 pasos:
   - Jugar Movement
   - Mover peón
   - Jugar Attack
   - Atacar enemigo
   - Defender o pasar

**Replay Tutorial:**
1. En el lobby, click **"Replay Tutorial"**
2. Debería iniciarse el tutorial de nuevo

---

### 5. Test Settings Menu

**Pasos:**
1. En lobby, click **"Settings"**
2. Deberías ver menú con tabs:
   ```
   ┌──────────────────────────────┐
   │         Settings             │
   ├──────────────────────────────┤
   │ [Audio] [Graphics] [Gameplay] [Accessibility] │
   ├──────────────────────────────┤
   │ (contenido del tab actual)   │
   │                              │
   ├──────────────────────────────┤
   │ [Reset to Defaults] [Close]  │
   └──────────────────────────────┘
   ```

**Test Audio Tab:**
- Mueve **Master Volume** → El volumen debería cambiar inmediatamente
- Mueve **Music Volume** → La música del lobby debería cambiar
- Mueve **SFX Volume** → (se aplicará cuando haya SFX)

**Test Graphics Tab:**
- Click **Fullscreen** → Ventana debería ir a fullscreen
- Click **VSync** → Cambio aplicado (puede no ser visible)
- Cambia **Resolution** → Ventana debería cambiar de tamaño

**Test Gameplay Tab:**
- Cambia **Animation Speed** → (se aplicará cuando implementes en tweens)
- Toggle **Confirm Actions** → (se aplicará cuando implementes dialogs)

**Test Accessibility Tab:**
- Cambia **Colorblind Mode** → (se aplicará cuando integres en colores)
- Toggle **High Contrast** → (se aplicará cuando integres)
- Cambia **Text Size** → (se aplicará cuando uses text scaling)

**Cierra Godot y reabre:**
- Settings deberían persistir (mismos valores)

---

### 6. Test Stats Tracking

**Pasos:**
1. Juega una partida completa (vs AI Easy para rapidez)
2. Gana o pierde
3. En lobby, click **"View Stats"**
4. Deberías ver:
   ```
   ┌──────────────────────────────┐
   │    Player Statistics         │
   ├──────────────────────────────┤
   │      Match Record            │
   │ Matches Played        1      │
   │ Wins / Losses         1 / 0  │
   │ Win Rate              100.0% │
   │ Current Streak        1 wins │
   │ Best Streak           1 wins │
   │ ─────────────────────────    │
   │      Card Usage              │
   │ Movement Cards        3      │
   │ Attack Cards          2      │
   │ Defense Cards         1      │
   │ Favorite Card         Movement │
   │ ...                          │
   └──────────────────────────────┘
   ```

**Valores que deberían incrementarse:**
- Matches played
- Wins/Losses
- Cards played (cada tipo)
- Attacks made / successful
- Defenses played / successful
- Pawns eliminated / lost
- Dice rolled / average
- Playtime

**Test Reset Stats:**
- Click **"Reset Stats"**
- Confirma
- Todos los valores deberían volver a 0

---

### 7. Test Online Multiplayer (Requires Server)

**Setup Server:**
```bash
cd server/relay
npm install   # Solo primera vez
node index.js # Corre en puerto 5000
```

**Test Flow:**
1. Abre **2 instancias de Godot** (o exporta y abre 2 ejecutables)
2. **Instancia 1:**
   - Lobby → "Play Online" → "Create Game"
   - Anota el código (ej: "KXBT")
3. **Instancia 2:**
   - Lobby → "Play Online" → Enter código → "Join"
4. Ambas instancias deberían decir "Starting game…"
5. Juega placement phase (ambos jugadores colocan peones)
6. Juega turnos normales
7. **Verifica:**
   - Acciones se sincronizan entre clientes
   - Dados muestran el mismo resultado
   - Defensa funciona remotamente

---

## 🐛 Known Issues & Fixes

### Error: "Identifier not found: GameConfig"

**Causa:** Godot no recargó los autoloads después de crearlos.

**Fix:**
1. Cierra Godot completamente
2. Reabre el proyecto
3. Espera a que compile
4. Si persiste: Project → Reload Current Project

---

### Error: "Class AIPlayer hides a global script class"

**Causa:** class_name fue removido de ai_player.gd (correcto).

**Fix:** Ya corregido. Si aparece, asegúrate de que la línea 3 de `ai_player.gd` NO tenga `class_name AIPlayer`.

---

### Error: Parse errors en lobby.gd líneas 159-391

**Causa:** Godot está leyendo una versión cached vieja del archivo.

**Fix:**
1. Project → Reload Current Project
2. O cierra y reabre Godot

---

### Tutorial no aparece en primera ejecución

**Causa:** El archivo `tutorial_completed.save` ya existe.

**Fix:** Borra el archivo:
- **Linux:** `~/.local/share/godot/app_userdata/Bataz/tutorial_completed.save`
- **Windows:** `%APPDATA%/Godot/app_userdata/Bataz/tutorial_completed.save`

---

### Stats no se guardan entre sesiones

**Causa:** `PlayerStats.save_stats()` no se está llamando al cerrar.

**Fix:** Stats se guardan automáticamente al terminar cada partida. Si cierras forzadamente (Alt+F4), pueden perderse.

---

## 📝 Manual Testing Script

Copia y pega esto para testing sistemático:

```
[ ] 1. Cerré y reabrí Godot
[ ] 2. Todos los autoloads están presentes
[ ] 3. No hay errores de compilación (Output panel)
[ ] 4. Lobby muestra 7 botones correctos
[ ] 5. "Play vs AI" → selector aparece → jugué vs Easy
[ ] 6. IA colocó peones automáticamente
[ ] 7. IA jugó su turno sin input humano
[ ] 8. Tutorial aparece en primer lanzamiento (borré save)
[ ] 9. Tutorial avanza con mis acciones
[ ] 10. "Replay Tutorial" funciona
[ ] 11. Settings abre menú con 4 tabs
[ ] 12. Audio sliders cambian volumen inmediatamente
[ ] 13. Fullscreen toggle funciona
[ ] 14. Settings persisten tras cerrar/reabrir
[ ] 15. "View Stats" muestra mis partidas
[ ] 16. Stats incrementan correctamente después de jugar
[ ] 17. Reset Stats funciona con confirmación
[ ] 18. Online MP: servidor corre sin errores
[ ] 19. Online MP: 2 clientes se conectan exitosamente
[ ] 20. Online MP: partida completa sin desync
```

---

## 🚀 Next Steps After Testing

Una vez que todo funcione:

1. **Arte:** Contratar artista para sprites de peones y cartas
2. **Sonido:** Agregar SFX para cada acción
3. **Animaciones:** Implementar tweens con `SettingsManager.animation_speed`
4. **Steam SDK:** Integrar Steamworks para achievements
5. **Performance:** Probar en Steam Deck y Android
6. **Trailer:** Grabar gameplay y editar video

---

**Última actualización:** 2026-03-30
