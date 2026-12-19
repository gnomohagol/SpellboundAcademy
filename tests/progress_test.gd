extends SceneTree
const Progress = preload("res://progress.gd")

func _initialize():
	if OS.get_environment("SPELL_TEST") != "1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		printerr("Ejecuta ./test.sh para aislar las partidas")
		quit(1)
		return
	call_deferred("run")

func run():
	var tmp = OS.get_environment("XDG_DATA_HOME")
	var path = tmp + "/apprentices_test.cfg"
	# Partida antigua: se copia el ejemplo del formato v1 y se carga tal cual.
	var legacy = FileAccess.get_file_as_string("res://tests/fixtures/apprentices_v1.cfg")
	var out = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(legacy)
	out.close()
	var p = Progress.new(path)
	assert(p.gold("Aprendiz 1") == 40 and p.xp("Aprendiz 1") == 105)
	assert(p.level("Aprendiz 1") == 2 and p.xp_in_level("Aprendiz 1") == 5)
	assert(p.items("Aprendiz 1") == ["Bastón lunar"] and p.owns("Aprendiz 1", "Bastón lunar"))
	assert(p.gold("Aprendiz 3") == 5 and p.items("Aprendiz 3") == [])
	# Perfil sin datos: valores iniciales.
	assert(p.gold("Aprendiz 2") == 0 and p.level("Aprendiz 2") == 1 and p.items("Aprendiz 2").is_empty())
	# Recompensa y compra.
	p.reward("Aprendiz 2", 10, 15)
	assert(p.gold("Aprendiz 2") == 10 and p.xp("Aprendiz 2") == 15)
	assert(not p.buy("Aprendiz 2", "Insignia solar", 20))
	assert(p.gold("Aprendiz 2") == 10 and p.items("Aprendiz 2").is_empty())
	assert(p.buy("Aprendiz 1", "Insignia solar", 20))
	assert(p.gold("Aprendiz 1") == 20 and p.items("Aprendiz 1") == ["Bastón lunar", "Insignia solar"])
	assert(not p.buy("Aprendiz 1", "Insignia solar", 20))
	assert(p.gold("Aprendiz 1") == 20)
	# Nivel al cruzar 100 XP.
	p.set_stat("Aprendiz 2", "xp", 99)
	assert(p.level("Aprendiz 2") == 1)
	p.reward("Aprendiz 2", 0, 1)
	assert(p.level("Aprendiz 2") == 2 and p.xp_in_level("Aprendiz 2") == 0)
	# Guardar y volver a cargar conserva todo.
	assert(p.save() == OK)
	var q = Progress.new(path)
	assert(q.gold("Aprendiz 1") == 20 and q.items("Aprendiz 1") == ["Bastón lunar", "Insignia solar"])
	assert(q.xp("Aprendiz 2") == 100 and q.gold("Aprendiz 3") == 5)
	# Un archivo inexistente o vacío no rompe nada.
	var empty = Progress.new(tmp + "/no_existe.cfg")
	assert(empty.gold("Aprendiz 1") == 0 and empty.level("Aprendiz 1") == 1)
	var bad_path = tmp + "/bad.cfg"
	var bad = FileAccess.open(bad_path,FileAccess.WRITE)
	bad.store_string("[Aprendiz 1]\nxp=\"oops\"\n")
	bad.close()
	var original = FileAccess.get_file_as_string(bad_path)
	var invalid = Progress.new(bad_path)
	assert(invalid.save()!=OK and original==FileAccess.get_file_as_string(bad_path))
	print("PASS")
	quit()
