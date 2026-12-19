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
	print("PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
