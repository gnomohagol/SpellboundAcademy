# Spellbound Academy · Guía de colaboración

Explica los cambios en español. Conserva el vocabulario y la voz en inglés británico. Trabaja en una rama por tarea y revisa git status antes de editar. No sobrescribas trabajo ajeno. No subas el repositorio ni partidas a servicios externos sin autorización.

- academy.tscn y academy.gd contienen el prototipo. art/academy.png es el concepto original con controles dibujados. Los controles reales se superponen en coordenadas 1672 × 941.
- data/words.json contiene 48 palabras por curso. Cada palabra requiere voice/{word}_word.wav y voice/{word}_sentence.wav. Conserva las mayúsculas en las rutas.
- Mantén los perfiles locales y anónimos. No cambies las claves de guardado sin una migración. Usa ./test.sh para las pruebas. Comprueba visualmente el juego tras cambiar la interfaz.
- Próxima tarea sugerida para Claude: separar progreso e inventario en un módulo independiente de la escena, con pruebas de compatibilidad de partidas. Mantener el comportamiento actual.
- Después: separar ilustraciones y controles, animar al mago, mejorar la voz y permitir equipar objetos y mascotas. Más adelante, dictado por micrófono opcional y aventura RPG que comparta inventario. No grabar audio por defecto.
