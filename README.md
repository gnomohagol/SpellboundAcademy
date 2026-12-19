# Spellbound Academy

Juego local de ortografía inglesa para familias. Godot 4.4.1, GDScript y arte medieval cartoon en 2D.

## Jugar en Linux
Ejecuta `./jugar.sh` o importa project.godot en Godot 4.4.1 y pulsa F5. Para otro motor compatible, define GODOT con la ruta al ejecutable. En el primer inicio se importan los recursos.

Elige aprendiz y Grade 6 o 7. Escucha, escribe y pulsa Intro dos veces, primero para comprobar y luego para avanzar. Repetir y Oír una frase reproducen audio local de eSpeak NG en inglés británico. Se aceptan mayúsculas y minúsculas. Cada acierto suma 10 monedas y 15 XP. Cada 100 XP subes de nivel. La dificultad se elige manualmente. Los fallos regresan en la sesión.

La mochila abre la tienda. Pulsa un artículo disponible para comprarlo con oro del juego. Las compras son coleccionables, sin efectos visuales todavía. El progreso de los tres aprendices queda en user://apprentices.cfg. No se guarda la posición del mazo.

## Colaborar
Abre esta carpeta con Claude Code mediante `claude` o con Codex. Consulta AGENTS.md. Ejecuta `./test.sh` en Linux para comprobar los dos cursos, audio, errores, XP, inventario y guardado aislado.

![Vista del prototipo](docs/preview.jpg)
