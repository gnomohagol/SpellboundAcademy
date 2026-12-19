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

	if failures == 0:
		print("PASS")
	quit(1 if failures > 0 else 0)
