extends SceneTree
const Battle = preload("res://battle.gd")
const Progress = preload("res://progress.gd")

var failures = 0

func _initialize():
	call_deferred("run")

func check(condition, label):
	if not condition:
		failures += 1
		printerr("FALLO: ", label)

func run():
	# Ruta inexistente y sin llamar a save(): nunca se escribe una partida real.
	var p = Progress.new("/tmp/spellbound_battle_nunca_guardado.cfg")
	var b = Battle.new()
	check(b.hp == 60 and b.slime_hp == 45 and b.mana == 2 and b.status() == "playing", "estado inicial")
	check(not b.resolve("dance", true) and b.hp == 60, "acción inválida")
	check(b.resolve("attack", true) and b.slime_hp == 30 and b.hp == 55 and b.mana == 2, "attack acierto")
	check(b.resolve("fire", false) and b.mana == 2 and b.hp == 43 and b.slime_hp == 30, "fallo sin gastar maná")
	check(b.resolve("fire", true) and b.slime_hp == 5 and b.mana == 1 and b.hp == 38, "fire acierto")
	check(b.resolve("heal", true) and b.hp == 58 and b.mana == 0, "heal acierto sin contraataque")
	check(not b.resolve("fire", true) and not b.resolve("heal", true) and b.hp == 58, "sin maná")
	check(not b.claim(p, "Aprendiz"), "claim antes de ganar")
	check(b.resolve("attack", true) and b.slime_hp == 0 and b.hp == 58 and b.status() == "won", "victoria")
	check(not b.resolve("attack", true), "combate acabado")
	# Perfil que ya tiene la insignia: no se duplica.
	p.set_stat("Aprendiz", "items", ["Insignia del bosque"])
	check(b.claim(p, "Aprendiz") and p.gold("Aprendiz") == 20 and p.xp("Aprendiz") == 30, "claim recompensa")
	check(p.items("Aprendiz") == ["Insignia del bosque"], "insignia sin duplicar")
	check(not b.claim(p, "Aprendiz") and p.gold("Aprendiz") == 20, "claim repetido")
	# Perfil nuevo: recibe la insignia.
	var q = Battle.new()
	q.slime_hp = 1
	q.resolve("attack", true)
	check(q.claim(p, "Otro") and p.items("Otro") == ["Insignia del bosque"], "insignia nueva")
	# Derrota y límite inferior de hp.
	var l = Battle.new()
	for i in 5: l.resolve("attack", false)
	check(l.hp == 0 and l.status() == "lost" and not l.resolve("attack", true), "derrota")
	check(not l.claim(p, "Perdedor") and p.gold("Perdedor") == 0, "sin claim al perder")
	# Debilidades: 10 zonas x 7 elementos, con y sin bastón, al resolver y con fallo.
	check(Battle.WEAKNESSES == [["earth"], ["lightning"], ["fire", "nature"], ["water", "ice"], ["light"], ["lightning"], ["ice"],["water","nature"],["fire"],["lightning"]], "tabla de debilidades")
	for z in 10:
		for element in Battle.ELEMENTS:
			var base = Battle.ELEMENTS[element][2]
			var bonus = roundi(base * 0.5) if element in Battle.WEAKNESSES[z] else 0
			if z==4 and element=="light": bonus = 30
			for staff in [false, true]:
				var w = Battle.new()
				w.encounter(z)
				w.max_mana = 3
				w.mana = 3
				w.affinity = element if staff else ""
				var expected = base + bonus + (6 if staff else 0)
				var label = "%s z%d bastón=%s" % [element, z, staff]
				check(w.weakness_bonus(element) == bonus, "bonus " + label)
				check(w.damage(element) == expected, "damage " + label)
				w.known = [element]
				var foe = w.slime_hp
				check(w.resolve(element, true) and foe - w.slime_hp == expected, "resolve " + label)
				var m = Battle.new()
				m.encounter(z)
				m.known = [element]
				m.affinity = element if staff else ""
				check(m.resolve(element, false) and m.slime_hp == m.enemy_max and m.mana == 2, "fallo " + label)
	# El dragón suma aparte del bonus de debilidad.
	var d = Battle.new()
	d.encounter(2)
	d.pet_id = "dragon"
	d.pet_stage = 3
	d.resolve("fire", true)
	check(d.slime_hp == 75 - (25 + 13 + 6), "dragón + debilidad")
	# Naturaleza: las raíces anulan la réplica solo si se acierta.
	var n = Battle.new()
	check(not n.can_use("nature"), "naturaleza sin aprender")
	n.known.append("nature")
	check(n.resolve("nature", true) and n.slime_hp == 45 - 19 and n.hp == 60 and n.mana == 1, "naturaleza acierto")
	check(not n.enemy_strikes and n.enemy_damage == 0, "raíces sin réplica")
	check(n.resolve("nature", false) and n.slime_hp == 45 - 19 and n.hp == 48 and n.mana == 1, "naturaleza fallo")
	check(n.enemy_strikes, "réplica al fallar")
	test_zones()
	test_guardians()
	print("PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func guardian(zone):
	var g = Battle.new()
	g.encounter(zone, true)
	return g

func test_zones():
	var bosses = ["Venom Splash", "Boulder Bash", "Glacier Spikes", "Flame Breath", "Violet Storm", "Abyssal Surge", "Solar Flare","Sandstorm","Spore Cascade","Gear Barrage"]
	var names = {}
	var hints = {}
	for z in 10:
		var boss = Battle.new()
		boss.encounter(z)
		check(boss.enemy_max == [45,60,75,90,105,120,135,150,165,180][z], "HP jefe z%d" % z)
		check(boss.enemy_power() == bosses[z], "ataque jefe z%d" % z)
		check(boss.guardian_hint() == "", "jefe sin pasiva z%d" % z)
		boss.resolve("attack", false)
		check(boss.guardian_event == "" and boss.hp == 60 - 12 - z and boss.slime_hp == boss.enemy_max, "jefe sin efecto z%d" % z)
		var g = guardian(z)
		check(g.enemy_max == 30 + z * 10, "HP guardián z%d" % z)
		check(g.enemy_power() != "" and g.enemy_power() != bosses[z], "ataque guardián z%d" % z)
		check(g.guardian_hint() != "" and g.guardian_hint().length() <= 48, "pista z%d" % z)
		names[g.enemy_power()] = true
		hints[g.guardian_hint()] = true
		# La pasiva no altera el daño ni el maná del jugador.
		g.resolve("fire", true)
		check(g.slime_hp == maxi(g.enemy_max - g.damage("fire"), 0) and g.mana == 1, "daño y maná intactos z%d" % z)
	check(names.size() == 10 and hints.size() == 10, "ataques y pasivas distintos")

func test_guardians():
	# 0: el fallo duele 2 más; el acierto no.
	var g = guardian(0)
	g.resolve("attack", false)
	check(g.enemy_damage == 14 and g.guardian_event != "", "guardián 0 fallo")
	g.resolve("attack", true)
	check(g.enemy_damage == 5 and g.guardian_event == "", "guardián 0 reinicio")

	# 1: cada tercer turno válido.
	g = guardian(1)
	for i in 2:
		g.resolve("attack", true)
		check(g.enemy_damage == 6 and g.guardian_event == "", "guardián 1 antes")
	g.resolve("dance", true)
	g.slime_hp = g.enemy_max # Que sobreviva para contraatacar.
	g.resolve("attack", true)
	check(g.enemy_damage == 9 and g.guardian_event != "", "guardián 1 tercer turno")

	# 2: el frío del fallo se cobra en el siguiente contraataque.
	g = guardian(2)
	g.resolve("attack", false)
	check(g.enemy_damage == 14 and g.guardian_event == "", "guardián 2 fallo")
	g.resolve("heal", true)
	check(g.enemy_damage == 0 and g.guardian_event == "", "guardián 2 curar conserva el frío")
	g.resolve("attack", true)
	check(g.enemy_damage == 9 and g.guardian_event != "", "guardián 2 frío")
	g.resolve("attack", true)
	check(g.enemy_damage == 7 and g.guardian_event == "", "guardián 2 consumido")

	# 3: furia por debajo de la mitad (HP 60).
	g = guardian(3)
	g.resolve("attack", true)
	check(g.enemy_damage == 8 and g.guardian_event == "", "guardián 3 sano")
	g.slime_hp = 40
	g.resolve("attack", true)
	check(g.enemy_damage == 10 and g.guardian_event != "", "guardián 3 furia")

	# 4: solo fallos consecutivos.
	g = guardian(4)
	g.resolve("attack", false)
	g.resolve("attack", true)
	g.resolve("attack", false)
	check(g.enemy_damage == 16 and g.guardian_event == "", "guardián 4 alterno")
	g.hp = 60 # Que la derrota no limite el daño medido.
	g.resolve("attack", false)
	check(g.enemy_damage == 20 and g.guardian_event != "", "guardián 4 sobrecarga")

	# 5: recupera vida al fallar, sin pasar del máximo.
	g = guardian(5)
	g.resolve("attack", false)
	check(g.slime_hp == 80 and g.guardian_event == "", "guardián 5 lleno")
	g.slime_hp = 78
	g.resolve("attack", false)
	check(g.slime_hp == 80 and g.guardian_event.contains("+2"), "guardián 5 tope")
	g.slime_hp = 40
	g.resolve("attack", false)
	check(g.slime_hp == 45 and g.guardian_event != "", "guardián 5 cura")

	# 6: solo el primer contraataque; encounter() lo reinicia.
	g = guardian(6)
	g.resolve("heal", true)
	check(g.guardian_event == "", "guardián 6 sin contraataque")
	g.resolve("attack", true)
	check(g.enemy_damage == 15 and g.guardian_event != "", "guardián 6 picado")
	g.resolve("attack", true)
	check(g.enemy_damage == 11 and g.guardian_event == "", "guardián 6 una vez")
	g.encounter(6, true)
	g.resolve("attack", true)
	check(g.enemy_damage == 15, "guardián 6 reiniciado")
