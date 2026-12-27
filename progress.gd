extends RefCounted
# Progreso e inventario de los aprendices, independiente de la escena.
# Formato de guardado (no cambiar sin migración): ConfigFile con una sección
# por aprendiz y las claves "gold" (int), "xp" (int) e "items" (Array de nombres).
# Clave opcional "equipment" (Dictionary ranura -> objeto): las partidas antiguas no la tienen.

const CLOAKS = ["Leaf Cloak", "Storm Cloak", "Frost Cloak", "Ember Cloak", "Twilight Cloak", "Tide Cloak", "Solar Cloak", "Dune Cloak", "Spore Cloak", "Brass Cloak"]
const CLOAK_COLOURS = ["32dc87", "608aff", "72faff", "ff582c", "da63ff", "31eedb", "ffbd39", "ff9954", "e986fb", "d8b27f"]

func award_cloak(profile, zone):
	var item = CLOAKS[zone]
	if owns(profile,item): return false
	var bag = items(profile).duplicate()
	bag.append(item)
	set_stat(profile,"items",bag)
	return true

const XP_PER_LEVEL = 100
# Objeto equipable -> ranura. Un objeto por ranura.
const EQUIPMENT_SLOTS = {
	CLOAKS[0]: "cape",
	CLOAKS[1]: "cape",
	CLOAKS[2]: "cape",
	CLOAKS[3]: "cape",
	CLOAKS[4]: "cape",
	CLOAKS[5]: "cape",
	CLOAKS[6]: "cape",
	CLOAKS[7]: "cape",
	CLOAKS[8]: "cape",
	CLOAKS[9]: "cape",

	"Bastón lunar": "weapon",
	"Bastón de fuego": "weapon",
	"Bastón de hielo": "weapon",
	"Bastón de tierra": "weapon",
	"Bastón de agua": "weapon",
	"Bastón de luz": "weapon",
	"Bastón de rayo": "weapon",
	"Bastón de naturaleza": "weapon",

	"Espada de ámbar": "weapon",
	"Armadura de plata": "armor",
	"Armadura de bronce": "armor",
	"Capa de estrellas": "cape",
}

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
				if typeof(value)!=TYPE_INT or value<0 or (key=="model" and value>5):
					load_error = ERR_INVALID_DATA
			if not items(section) is Array or not get_stat(section,"alias","") is String:
				load_error = ERR_INVALID_DATA
			var worn = get_stat(section,"equipment",{})
			if not worn is Dictionary:
				load_error = ERR_INVALID_DATA
			else:
				for slot in worn:
					if not slot is String or not worn[slot] is String:
						load_error = ERR_INVALID_DATA
			var pets = get_stat(section,"pets",{})
			if not pets is Dictionary or not get_stat(section,"pet","") is String:
				load_error = ERR_INVALID_DATA
			else:
				for id in pets:
					if not id in PETS or not pets[id] is int or pets[id] < 0:
						load_error = ERR_INVALID_DATA
			var names = get_stat(section,"pet_names",{})
			if not names is Dictionary:
				load_error = ERR_INVALID_DATA
			else:
				for id in names:
					if not id in PETS or not names[id] is String or not valid_pet_name(names[id]):
						load_error = ERR_INVALID_DATA
			var evo = get_stat(section,"pet_evo",{})
			if not evo is Dictionary:
				load_error = ERR_INVALID_DATA
			else:
				for id in evo:
					if not id in PETS or not evo[id] is int or evo[id] < 1 or evo[id] > 3:
						load_error = ERR_INVALID_DATA
		if load_error != OK:
			data.clear()
		else:
			# Migración en memoria (se persiste al guardar): cada mascota antigua
			# conserva la fase que ya tenía por sus puntos.
			for section in data.get_sections():
				var owned = get_stat(section,"pets",{})
				if owned is Dictionary:
					for id in owned:
						_ensure_evo(section, id)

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

# Objeto equipado en la ranura ("weapon", "armor", "cape"), o "" si no hay.
func equipped(profile, slot) -> String:
	var worn = get_stat(profile, "equipment", {})
	if not worn is Dictionary: return ""
	var item = worn.get(slot, "")
	if item is String and item != "" and EQUIPMENT_SLOTS.get(item, "") == slot and owns(profile, item):
		return item
	return ""

# Alterna equipar/quitar. Devuelve false si el objeto no se posee o no es equipable.
# No guarda: quien llama usa save().
func equip(profile, item) -> bool:
	if not EQUIPMENT_SLOTS.has(item) or not owns(profile, item):
		return false
	var slot = EQUIPMENT_SLOTS[item]
	var worn = get_stat(profile, "equipment", {}).duplicate()
	if equipped(profile, slot) == item:
		worn.erase(slot)
	else:
		worn[slot] = item
	set_stat(profile, "equipment", worn)
	return true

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

# Reliquias: índices de las zonas cuyo cofre está abierto (hits == 2).
# Se derivan de "adventure_v1", sin claves nuevas ni migración.
func relics(profile) -> Array:
	var found = []
	var adventure = get_stat(profile, "adventure_v1", {})
	if not adventure is Dictionary: return found
	for zone in CLOAKS.size():
		var region = adventure.get(str(zone), {})
		if not region is Dictionary: continue
		var hits = region.get("hits", 0)
		if hits is int and hits == 2: found.append(zone)
	return found

func loadout(profile):
	return {"weapon":equipped(profile,"weapon"), "armor":equipped(profile,"armor"), "cape":equipped(profile,"cape"), "relics":relics(profile)}

const PETS = ["dragon", "owl", "fox", "otter", "lynx", "unicorn"]
const PET_MAX = 30
const PET_COST = 40
const OWL_ITEM = "Búho de nieve"

# Puntos de la mascota: -1 sin huevo, 0..30 si se posee.
func pet_points(profile, id) -> int:
	var pets = get_stat(profile, "pets", {})
	if not pets is Dictionary or not pets.has(id) or not pets[id] is int:
		return -1
	return clampi(pets[id], 0, PET_MAX)

# Mascota activa ("" si no hay o ya no se posee).
func active_pet(profile) -> String:
	var id = get_stat(profile, "pet", "")
	if id is String and id in PETS and pet_points(profile, id) >= 0:
		return id
	return ""

# Fase: -1 sin huevo, 0 huevo (0-4), 1 bebé (5-14), 2 joven (15-29), 3 adulto (30).
# Las fases 2 y 3 exigen además haber evolucionado (hechizo del elemento).
func pet_stage(profile, id) -> int:
	var p = pet_points(profile, id)
	if p < 0: return -1
	return mini(_points_stage(p), evo_cap(profile, id))

func _points_stage(p) -> int:
	if p < 5: return 0
	if p < 15: return 1
	if p < PET_MAX: return 2
	return 3

# Fase máxima desbloqueada (1..3). Sin dato guardado (partida antigua) se deduce de
# los puntos, de modo que ninguna mascota pierde la fase que ya tenía.
func evo_cap(profile, id) -> int:
	var evo = get_stat(profile, "pet_evo", {})
	if evo is Dictionary and evo.get(id) is int:
		return clampi(evo[id], 1, 3)
	return maxi(1, _points_stage(maxi(pet_points(profile, id), 0)))

func _ensure_evo(profile, id) -> void:
	var evo = get_stat(profile, "pet_evo", {})
	if evo is Dictionary and evo.get(id) is int:
		return
	evo = evo.duplicate() if evo is Dictionary else {}
	evo[id] = evo_cap(profile, id)
	set_stat(profile, "pet_evo", evo)

func pet_element(id) -> String:
	return {"dragon": "nature", "owl": "ice", "fox": "fire", "otter":"water", "lynx":"lightning", "unicorn":"light"}.get(id, "")

# Listo para evolucionar: con 15 puntos (fase 1 -> 2) o 30 (fase 2 -> 3).
func ready_to_evolve(profile, id) -> bool:
	var p = pet_points(profile, id)
	if p < 0: return false
	var cap = evo_cap(profile, id)
	return (cap == 1 and p >= 15) or (cap == 2 and p >= PET_MAX)

# Evoluciona con el hechizo de su elemento. No consume oro. No guarda.
func evolve(profile, id, element) -> bool:
	if not element is String or element != pet_element(id) or not ready_to_evolve(profile, id):
		return false
	var evo = get_stat(profile, "pet_evo", {})
	evo = evo.duplicate() if evo is Dictionary else {}
	evo[id] = evo_cap(profile, id) + 1
	set_stat(profile, "pet_evo", evo)
	return true

# Nombre válido: letras Unicode, espacios, guiones y apóstrofos; de 1 a 14 letras.
func valid_pet_name(value) -> bool:
	if not value is String or value != value.strip_edges() or value.length() > 28:
		return false
	var rx = RegEx.new()
	rx.compile("^[\\p{L}\\p{M}' \\-’]+$")
	if rx.search(value) == null:
		return false
	var letters = RegEx.new()
	letters.compile("\\p{L}")
	var n = letters.search_all(value).size()
	return n >= 1 and n <= 14

# Nombre de la mascota ("" si no tiene).
func pet_name(profile, id) -> String:
	var names = get_stat(profile, "pet_names", {})
	if names is Dictionary and names.get(id) is String and valid_pet_name(names[id]):
		return names[id]
	return ""

# Renombra una mascota o huevo propio. No guarda.
func rename_pet(profile, id, value) -> bool:
	if not id in PETS or pet_points(profile, id) < 0 or not valid_pet_name(value):
		return false
	var names = get_stat(profile, "pet_names", {})
	names = names.duplicate() if names is Dictionary else {}
	names[id] = value
	set_stat(profile, "pet_names", names)
	return true

# Adopta un huevo y lo activa. Primero gratis; el búho gratis con "Búho de nieve";
# el resto cuesta 40 de oro. No guarda: quien llama usa save().
func adopt(profile, id) -> bool:
	if not id in PETS or pet_points(profile, id) >= 0:
		return false
	var price = egg_price(profile,id)
	if gold(profile) < price:
		return false
	var pets = get_stat(profile, "pets", {})
	pets = pets.duplicate() if pets is Dictionary else {}
	pets[id] = 0
	set_stat(profile, "pets", pets)
	_ensure_evo(profile, id)
	set_stat(profile, "pet", id)
	set_stat(profile, "gold", gold(profile) - price)
	return true

func select_pet(profile, id) -> bool:
	if not id in PETS or pet_points(profile, id) < 0:
		return false
	set_stat(profile, "pet", id)
	return true

# Suma 1 punto a la mascota activa (máx. 30). Devuelve true si subió.
# Se bloquea en 15 y 30 hasta evolucionar (fases 2 y 3).
func train_pet(profile) -> bool:
	var id = active_pet(profile)
	if id == "" or pet_points(profile, id) >= PET_MAX:
		return false
	_ensure_evo(profile, id)
	if pet_points(profile, id) >= 15 and evo_cap(profile, id) < 2:
		return false
	var pets = get_stat(profile, "pets", {}).duplicate()
	pets[id] = pet_points(profile, id) + 1
	set_stat(profile, "pets", pets)
	return true

func cleared(profile):
	var n = get_stat(profile,"cleared",0)
	return clampi(maxi(n if n is int else 0,1 if owns(profile,"Insignia del bosque") else 0),0,CLOAKS.size())

func egg_price(profile,id):
	var has_any = false
	for p in PETS:
		if pet_points(profile, p) >= 0: has_any = true
	var price = PET_COST
	if not has_any or (id == "owl" and owns(profile, OWL_ITEM)):
		price = 0
	return price

# Reset preserves only the identity. Deleting frees the complete slot.
func clear_slot(profile,deleting):
	if load_error!=OK: return load_error
	if not data.has_section(profile): return ERR_DOES_NOT_EXIST
	var previous = {}
	for key in data.get_section_keys(profile):
		previous[key] = data.get_value(profile,key)
	data.erase_section(profile)
	if not deleting:
		set_stat(profile,"alias",previous.get("alias",""))
		set_stat(profile,"model",previous.get("model",0))
	var result = save()
	if result!=OK:
		for key in previous: set_stat(profile,key,previous[key])
	return result
