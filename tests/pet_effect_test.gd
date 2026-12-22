extends SceneTree
# Prueba de pet_effect con el motor puro (sin partidas ni perfiles reales).

const Battle = preload("res://battle.gd")
var failures = 0

func make(pet, stage, zone = 0, prot = 0):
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
	# Dragón: daño adicional limitado a la vida rival restante.
	var b = make("dragon", 3)
	b.resolve("attack", true)
	check("dragón ataque", b.pet_effect, 6)
	b = make("dragon", 3)
	b.slime_hp = 18
	b.resolve("attack", true)
	check("dragón ataque limitado", b.pet_effect, 3)
	b = make("dragon", 3)
	b.slime_hp = 4
	b.resolve("attack", true)
	check("dragón ataque sin exceso", b.pet_effect, 0)
	b = make("dragon", 2)
	b.resolve("fire", true)
	check("dragón fuego", b.pet_effect, 4)
	b = make("dragon", 2)
	b.slime_hp = 26
	b.resolve("fire", true)
	check("dragón fuego limitado", b.pet_effect, 1)
	b = make("dragon", 3)
	b.resolve("attack", false)
	check("dragón fallo", b.pet_effect, 0)
	b = make("dragon", 3)
	b.resolve("heal", true)
	check("dragón cura", b.pet_effect, 0)
	b = make("dragon", 0)
	b.resolve("attack", true)
	check("dragón huevo", b.pet_effect, 0)

	# Búho: daño realmente bloqueado tras la armadura.
	b = make("owl", 3)
	b.resolve("attack", false)
	check("búho fallo", b.pet_effect, 3)
	b = make("owl", 3, 0, 2)
	b.resolve("attack", false)
	check("búho con armadura", b.pet_effect, 3)
	b = make("owl", 3, 0, 11)
	b.resolve("attack", false)
	check("búho bloqueo parcial", b.pet_effect, 1)
	b = make("owl", 3, 0, 12)
	b.resolve("attack", false)
	check("búho armadura total", b.pet_effect, 0)
	b = make("owl", 3)
	b.resolve("attack", true)
	check("búho contraataque corto", b.pet_effect, 3)
	b = make("owl", 3)
	b.slime_hp = 1
	b.resolve("attack", true)
	check("búho sin contraataque", b.pet_effect, 0)
	b = make("owl", 3)
	b.resolve("heal", true)
	check("búho cura sin golpe", b.pet_effect, 0)

	# Zorro: curación efectiva tras límites.
	b = make("fox", 3)
	b.hp = 50
	b.resolve("attack", true)
	check("zorro cura", b.pet_effect, 6)
	b = make("fox", 3)
	b.resolve("attack", true)
	check("zorro tope parcial", b.pet_effect, 5)
	b = make("fox", 3)
	b.resolve("heal", true)
	check("zorro tope total", b.pet_effect, 0)
	b = make("fox", 3)
	b.hp = 30
	b.resolve("heal", true)
	check("zorro tras curar", b.pet_effect, 6)
	b = make("fox", 3)
	b.hp = 5
	b.resolve("attack", true)
	check("zorro hp 5 tras golpe", b.pet_effect, 0)
	b = make("fox", 3)
	b.hp = 6
	b.resolve("attack", true)
	check("zorro rescata", b.pet_effect, 6)
	b = make("fox", 3)
	b.hp = 40
	b.resolve("attack", false)
	check("zorro fallo", b.pet_effect, 0)

	# Sin mascota, huevo, turnos inválidos y reinicio entre turnos.
	b = make("", -1)
	b.hp = 40
	b.resolve("attack", true)
	check("sin mascota", b.pet_effect, 0)
	b = make("fox", 0)
	b.hp = 40
	b.resolve("attack", true)
	check("zorro huevo", b.pet_effect, 0)
	b = make("dragon", 3)
	b.resolve("attack", true)
	b.resolve("dance", true)
	check("acción desconocida", b.pet_effect, 0)
	b = make("dragon", 3)
	b.resolve("attack", true)
	b.mana = 0
	check("fuego sin maná devuelve false", b.resolve("fire", true), false)
	check("fuego sin maná", b.pet_effect, 0)
	b = make("dragon", 3)
	b.resolve("attack", true)
	b.slime_hp = 0
	check("combate acabado devuelve false", b.resolve("attack", true), false)
	check("combate acabado", b.pet_effect, 0)
	b = make("owl", 3)
	b.resolve("attack", false)
	b.hp = 0
	b.resolve("attack", false)
	check("combate perdido", b.pet_effect, 0)

	# Nutria: recupera maná con ataques básicos acertados, según la fase.
	for stage in [1, 2, 3]:
		b = make("otter", stage)
		b.enemy_max = 500
		b.slime_hp = 500
		b.mana = 0
		for i in 3 - stage:
			b.resolve("attack", true)
			check("nutria aún sin maná", b.mana, 0)
		b.resolve("attack", true)
		check("nutria fase %d maná" % stage, b.mana, 1)
		check("nutria fase %d efecto" % stage, b.pet_effect, 1)
	b = make("otter", 3)
	b.resolve("attack", true)
	check("nutria maná lleno", b.pet_effect, 0)
	b.mana = 0
	b.resolve("attack", false)
	check("nutria fallo", b.mana, 0)
	b = make("otter", 3)
	b.mana = 1
	b.resolve("fire", true)
	check("nutria no regenera con hechizos", b.mana, 0)
	b = make("otter", 0)
	b.mana = 0
	b.resolve("attack", true)
	check("nutria huevo", b.mana, 0)

	# Lince: daño extra solo en hechizos de elemento.
	b = make("lynx", 3)
	b.resolve("fire", true)
	check("lince fuego", b.slime_hp, 45 - 34)
	check("lince efecto", b.pet_effect, 9)
	b = make("lynx", 2)
	b.known = ["fire", "ice"]
	b.resolve("ice", true)
	check("lince hielo", b.slime_hp, 45 - 24)
	check("lince hielo efecto", b.pet_effect, 6)
	b = make("lynx", 3)
	b.slime_hp = 30
	b.resolve("fire", true)
	check("lince limitado", b.pet_effect, 5)
	b = make("lynx", 3)
	b.resolve("attack", true)
	check("lince no suma al ataque", b.slime_hp, 45 - 15)
	b.resolve("fire", false)
	check("lince fallo", b.pet_effect, 0)
	b = make("lynx", 0)
	b.resolve("fire", true)
	check("lince huevo", b.pet_effect, 0)

	# Unicornio: evita un golpe mortal una sola vez por combate.
	for stage in [1, 2, 3]:
		b = make("unicorn", stage)
		b.hp = 12
		b.resolve("attack", false)
		var kept = [1, 10, 12][stage - 1]
		check("unicornio fase %d salva" % stage, b.hp, kept)
		check("unicornio fase %d efecto" % stage, b.pet_effect, kept)
		check("unicornio fase %d daño real" % stage, b.enemy_damage, 12 - kept)
		check("unicornio gastado", b.unicorn_ready(), false)
	b.hp = 5
	b.resolve("attack", false)
	check("unicornio solo una vez", b.status(), "lost")
	b.encounter(0)
	check("unicornio vuelve en otro combate", b.unicorn_ready(), true)
	b = make("unicorn", 3)
	b.resolve("attack", false)
	check("unicornio sin golpe mortal", b.pet_effect, 0)
	check("unicornio sigue disponible", b.unicorn_ready(), true)
	b = make("unicorn", 0)
	b.hp = 5
	b.resolve("attack", false)
	check("unicornio huevo", b.status(), "lost")

	# Pista de aventura: solo mascotas nacidas.
	check("pista nacida", make("otter", 1).grants_hint(), true)
	check("pista huevo", make("otter", 0).grants_hint(), false)
	check("pista sin mascota", make("", -1).grants_hint(), false)

	if failures == 0:
		print("PASS")
	quit(1 if failures > 0 else 0)
