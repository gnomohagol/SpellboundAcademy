# Spellbound Academy · Explorar y decorar

**Diseño de referencia · 19 de diciembre de 2026**

La versión jugable cubre las siete regiones. Desde Adventure Map, elige una región y pulsa un destino. El aprendiz sigue el camino automáticamente. Las flechas recorren los destinos, Intro confirma y Escape vuelve. Continue avanza una parada. Cada reto desbloquea el paso siguiente. El diario muestra todos los encargos. En My Room elige una zona, prueba una pieza y pulsa Save. Wardrobe abre el probador.

El progreso se guarda por perfil en `adventure_v1`. Cada cofre requiere dos palabras distintas. Se guarda la primera junto con el acierto hasta abrir el cofre. Las partidas antiguas conservan el acierto aunque se desconozca la primera palabra. La tienda también habilita Ice Spell automáticamente para propietarios anteriores y nuevos. Un acierto gasta un punto de maná, inflige 18 de daño y bloquea la réplica de ese turno.

El diseño original que sigue describe la intención y ejemplos de recorrido. En el juego los caminos se calculan entre destinos y las pistas usan texto y destellos.

El aprendiz encuentra una pluma junto al sendero, sigue las pistas de una guardabosques y descubre un cofre entre las raíces. Al volver a la Academia, coloca la lámpara que ha encontrado junto a su cama. La habitación cuenta así la historia de sus viajes.

## 1. Mapa explorable

Se conservan las siete regiones, la niebla y el acceso actual a la aventura con 45 XP y un alias. Al elegir una región disponible se abre un mapa local. Hay que aceptar la misión, superar un dictado, reconocer la palabra del Guardián del Eco, vencer en la primera emboscada, abrir el cofre con dos palabras, superar otro dictado, completar la letra de la Tejedora de Runas, superar otra emboscada y vencer al guardián antes de llegar al jefe. Vencer al enemigo sigue abriendo la región siguiente. Las capas siguen dependiendo de la ortografía perfecta durante el combate.

Para la primera versión se propone viajar por caminos entre puntos conectados. Con ratón o toque se elige un destino adyacente. Con flechas se selecciona el camino y con Intro se confirma. El avatar recorre el tramo con su capa y su mascota. Un contorno señala el destino y un rótulo indica su nombre. Escape vuelve al mapa regional.

### Primer recorrido por Enchanted Forest

~~~text
Entrada ─── Claro de la guardabosques ─── Puente ─── Forest Slime
                    │                       │
              Roble hueco              Orilla del río
                    │
              Cofre oculto
~~~

El claro ofrece la misión. En la orilla se encuentra una pluma que da una pista sobre el roble. Quien descubra el roble antes puede investigarlo igualmente. El diario reconoce las acciones previas. Al regresar se recupera el último punto seguro y se conserva la opción de volver a la Academia.

## 2. Cofres secretos

Cada región contiene un cofre permanente por aprendiz. Una señal visual y una pista escrita permiten descubrirlo incluso con el sonido desactivado. El mapa muestra el recuento regional sin revelar el escondite. Tras descubrirlo, el cofre queda marcado como cerrado o abierto.

Para abrirlo, el aprendiz escucha y escribe dos palabras de su curso. Puede repetir el audio, escuchar la frase de ejemplo y volver a intentarlo sin perder oro. Cada acierto queda registrado. Los errores aquí no afectan a la capa del combate. Al segundo acierto se guardan juntos el objeto y la apertura. Si falla el guardado, se ofrece reintentar sin duplicar la recompensa.

| Región | Pista ambiental | Decoración del cofre | Lugar |
|---|---|---|---|
| Enchanted Forest | Luciérnagas entre las raíces | Lámpara de bellota | Mesilla |
| Ruined Tower | Una piedra con una runa invertida | Tapiz de constelaciones | Pared |
| Crystal Glacier | Huellas que terminan ante el hielo | Alfombra de copos | Suelo |
| Ash Volcano | Una grieta que emite destellos | Huevo de obsidiana | Estantería |
| Midnight Castle | Una sombra con forma de luna | Dosel de medianoche | Cama |

## 3. Misiones de personajes

El diario, accesible desde la Academia y el mapa, muestra quién ofrece la misión, el siguiente paso, el progreso y el premio. Se puede seguir una misión en pantalla y conservar las demás abiertas. Los personajes usan frases breves en inglés británico. El vocabulario evaluado procede del banco de palabras del curso seleccionado.

| Personaje y región | Encargo | Premio al regresar |
|---|---|---|
| Guardabosques del bosque | Encontrar la pluma e investigar el roble | Retrato de búho |
| Bibliotecario de la torre | Recuperar dos páginas por caminos distintos | Libros flotantes |
| Cartógrafa del glaciar | Localizar tres señales en el hielo | Mapa enmarcado |
| Herrero del volcán | Encender dos braseros mediante dictados | Farol de cobre |
| Astrónoma del castillo | Reunir tres fragmentos de una constelación | Alfombra lunar |

### Ejemplo jugable propuesto · The Lost Feather

1. En el claro, la guardabosques pregunta “Can you find the owl’s feather?” El aprendiz puede aceptar o seguir hacia el puente.
2. En la orilla, al recoger la pluma, el diario muestra “Look inside the hollow oak.”
3. Al examinar el roble aparece el cofre. La misión ya se puede entregar aunque se deje el cofre para más tarde.
4. De vuelta en el claro, la guardabosques entrega el retrato. El diario marca la misión como completada y ofrece “Visit my room”.

El premio del personaje y el del cofre se reciben una sola vez y son independientes. Repetir un combate o cambiar de región no reinicia la misión.

## 4. Habitación de cada aprendiz

**My Room** se abre desde la Academia. Cada perfil empieza con una cama, una mesilla, una estantería, una pared y una zona para alfombras. La mascota activa descansa junto a la cama. Un perchero muestra la capa equipada y permite abrir el probador.

Al seleccionar una zona aparecen los objetos compatibles. Se puede previsualizar, colocar, quitar o cancelar. Sustituir un objeto lo devuelve a la colección. Los objetos pendientes muestran una pista sobre su región. Las decoraciones son cosméticas y no modifican el combate.

La lámpara y el farol comparten la mesilla. El tapiz, el retrato y el mapa comparten la pared. Los libros y el huevo comparten la estantería. Las dos alfombras comparten el suelo. El dosel se coloca en la cama.

## 5. Guardado y comprobaciones

Usar la clave estable del aprendiz, independiente del alias. Añadir campos opcionales para ubicación, descubrimientos, aciertos de cofres, objetivos, recompensas y decoración por zona. Usar identificadores estables independientes de los textos traducidos. Las partidas anteriores empiezan con una habitación básica y conservan regiones, mascotas, equipo, oro y XP.

La primera entrega propuesta comprende el bosque, la guardabosques, un cofre y la habitación con lámpara y retrato. Antes de extenderla a las otras cuatro regiones, comprobar lo siguiente.

- Salir del combate del guardián sin ganar mantiene bloqueado al jefe.
- Encontrar la pluma antes de hablar con la guardabosques cuenta para el encargo.
- Salir tras el primer acierto y volver conserva ese acierto.
- Abrir el cofre y entregar la misión en cualquier orden concede ambos premios una sola vez.
- Cancelar una decoración conserva la anterior. Al reiniciar, cada aprendiz recupera su propia habitación incluso si cambia de alias.
- Un fallo de escritura permite reintentar sin perder objetos ni sobrescribir una partida dañada.

## Magia elemental

En Shop & Equipment, Spells vende los hechizos por 40 de oro y Staves vende los bastones por 55. Fireball se conoce desde el principio. Tras comprar un bastón, pulsa Equip. Cada bastón hace 20 de daño básico y añade 6 al hechizo de su elemento. El hechizo se aprende por separado.

Cada acierto mágico consume un punto de maná. Fuego causa 25 de daño, hielo causa 18 y evita la réplica, tierra causa 22 y reduce la réplica en 4, agua causa 16 y recupera 10 de salud antes de la réplica, luz causa 12 y recupera 6 sin réplica, y rayo causa 30. Naturaleza inflige 19 de daño e inmoviliza al enemigo durante ese turno. Con el bastón de Naturaleza inflige 25, o 35 contra el gólem de hielo.

## Debilidades elementales

La debilidad da un 50 % más de daño base salvo contra el dragón de amatista, que recibe 30 puntos adicionales de luz. El juego redondea la bonificación al entero más próximo, hacia arriba en los empates, y después suma el bastón y la mascota cuando corresponda. El botón ya incluye todas las bonificaciones. La línea inferior indica cuánto aporta la debilidad.

| Enemigo | Debilidad | Daño sin equipo ni mascota |
|---|---|---|
| Forest Slime | Tierra | 33 |
| Tower Goblin | Rayo | 45 |
| Ice Golem | Fuego o naturaleza | 38 o 29 |
| Fire Salamander | Agua o hielo | 24 o 27 |
| Amethyst Dragon | Luz | 42 |
| Abyssal Serpent | Rayo | 45 |
| Solar Gryphon | Hielo | 27 |

La ventaja solo aumenta el daño. Los efectos de curación, protección y congelación se mantienen.

## Emboscadas

Las paradas 4 y 8 de cada ruta tienen un combate antes del cofre y del guardián, respectivamente. Al volver a una parada superada, pulsa «Challenge again» para combatir de nuevo. Ganar da oro y experiencia. Solo el jefe desbloquea la región siguiente.

| Región | Primera emboscada | Segunda emboscada |
|---|---|---|
| Bosque | Rata de bosque | Lobo gris |
| Torre | Rata acorazada | Gárgola |
| Glaciar | Leopardo de las nieves | Oso glaciar |
| Volcán | Escorpión de magma | Jabalí de brasas |
| Castillo | Murciélago vampiro | Centinela hueco |
| Templo | Morena de arrecife | Pulpo rojo |
| Ciudadela | León alado | Carnero del trueno |
