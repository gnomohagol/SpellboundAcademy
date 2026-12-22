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
- Prueba local de Piper completada. Claude integrará `python3 tools/check_data.py` en la fase 2 tras la fusión aprobada.

## Registro
- 2026-12-19 · Claude: reparto propuesto, ramas y worktree creados.
- 2026-12-19 · Claude: progress.gd creado y conectado a academy.gd; tests/progress_test.gd con partida antigua (tests/fixtures/apprentices_v1.cfg); ./test.sh pasa (smoke + progreso). Sin commit todavía.
- 2026-12-19 · Codex: fase 1 completada. 96 palabras y 192 WAV sin incidencias, cuatro muestras locales, comparación de voces y diseño de deletreo opcional.
- 2026-12-19 · Codex: revisión cruzada con Claude. Ampliadas las pruebas negativas y el control de señal. Comparador local con 32 muestras adicionales a la voz del juego. En progress.gd conviene comprobar el error de carga antes de guardar sobre una partida dañada y rechazar precios negativos en buy. Sin editar la rama de Claude.

## Integración local del 19 de diciembre de 2026
Codex integró la copia de progreso de Claude en codex/integracion-archimago (bdb5d48). Al fusionar, conservar las claves de perfil originales y los campos alias y model, el bloqueo de guardado tras un error de lectura y el rechazo de precios negativos. Ejecutar ./test.sh. El acceso ./aprendices.sh mantiene partidas independientes. Tras cambiar clips, ejecutar python3 tools/refresh_speech.py .

- 2026-12-19 · Codex en codex/elemental-cloaks. Cinco retos de ortografía perfecta con capas regionales, probador y guardado mediante el inventario existente. Las regiones se pueden repetir.

- 2026-12-19 · Codex en codex/diseno-aventura. Propuesta en docs/aventura.md. Implementación pendiente de indicaciones de Álvaro.

- 2026-12-19 · Codex en codex/claridad-dictado. Regenerados los 160 dictados con «The word is…» al ritmo de las frases, que se conservan intactas. Actualizadas las animaciones de voz.

- 2026-12-19 · Codex en codex/aventura-habitacion. Cinco regiones explorables, diario, cofres y habitaciones por perfil. Hechizo de hielo habilitado en combate según inventario. Pruebas en tests/adventure_test.gd.

- 2026-12-19 · Codex en codex/beta-elementos. Siete efectos de magia con audio propio, seis diseños de bastón y prueba gráfica. Álvaro autoriza a Claude a publicar esta beta en GitHub. Se usa el repositorio privado gnomohagol/SpellboundAcademy sin partidas personales.

- 2026-12-19 · Codex y Claude en codex/debilidades-elementales. Claude implementó la matriz de debilidades y las pruebas del motor. Codex integró las placas de fantasía, el anticipo de daño y la prueba de combate del gólem de hielo.

- 2026-12-19 · Codex y Claude en codex/elfo-gnomo. Claude preparó cien entradas nuevas de vocabulario. Codex integró las voces, los personajes elfo y gnomo, cinco encuentros opcionales y las pruebas de perfil, recompensas y selección. El banco contiene 130 palabras por curso.

- 2026-12-19 · Codex en codex/cuerpos-y-partidas. Seis ranuras con creación, continuación, cambio de personaje, reinicio y eliminación. El lanzador ya no importa partidas antiguas. Cuerpos independientes para elfo y gnomo en Academia, aventura y probador. Pruebas con perfiles temporales en tests/save_slots_test.gd.

- 2026-12-19 · Codex en codex/capucha-y-gnomo. Nueva partida comienza con capucha y el selector se desbloquea con tres aciertos. El gnomo gira la cabeza desde el cuello y la barba se superpone al cuello en la Academia, probador y aventura.

- 2026-12-21 · Codex en codex/integrar-bosque. Integrados el mapa de Claude (04ed405 y a817a0e) y las herramientas web de 393a2ed. Se mantiene la voz de escritorio de las 260 palabras. La araña tiene una sexta parada. Se comprueban las rutas cortas, la recuperación tras fallos de guardado y la duración de las animaciones de voz.

- 2026-12-21 · Codex y Claude en codex/gestos-naturaleza. Claude preparó las reglas, el equipo, el sonido inicial y las pruebas de Naturaleza. Codex integró los gestos de los seis personajes, el bastón, las raíces, la sincronización de audio y los nueve controles de combate.

- 2026-12-21 · Codex y Claude en codex/hielo-luz-rayo. Codex adaptó los gestos de spellbound2 a las armas de los seis aprendices, los efectos y la barra de vida. Claude sintetizó los tres sonidos y añadió la prueba de duración. El impacto se produce a los 1,08 s.

- 2026-12-22 · Codex y Claude en codex/mapas-cenitales. El valle conecta las cinco regiones. Claude implementó pasos cardinales, rutas y bonificaciones por cofre. Codex creó los escenarios, los seis viajeros, las reliquias visibles y el panel de recompensa. El teclado requiere confirmar para entrar en una región. Se mantienen los perfiles y las decoraciones.

- 2026-12-22 · Restaurados el mapa ilustrado y las rutas de ada54df. Se mantienen los cofres con reliquias y sus bonificaciones.

- 2026-12-22 · Codex en codex/retos-en-orden. Las cinco rutas avanzan de una parada en una. Los dictados y la victoria del guardián se registran por región en adventure_v1. El mapa ilustrado y las reliquias se conservan.

- 2026-12-22 · Claude en claude/pergaminos (desde codex/retos-en-orden). Nombres de zona y carteles en pergamino (tools/parchment_art.py) y botones de madera con filigrana recortada de art/academy.png (tools/wood_art.py). El estilo común está en heraldry.gd. tests/realm_test.gd falla en la comprobación de next_stop() también en la base 023c336: pendiente de revisar.
- 2026-12-22 · Claude en claude/pergaminos. Corregido el bloqueo al guardar el nombre en la web: sin hilos, el Thread de la voz no terminaba nunca. enrolment.gd y coach.gd ya no sintetizan voz en la web. realm_test pasa sola; falla en test.sh por el estado que dejan las pruebas anteriores.

## Beta de siete regiones

Codex y Claude añadieron niebla progresiva, dos rutas, guardianes con habilidades y tres mascotas con poderes y pistas. La prueba frontier_test verifica el daño indicado y aplicado al dragón con luz, bastón y lince.
