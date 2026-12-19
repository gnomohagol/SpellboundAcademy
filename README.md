# Spellbound Academy

Juego local de ortografía inglesa para familias. Godot 4.4.1, GDScript y arte medieval cartoon en 2D.

## Jugar en Linux
Ejecuta `./aprendices.sh`. La primera vez copia la partida de Archimago si existe. Desde entonces guarda por separado en spellbound-aprendices. Con `./jugar.sh` o F5 se utiliza la carpeta predeterminada de Godot.

Elige una de las tres partidas y Grade 6 o 7. Pulsa Intro para comprobar y otra vez para avanzar. El aprendiz pronuncia las palabras del vocabulario con la voz Alba y deletrea las demás. El Archimago corrige los errores. El audio funciona sin conexión.

Tres aciertos acumulados (45 XP) desbloquean cuatro apariencias y un apodo. Pulsa el retrato para personalizar o el nombre para cambiar de partida. Cada acierto suma 10 monedas y 15 XP. Cada 100 XP subes de nivel. Los fallos regresan en la sesión.

La mochila abre la tienda. Pulsa un artículo disponible para comprarlo con oro del juego. Las compras son coleccionables, sin efectos visuales todavía. El progreso de los tres aprendices queda en user://apprentices.cfg. No se guarda la posición del mazo.

## Colaborar
Abre esta carpeta con Claude Code mediante `claude` o con Codex. Consulta AGENTS.md. Ejecuta `./test.sh` en Linux para comprobar los dos cursos, audio, errores, XP, inventario y guardado aislado.

![Vista del prototipo](docs/preview.jpg)

## Bienvenida del Archimago
Tras los tres aciertos, elige el aspecto y pulsa Elegir personaje. Al desaparecer la capucha, el Archimago pregunta el nombre. Escríbelo y pulsa Intro o Guardar. La bienvenida se genera en el equipo, en inglés británico. El nombre queda en la partida local.

El generador usa el intérprete ~/.local/opt/spellbound/voice/v/bin/python con piper_tts, numpy y praat-parselmouth, y el modelo alba.onnx con su alba.onnx.json en ~/.local/opt/spellbound/voice/. Si falta el motor, se reproduce una bienvenida genérica y el nombre sigue apareciendo en pantalla. El sonido de campanas se regenera con tools/chimes.py.

## Dificultad y comentarios del Archimago

Cada curso tiene 80 palabras. En una partida nueva, las primeras 16 son cortas y las 16 siguientes amplían la dificultad. Después se incorporan las 48 anteriores, primero las más cortas. Cada mazo comienza con cuatro palabras de calentamiento. Al volver a entrar, se mezclan las etapas alcanzadas según la experiencia acumulada. Los errores reaparecen después de otras tres palabras si quedan suficientes en el mazo.

Con un nombre guardado, el Archimago comenta la segunda respuesta y luego una cada tres a cinco respuestas. Hay ocho felicitaciones y ocho mensajes de ánimo. Cada grupo se baraja por separado. Tras un fallo se oye primero la pronunciación correcta. Avanzar, repetir o abrir el menú cancela los comentarios pendientes. Estas voces usan el mismo motor local que la bienvenida.

## El guardián del puente

Tras tres aciertos y la elección de nombre, pulsa Bosque Encantado bajo el retrato. El Archimago entrega el Bastón de aprendiz. Cada turno se elige una acción y se escribe la palabra en inglés. Repetir y Oír frase no consumen turno.

- El bastón causa 15 de daño y no gasta maná.
- La bola de fuego pide una palabra de la segunda etapa y causa 25 de daño por 1 de maná.
- La curación recupera hasta 20 puntos por 1 de maná. El slime no contraataca si te curas.
- Si fallas, pierdes 12 de vida y conservas el maná. Oirás la corrección. Un ataque acertado recibe 5 de daño si el slime sigue en pie.

Cada victoria da 20 de oro y 30 XP. La insignia aparece una sola vez en la mochila. Salir del bosque abandona el combate actual. Los combates empiezan con 60 de vida y 2 de maná. Los cuatro perfiles visuales usan la misma capa de viaje en esta primera misión.
