extends SceneTree
# Pruebas de mascotas. Usa un archivo temporal: nunca toca las partidas reales.

const Progress = preload("res://progress.gd")
const Battle = preload("res://battle.gd")
const Nursery = preload("res://nursery.gd")
const CompanionFx = preload("res://companion_fx.gd")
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
	# Evoluciona con el hechizo correcto cuando el entrenamiento se bloquea.
	for i in n:
		if not p.train_pet(profile):
			var id = p.active_pet(profile)
			if p.evolve(profile, id, p.pet_element(id)):
				p.train_pet(profile)
	var last = p.active_pet(profile)
	if last != "" and p.ready_to_evolve(profile, last):
		p.evolve(profile, last, p.pet_element(last))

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
	check(not p.adopt("Ana", "cat"), "id inválido")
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
		p.set_stat("Ana", "pet_evo", {})  # sin dato = partida antigua: fase por puntos
		check(p.pet_stage("Ana", "dragon") == expected[n], "fase con %d puntos" % n)
	p.set_stat("Ana", "pets", {"dragon": 29})
	check(p.train_pet("Ana") and p.pet_points("Ana", "dragon") == 30, "llega a 30")
	check(not p.train_pet("Ana") and p.pet_points("Ana", "dragon") == 30, "máximo 30")
	check(p.pet_stage("Ana", "dragon") == 2 and p.ready_to_evolve("Ana", "dragon"), "30 sin evolucionar sigue en fase 2")

	# Evolución, bloqueos y nombres (perfil nuevo).
	check(p.pet_element("dragon") == "nature" and p.pet_element("owl") == "ice" and p.pet_element("fox") == "fire" and p.pet_element("x") == "", "elementos")
	p.set_stat("Eva", "gold", 0)
	check(p.adopt("Eva", "fox") and p.pet_name("Eva", "fox") == "", "nombre por defecto vacío")
	for i in 4: p.train_pet("Eva")
	check(p.pet_stage("Eva", "fox") == 0, "huevo con 4")
	p.train_pet("Eva")
	check(p.pet_stage("Eva", "fox") == 1, "eclosión automática a 5")
	for i in 20: p.train_pet("Eva")
	check(p.pet_points("Eva", "fox") == 15 and p.pet_stage("Eva", "fox") == 1, "entrenamiento bloqueado en 15")
	check(p.ready_to_evolve("Eva", "fox") and not p.ready_to_evolve("Eva", "owl"), "lista en 15")
	check(not p.evolve("Eva", "fox", "ice") and not p.evolve("Eva", "owl", "ice"), "elemento o mascota incorrectos")
	check(p.evolve("Eva", "fox", "fire") and p.gold("Eva") == 0, "evoluciona sin oro")
	check(p.pet_stage("Eva", "fox") == 2 and not p.ready_to_evolve("Eva", "fox"), "fase 2 tras evolucionar")
	check(not p.evolve("Eva", "fox", "fire"), "no evoluciona dos veces")
	for i in 20: p.train_pet("Eva")
	check(p.pet_points("Eva", "fox") == 30 and p.pet_stage("Eva", "fox") == 2, "bloqueado en 30")
	check(not p.train_pet("Eva") and p.ready_to_evolve("Eva", "fox"), "lista en 30")
	check(p.evolve("Eva", "fox", "fire") and p.pet_stage("Eva", "fox") == 3, "fase 3")
	check(p.rename_pet("Eva", "fox", "Zoë-Ann d'Arc") and p.pet_name("Eva", "fox") == "Zoë-Ann d'Arc", "renombra")
	for bad in ["", " ", " Ana", "1234", "Rex!", "A\nB", "Abcdefghijklmno", "---"]:
		check(not p.rename_pet("Eva", "fox", bad), "nombre inválido: %s" % bad.c_escape())
	check(not p.rename_pet("Eva", "owl", "Hedwig") and not p.rename_pet("Eva", "cat", "Hedwig"), "solo mascotas propias")
	check(p.pet_name("Eva", "fox") == "Zoë-Ann d'Arc", "nombre intacto tras fallos")
	p.set_stat("Eva", "gold", 40)
	check(p.adopt("Eva", "owl") and p.rename_pet("Eva", "owl", "Ñandú") and p.pet_name("Eva", "owl") == "Ñandú", "renombra huevo")
	check(p.pet_name("Ana", "dragon") == "", "nombres aislados por perfil")

	# Partida antigua con etapas implícitas (fichero aparte).
	var LEG = "user://pets_test_legacy.cfg"
	var legacy = ConfigFile.new()
	for k in ["gold", "xp"]: legacy.set_value("Old", k, 0)
	legacy.set_value("Old", "items", [])
	legacy.set_value("Old", "pet", "dragon")
	legacy.set_value("Old", "pets", {"dragon": 20, "fox": 30, "owl": 14})
	legacy.save(LEG)
	var lp = Progress.new(LEG)
	check(lp.load_error == OK, "carga partida antigua con fases")
	check(lp.pet_stage("Old", "dragon") == 2 and lp.pet_stage("Old", "fox") == 3 and lp.pet_stage("Old", "owl") == 1, "conserva joven/adulta/bebé")
	check(lp.save() == OK, "guarda partida migrada")
	var lq = Progress.new(LEG)
	check(lq.pet_stage("Old", "dragon") == 2 and lq.pet_stage("Old", "fox") == 3 and lq.pet_points("Old", "fox") == 30, "migración persiste sin degradar")
	lq.select_pet("Old", "owl")
	check(lq.train_pet("Old") and not lq.train_pet("Old") and lq.pet_points("Old", "owl") == 15, "antigua con 14 se bloquea en 15")
	check(lq.evolve("Old", "owl", "ice") and lq.pet_stage("Old", "owl") == 2, "antigua evoluciona")
	lq.select_pet("Old", "dragon")
	check(lq.train_pet("Old") and lq.pet_stage("Old", "dragon") == 2, "antigua joven sigue entrenando")
	check(lq.rename_pet("Old", "dragon", "Smaug") and lq.save() == OK, "renombra y guarda")
	var lr = Progress.new(LEG)
	check(lr.pet_name("Old", "dragon") == "Smaug" and lr.pet_stage("Old", "owl") == 2 and lr.pet_stage("Old", "fox") == 3, "nombres y evolución persisten")
	var badn = ConfigFile.new()
	for k in ["gold", "xp"]: badn.set_value("Z", k, 0)
	badn.set_value("Z", "items", [])
	badn.set_value("Z", "pets", {"fox": 1})
	badn.set_value("Z", "pet_names", {"fox": "R2-D2!"})
	badn.save(LEG)
	check(Progress.new(LEG).load_error != OK, "rechaza nombre inválido guardado")
	badn.set_value("Z", "pet_names", {})
	badn.set_value("Z", "pet_evo", {"fox": 9})
	badn.save(LEG)
	check(Progress.new(LEG).load_error != OK, "rechaza evolución inválida")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LEG))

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

	# Familiares nuevos: adopción, crecimiento, evolución, guardado y combate.
	var elements = {"otter":"water", "lynx":"lightning", "unicorn":"light"}
	var NEW = "user://pets_test_new.cfg"
	if FileAccess.file_exists(NEW):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(NEW))
	var np = Progress.new(NEW)
	for id in elements:
		check(np.pet_element(id) == elements[id], "elemento de " + id)
		var b = fight(np, "N" + id, id, 30)
		check(b.pet_id == id and b.pet_stage == 3 and b.grants_hint(), "crece y evoluciona: " + id)
	check(np.save() == OK, "guarda familiares nuevos")
	var again = Progress.new(NEW)
	check(again.load_error == OK, "recarga familiares nuevos")
	for id in elements:
		check(again.active_pet("N" + id) == id and again.pet_stage("N" + id, id) == 3, "persiste " + id)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NEW))

	# Las seis tienen arte, textos, hechizos con audio y animación.
	check(Nursery.IDS.size() == 6, "seis mascotas")
	for id in Nursery.IDS:
		for stage in 4:
			var tex = Nursery.icon(id, stage)
			check(Rect2(Vector2.ZERO, tex.atlas.get_size()).encloses(tex.region), "región de %s fase %d" % [id, stage])
		check(Nursery.NAMES.has(id) and Nursery.perk(id, 0) != "", "textos de " + id)
		for word in Nursery.SPELLS.get(r.pet_element(id), [""]):
			check(ResourceLoader.exists(Nursery.audio_path(word)), "audio de %s: %s" % [id, word])
		for table in [CompanionFx.CUES, CompanionFx.COLOURS, CompanionFx.NAMES, CompanionFx.CUE_AT, CompanionFx.TEXT_AT]:
			check(table.has(id), "animación de " + id)
		for stage in [1, 2, 3]:
			var b = Battle.new()
			b.pet_id = id
			b.pet_stage = stage
			var fx = CompanionFx.new()
			fx.setup(Nursery, b)
			check(fx.pose != null and fx.rest != null, "pose de %s fase %d" % [id, stage])
			fx.audio.free()
			fx.free()

	cleanup()
	if failures == 0:
		print("PASS")
	else:
		printerr("%d fallos" % failures)
	quit(0 if failures == 0 else 1)
