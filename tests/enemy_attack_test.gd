extends SceneTree
# Prueba del evento de contraataque (enemy_strikes, enemy_damage, enemy_power)
# con el motor puro, sin partidas ni perfiles reales.

const Battle = preload("res://battle.gd")
var failures = 0

func make(zone = 0, pet = "", stage = -1, prot = 0):
	var b = Battle.new()
	b.encounter(zone)
	b.pet_id = pet
	b.pet_stage = stage
	b.protection = prot
	return b

func check(name, got, want):
	if got != want:
		failures += 1
		print("FAIL ", name, ": obtenido ", got, ", esperado ", want)

func _init():
	# Cinco zonas: poder, golpe tras acierto (5 + zona) y tras fallo (12 + zona).
	var powers = ["Venom Splash", "Boulder Bash", "Glacier Spikes", "Flame Breath", "Violet Storm"]
	for z in range(5):
		var b = make(z)
		check("poder zona %d" % z, b.enemy_power(), powers[z])
		b.resolve("attack", true)
		check("acierto golpea zona %d" % z, b.enemy_strikes, true)
		check("acierto daño zona %d" % z, b.enemy_damage, 5 + z)
		check("acierto hp zona %d" % z, b.hp, 60 - 5 - z)
		b = make(z)
		b.resolve("attack", false)
		check("fallo golpea zona %d" % z, b.enemy_strikes, true)
		check("fallo daño zona %d" % z, b.enemy_damage, 12 + z)

	# Curar: sin contraataque.
	var h = make(2)
	h.hp = 30
	h.resolve("heal", true)
	check("curar golpea", h.enemy_strikes, false)
	check("curar daño", h.enemy_damage, 0)

	# Enemigo derrotado: sin contraataque.
	h = make(0)
	h.slime_hp = 1
	h.resolve("attack", true)
	check("enemigo muerto golpea", h.enemy_strikes, false)
	check("enemigo muerto daño", h.enemy_damage, 0)

	# Muerte: el daño se limita a los HP restantes.
	h = make(4)
	h.hp = 5
	h.resolve("attack", false)
	check("muerte golpea", h.enemy_strikes, true)
	check("muerte daño limitado", h.enemy_damage, 5)
	check("muerte hp", h.hp, 0)

	# Bloqueo: armadura reduce; armadura total sigue siendo contraataque.
	h = make(0, "", -1, 3)
	h.resolve("attack", false)
	check("armadura parcial daño", h.enemy_damage, 9)
	h = make(0, "", -1, 12)
	h.resolve("attack", false)
	check("armadura total golpea", h.enemy_strikes, true)
	check("armadura total daño", h.enemy_damage, 0)
	h = make(0, "owl", 3, 2)
	h.resolve("attack", true)
	check("búho absorbe todo golpea", h.enemy_strikes, true)
	check("búho absorbe todo daño", h.enemy_damage, 0)
	h = make(1, "owl", 3, 2)
	h.resolve("attack", false)
	check("búho y armadura daño", h.enemy_damage, 8)

	# Zorro: el daño se registra antes de su curación.
	h = make(0, "fox", 3)
	h.hp = 50
	h.resolve("attack", true)
	check("zorro golpea", h.enemy_strikes, true)
	check("zorro daño previo a curar", h.enemy_damage, 5)
	check("zorro hp final", h.hp, 51)
	check("zorro pet_effect", h.pet_effect, 6)

	# Turnos inválidos: el evento anterior se reinicia.
	h = make(0)
	h.resolve("attack", false)
	check("previo golpea", h.enemy_strikes, true)
	check("acción desconocida devuelve false", h.resolve("dance", true), false)
	check("acción desconocida golpea", h.enemy_strikes, false)
	check("acción desconocida daño", h.enemy_damage, 0)
	h.resolve("attack", false)
	h.mana = 0
	check("fuego sin maná devuelve false", h.resolve("fire", true), false)
	check("fuego sin maná golpea", h.enemy_strikes, false)
	check("fuego sin maná daño", h.enemy_damage, 0)
	h.resolve("attack", false)
	h.slime_hp = 0
	check("combate acabado devuelve false", h.resolve("attack", true), false)
	check("combate acabado golpea", h.enemy_strikes, false)
	check("combate acabado daño", h.enemy_damage, 0)

	if failures == 0:
		print("PASS")
	quit(1 if failures > 0 else 0)
