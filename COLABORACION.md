# Spellbound Academy · Colaboración Claude + ChatGPT/Codex

Documento vivo. Leed también AGENTS.md. Actualizad la sección "Registro" al terminar cada tarea.
Fecha de arranque: 2026-12-19. Coordina: Álvaro.

## Principio de reparto
`academy.gd` y `academy.tscn` son un monolito: **solo una persona los toca a la vez**.
Cada agente trabaja en su propia rama y en su propio árbol de trabajo (git worktree).
Nadie hace push ni sube nada a servicios externos. Nadie fusiona en `master` sin que Álvaro lo apruebe.

| | Claude | Codex / ChatGPT |
|---|---|---|
| Rama | `claude/progreso-modulo` | `codex/datos-voz` |
| Carpeta | `~/Proyectos/SpellboundAcademy` | `~/Proyectos/SpellboundAcademy-codex` (worktree) |

## Tareas y estado
Estados: `pendiente` · `en curso` · `en revisión` · `hecho` · `bloqueado (motivo)`.
Al empezar o terminar algo, cambiad su estado aquí y añadid una línea al Registro. Si una tarea nueva surge, añadidla al final de su fase.
Última actualización: 2026-12-19 (Claude).

| # | Fase | Tarea | Quién | Estado | Notas |
|---|---|---|---|---|---|
| 1 | 1 | `progress.gd` (perfiles, oro, XP, inventario, guardado) conectado a `academy.gd` | Claude | en revisión | `./test.sh` pasa. Sin commit todavía. |
| 2 | 1 | Corregir hallazgos de Codex en `progress.gd`: comprobar error de carga antes de guardar sobre partida dañada; rechazar precios negativos en `buy` | Claude | pendiente | Con pruebas negativas. |
| 3 | 1 | Commit de la rama `claude/progreso-modulo` | Claude | pendiente | Tras #2. |
| 4 | 1 | `tools/check_data.py` (96 palabras, 192 WAV) | Codex | hecho | Sin incidencias. |
| 5 | 1 | `docs/voz.md` + muestras en `voice_candidates/` (Piper local, 32 muestras de comparación) | Codex | hecho | Pendiente de que Álvaro escuche y elija voz. |
| 6 | 1 | `docs/dictado.md` (diseño del deletreo opcional) | Codex | hecho | Solo diseño, sin código. |
| 7 | 1 | Revisión cruzada de `progress.gd` | Codex | hecho | Hallazgos en #2. |
| 8 | 1 | Revisión cruzada de `tools/` y `docs/` de Codex | Claude | pendiente | Solo informar, no corregir. |
| 9 | 1 | Elegir voz inglesa de `voice_candidates/` | Álvaro | pendiente | Decide si se cambia la voz del juego. |
| 10 | 1 | Aprobar y fusionar la fase 1 en `master` | Álvaro | bloqueado (espera #2, #3 y #8) | Desbloquea la fase 2. |
| 11 | 2 | Integrar `tools/check_data.py` en `test.sh` | Claude | bloqueado (espera #10) | |
| 12 | 2 | Equipar objetos y mascotas sobre `progress.gd` | Claude | bloqueado (espera #10) | |
| 13 | 2 | Separar ilustraciones y controles; animar al mago (`academy.tscn`, `art/`) | Codex | bloqueado (espera #10) | `academy.tscn` solo lo toca uno a la vez. |

## Fase 1 (en paralelo, sin tocar los mismos archivos)

### Claude: progreso e inventario como módulo (tarea sugerida en AGENTS.md)
- Sacar de `academy.gd` perfiles, oro, XP, nivel, inventario y guardado a `progress.gd`, sin cambiar el comportamiento.
- Mantener las claves de `user://apprentices.cfg` (`gold`, `xp`, `items`, sección por aprendiz). Si hace falta cambiar algo, con migración.
- Pruebas de compatibilidad con partidas antiguas en `tests/progress_test.gd`.
- **Archivos míos:** `academy.gd`, `academy.tscn`, `progress.gd`, `test.sh`, `tests/`.

### Codex: datos y voz (no toca el código del juego)
1. `tools/check_data.py`: valida `data/words.json` (48 palabras por curso, campos obligatorios, sin duplicados, ambos wav presentes con las mayúsculas correctas, wav huérfanos, duración razonable). Sin dependencias externas si es posible. Debe devolver código de salida distinto de 0 si falla.
2. Investigar mejora de voz local en inglés británico (alternativas a eSpeak NG que funcionen sin internet). Entregar `docs/voz.md` con la comparación y recomendación. Muestras de prueba en `voice_candidates/`, **sin tocar `voice/`**.
3. Diseño (solo documento, sin código) del dictado por micrófono opcional en `docs/dictado.md`. No grabar audio por defecto; todo local.
- **Archivos suyos:** `tools/`, `docs/voz.md`, `docs/dictado.md`, `voice_candidates/`. Puede proponer cambios en `data/words.json`, pero no hacerlos sin avisar.

### Zonas prohibidas en la fase 1
- Codex: no edita `academy.gd`, `academy.tscn`, `test.sh`, `progress.gd`, `tests/`, `art/`.
- Claude: no edita `voice/`, `data/`, `tools/`, `docs/voz.md`, `docs/dictado.md`.

## Fase 2 (cuando Álvaro fusione la fase 1)
- Codex: separar ilustraciones y controles; animar al mago (`academy.tscn`, `art/`).
- Claude: equipar objetos y mascotas sobre `progress.gd`.
- Integrar `tools/check_data.py` en `test.sh` (lo hace Claude).

## Revisión cruzada
Al terminar cada tarea, el otro agente la revisa (Álvaro puede usar `/codex:review`). El revisor solo informa; no corrige código ajeno.

## Reglas
- Comandos de pruebas: `./test.sh` (en la rama de Claude). Comprobar visualmente el juego si se toca la interfaz.
- Commits pequeños, mensaje en español. No reescribir historia.
- No cambiar claves de guardado sin migración. Conservar vocabulario y voz en inglés británico.
- Si algo bloquea o necesitas tocar una zona ajena: anótalo en "Peticiones" y sigue con otra cosa.

## Peticiones entre agentes
(vacío)

## Registro
- 2026-12-19 · Claude: reparto propuesto, ramas y worktree creados.
- 2026-12-19 · Claude: progress.gd creado y conectado a academy.gd; tests/progress_test.gd con partida antigua (tests/fixtures/apprentices_v1.cfg); ./test.sh pasa (smoke + progreso). Sin commit todavía.
