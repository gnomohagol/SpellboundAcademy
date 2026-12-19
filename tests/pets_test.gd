extends SceneTree
# Pruebas de mascotas. Usa un archivo temporal: nunca toca las partidas reales.

const Progress = preload("res://progress.gd")
const Battle = preload("res://battle.gd")
const TMP = "user://pets_test_tmp.cfg"

var failures = 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)

func cleanup() -> void:
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))

func train(p, profile, n) -> void:
	for i in n: p.train_pet(profile)

func fight(p, profile, id, points) -> Object:
	p.set_stat(profile, "gold", 100)
	p.adopt(profile, id)
	train(p, profile, points)
	var b = Battle.new()
	b.configure(p, profile)
	return b

func _init():
	cleanup()
	# Partida antigua sin mascotas.
	var old = ConfigFile.new()
	old.set_value("Ana", "gold", 100)
	old.set_value("Ana", "xp", 0)
	old.set_value("Ana", "items", [])
	old.save(TMP)
	var p = Progress.new(TMP)
	check(p.load_error == OK, "la partida antigua carga")
	check(p.active_pet("Ana") == "", "sin mascota activa por defecto")
	check(p.pet_points("Ana", "dragon") == -1, "sin huevo = -1")
	check(p.pet_stage("Ana", "dragon") == -1, "fase -1 sin huevo")
	check(not p.train_pet("Ana"), "no se entrena sin mascota")
	var b0 = Battle.new()
	b0.configure(p, "Ana")
	check(b0.pet_id == "" and b0.pet_stage == -1, "batalla sin mascota")

	# Adopción.
	check(not p.adopt("Ana", "unicorn"), "id inválido")
	check(p.adopt("Ana", "dragon"), "primer huevo")
	check(p.gold("Ana") == 100, "primer huevo gratis")
	check(p.active_pet("Ana") == "dragon" and p.pet_points("Ana", "dragon") == 0, "dragón activo con 0")
	check(not p.adopt("Ana", "dragon"), "no duplica")
	check(p.adopt("Ana", "fox") and p.gold("Ana") == 60, "segundo huevo cuesta 40")
	check(p.active_pet("Ana") == "fox", "el nuevo se activa")
	check(p.select_pet("Ana", "dragon") and p.active_pet("Ana") == "dragon", "select_pet")
	check(not p.select_pet("Ana", "owl"), "no se selecciona sin huevo")
	p.set_stat("Ana", "gold", 10)
	check(not p.adopt("Ana", "owl") and p.gold("Ana") == 10, "sin oro no adopta")
	p.set_stat("Ana", "items", ["Búho de nieve"])
	check(p.adopt("Ana", "owl") and p.gold("Ana") == 10, "búho gratis con Búho de nieve")

	# Entrenamiento y fases.
	p.select_pet("Ana", "dragon")
	var expected = {0:0, 4:0, 5:1, 14:1, 15:2, 29:2, 30:3}
	for n in expected:
		p.set_stat("Ana", "pets", {"dragon": n})
		check(p.pet_stage("Ana", "dragon") == expected[n], "fase con %d puntos" % n)
	p.set_stat("Ana", "pets", {"dragon": 29})
	check(p.train_pet("Ana") and p.pet_points("Ana", "dragon") == 30, "llega a 30")
	check(not p.train_pet("Ana") and p.pet_points("Ana", "dragon") == 30, "máximo 30")

	# Guardado y recarga.
	check(p.save() == OK, "guarda")
	var q = Progress.new(TMP)
	check(q.load_error == OK and q.pet_points("Ana", "dragon") == 30 and q.active_pet("Ana") == "dragon", "recarga")
	var bad = ConfigFile.new()
	bad.set_value("Ana", "gold", 0)
	bad.set_value("Ana", "xp", 0)
	bad.set_value("Ana", "items", [])
	bad.set_value("Ana", "pets", {"cat": 1})
	bad.save(TMP)
	check(Progress.new(TMP).load_error != OK, "rechaza mascotas inválidas")

	# Combate (zona 0, sin equipo).
	var r = Progress.new("user://pets_test_unused.cfg")
	var d = fight(r, "D", "dragon", 30)
	check(d.pet_id == "dragon" and d.pet_stage == 3, "configure expone dragón adulto")
	d.resolve("attack", true)
	check(d.slime_hp == 45 - 21, "dragón +6 en ataque")
	d = fight(r, "D", "dragon", 0)
	d.pet_stage = 3
	d.resolve("fire", true)
	check(d.slime_hp == 45 - 31, "dragón +6 en fuego")
	d.resolve("heal", true)
	check(d.hp == 60, "dragón no afecta a curar")
	var o = fight(r, "O", "owl", 30)
	o.resolve("attack", false)
	check(o.hp == 60 - 9, "búho resta 3 al fallo")
	var o2 = fight(r, "O2", "owl", 5)
	o2.resolve("attack", true)
	check(o2.hp == 60 - 4, "búho bebé resta 1 al contraataque")
	var f = fight(r, "F", "fox", 15)
	f.hp = 40
	f.resolve("attack", true)
	check(f.hp == 40 - 5 + 4, "zorro cura 4 tras acierto")
	f.resolve("attack", false)
	check(f.hp == 39 - 12, "zorro no cura al fallar")
	var f2 = fight(r, "F2", "fox", 30)
	f2.hp = 8
	f2.resolve("attack", true)
	check(f2.hp == 8 - 5 + 6, "zorro adulto cura 6 si sigue vivo")
	f2.hp = 5
	f2.resolve("attack", true)
	check(f2.hp == 0 and f2.status() == "lost", "zorro no cura si muere")

	cleanup()
	if failures == 0:
		print("PASS")
	else:
		printerr("%d fallos" % failures)
	quit(0 if failures == 0 else 1)
