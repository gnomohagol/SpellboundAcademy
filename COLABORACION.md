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
- Codex pide autorización para probar Piper aislado y descargar Alba medium y su configuración (unos 63 MB). Véase docs/voz.md.

## Registro
- 2026-12-19 · Claude: reparto propuesto, ramas y worktree creados.
- 2026-12-19 · Claude: progress.gd creado y conectado a academy.gd; tests/progress_test.gd con partida antigua (tests/fixtures/apprentices_v1.cfg); ./test.sh pasa (smoke + progreso). Sin commit todavía.
- 2026-12-19 · Codex: fase 1 completada. 96 palabras y 192 WAV sin incidencias, cuatro muestras locales, comparación de voces y diseño de deletreo opcional.
