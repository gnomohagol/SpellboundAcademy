extends SceneTree
# Pruebas de equipamiento. Usa un archivo temporal: nunca toca las partidas reales.

const Progress = preload("res://progress.gd")
const Battle = preload("res://battle.gd")
const TMP = "user://equipment_test_tmp.cfg"

var failures = 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)

func cleanup() -> void:
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))

func _init():
	cleanup()
	# Partida antigua sin "equipment".
	var old = ConfigFile.new()
	old.set_value("Ana", "gold", 100)
	old.set_value("Ana", "xp", 10)
	old.set_value("Ana", "items", ["Bastón lunar", "Espada de ámbar", "Armadura de plata", "Armadura de bronce", "Capa de estrellas", "Poción"])
	old.save(TMP)

	var p = Progress.new(TMP)
	check(p.load_error == OK, "la partida antigua carga")
	for slot in ["weapon", "armor", "cape"]:
		check(p.equipped("Ana", slot) == "", "sin equipo inicial en " + slot)

	# Reglas de equip.
	check(not p.equip("Ana", "Poción"), "objeto no equipable")
	check(not p.equip("Ana", "Objeto inexistente"), "objeto desconocido")
	check(not p.equip("Luis", "Bastón lunar"), "perfil sin el objeto")
	check(p.equip("Ana", "Bastón lunar"), "equipar bastón")
	check(p.equipped("Ana", "weapon") == "Bastón lunar", "bastón equipado")
	check(p.equip("Ana", "Espada de ámbar"), "cambiar a espada")
	check(p.equipped("Ana", "weapon") == "Espada de ámbar", "la espada sustituye al bastón")
	check(p.equip("Ana", "Armadura de plata"), "equipar plata")
	check(p.equip("Ana", "Capa de estrellas"), "equipar capa")
	check(p.equip("Ana", "Capa de estrellas") and p.equipped("Ana", "cape") == "", "alterna: quitar capa")
	check(p.equip("Ana", "Capa de estrellas"), "volver a equipar capa")

	# Persistencia y compatibilidad.
	check(p.save() == OK, "guardar")
	var q = Progress.new(TMP)
	check(q.load_error == OK, "recargar")
	check(q.equipped("Ana", "weapon") == "Espada de ámbar", "persiste arma")
	check(q.equipped("Ana", "armor") == "Armadura de plata", "persiste armadura")
	check(q.equipped("Ana", "cape") == "Capa de estrellas", "persiste capa")
	check(q.gold("Ana") == 100 and q.xp("Ana") == 10, "oro y xp intactos")
	check(q.equipped("Luis", "weapon") == "", "otros perfiles no se ven afectados")

	# Battle.new() sin configurar sigue igual.
	var b = Battle.new()
	check(b.attack_damage == 15 and b.protection == 0 and b.max_mana == 2 and b.mana == 2, "valores base")
	b.resolve("attack", true)
	check(b.slime_hp == 45 - 15 and b.hp == 60 - 5, "ataque base")

	# Configurado con equipo completo.
	b = Battle.new()
	b.configure(q, "Ana")
	check(b.attack_damage == 23 and b.protection == 3 and b.max_mana == 3 and b.mana == 3, "equipo completo")
	b.resolve("attack", true)
	check(b.slime_hp == 45 - 23 and b.hp == 60 - 2, "ataque con espada y plata")
	b.resolve("attack", false)
	check(b.hp == 60 - 2 - 9, "fallo resta protección")

	# Variantes.
	q.equip("Ana", "Armadura de bronce")
	q.equip("Ana", "Espada de ámbar")
	q.equip("Ana", "Bastón lunar")
	q.equip("Ana", "Capa de estrellas")
	b = Battle.new()
	b.configure(q, "Ana")
	check(b.attack_damage == 20 and b.protection == 2 and b.max_mana == 2 and b.mana == 2, "lunar, bronce, sin capa")

	# Un perfil sin equipo vuelve a los valores base.
	b = Battle.new()
	b.configure(q, "Luis")
	check(b.attack_damage == 15 and b.protection == 0 and b.mana == 2, "perfil sin equipo")

	# Hechizo y bastón de naturaleza.
	q.set_stat("Eva", "gold", 95)
	check(q.buy("Eva", "Hechizo de naturaleza", 40) and q.buy("Eva", "Bastón de naturaleza", 55), "comprar naturaleza")
	check(q.equip("Eva", "Bastón de naturaleza"), "equipar bastón de naturaleza")
	check(q.save() == OK, "guardar naturaleza")
	b = Battle.new()
	b.configure(Progress.new(TMP), "Eva")
	check("nature" in b.known and b.affinity == "nature" and b.attack_damage == 20 and b.damage("nature") == 19 + 6, "naturaleza equipada")

	cleanup()
	if failures == 0:
		print("PASS")
	quit(1 if failures > 0 else 0)
