extends RefCounted
# Progreso e inventario de los aprendices, independiente de la escena.
# Formato de guardado (no cambiar sin migración): ConfigFile con una sección
# por aprendiz y las claves "gold" (int), "xp" (int) e "items" (Array de nombres).

const XP_PER_LEVEL = 100

var load_error := OK
var path
var data = ConfigFile.new()

func _init(save_path = "user://apprentices.cfg"):
	path = save_path
	if FileAccess.file_exists(path):
		load_error = data.load(path)
		for section in data.get_sections():
			for key in ["gold","xp","model"]:
				var value = get_stat(section,key)
				if typeof(value)!=TYPE_INT or value<0 or (key=="model" and value>3):
					load_error = ERR_INVALID_DATA
			if not items(section) is Array or not get_stat(section,"alias","") is String:
				load_error = ERR_INVALID_DATA
		if load_error != OK:
			data.clear()

func get_stat(profile, key, default_value = 0):
	return data.get_value(profile, key, default_value)

func set_stat(profile, key, value):
	data.set_value(profile, key, value)

func save():
	if load_error != OK: return load_error
	return data.save(path)

func gold(profile):
	return get_stat(profile, "gold")

func xp(profile):
	return get_stat(profile, "xp")

func level(profile):
	return 1 + int(xp(profile) / float(XP_PER_LEVEL))

func xp_in_level(profile):
	return xp(profile) % XP_PER_LEVEL

func items(profile):
	return get_stat(profile, "items", [])

func owns(profile, item):
	return item in items(profile)

func reward(profile, gold_amount, xp_amount):
	set_stat(profile, "gold", gold(profile) + gold_amount)
	set_stat(profile, "xp", xp(profile) + xp_amount)

func buy(profile, item, price):
	if price < 0 or owns(profile, item) or gold(profile) < price:
		return false
	var bag = items(profile).duplicate()
	bag.append(item)
	set_stat(profile, "items", bag)
	set_stat(profile, "gold", gold(profile) - price)
	return true
