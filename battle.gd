extends RefCounted
# Motor de combate sin interfaz. No guarda partidas: quien llama usa persist().

const MAX_HP = 60
const MAX_SLIME_HP = 45
const BADGE = "Insignia del bosque"
const ELEMENTS = {
	"fire": ["fuego", "Fireball", 25, "ff842b"],
	"ice": ["hielo", "Ice Spell", 18, "98dbff"],
	"earth": ["tierra", "Earth Spell", 22, "adce59"],
	"water": ["agua", "Water Spell", 16, "39caff"],
	"light": ["luz", "Light Spell", 12, "ffe879"],
	"lightning": ["rayo", "Lightning Spell", 30, "ce95ff"],
	"nature": ["naturaleza", "Nature Spell", 19, "72d66b"],
}
var known = ["fire"]
var affinity = ""
const Spoils = preload("res://spoils.gd")
# Combos y críticos del combate en curso.
var chain = preload("res://chain.gd").new()
# Rama de la mascota adulta: "solar", "lunar" o "".
var pet_path = ""
# Cofre con dientes de los encuentros del sendero.
const MIMIC = 20

# Elementos a los que es vulnerable el enemigo de cada zona (índice = zona).
const WEAKNESSES = [["earth"], ["lightning"], ["fire", "nature"], ["water", "ice"], ["light"], ["lightning"], ["ice"],["water","nature"],["fire"],["lightning"]]

# Bonus por debilidad: la mitad del daño base si el enemigo de la zona es vulnerable.
func weakness_bonus(element):
	# The Amethyst Dragon takes a stronger light bonus than ordinary foes.
	if not skirmish and zone==4 and element=="light": return 30
	if element in weaknesses():
		return roundi(ELEMENTS[element][2] * 0.5)
	return 0

func damage(element):
	return ELEMENTS[element][2] + weakness_bonus(element) + (6 if affinity==element else 0)

func can_use(action):
	return action=="attack" or (mana>0 and (action=="heal" or action in known))


var hp = 60
var slime_hp = 45
var mana = 2
var claimed = false
var zone = 0
var enemy_max = 45

# Two trail fights per region, indexed in the same order as the sprite atlas.
const PACK = [
	["Wood Rat","fire","Gnaw",0], ["Timber Wolf","ice","Pack Rush",6],
	["Armoured Rat","lightning","Iron Fang",1], ["Gargoyle","earth","Stone Crash",6],
	["Snow Leopard","fire","Snow Pounce",2], ["Glacier Bear","nature","Polar Fury",3],
	["Magma Scorpion","water","Lava Sting",0], ["Ember Boar","ice","Tusk Charge",6],
	["Vampire Bat","light","Blood Drain",5], ["Hollow Sentinel","lightning","Phantom Blade",4],
	["Reef Eel","lightning","Reef Bite",0], ["Red Octopus","nature","Tidal Grasp",5],
	["Winged Lion","ice","Lion Dive",6], ["Thunder Ram","earth","Thunder Horns",1],
	["Desert Cobra","ice","Fang Strike",0], ["Golden Beetle","water","Sand Burst",7],
	["Mushroom Frog","fire","Spore Splash",5], ["Mushroom Imp","fire","Bramble Toss",8],
	["Brass Rat","lightning","Cog Bite",0], ["Clockwork Spider","earth","Steel Web",9],
	["Mimic","fire","Chest Chomp",0],
]
var beast = -1
var skirmish = false
const WILD_WEAKNESSES = [["fire"],["light"],["fire"],["water","ice"],["light"],["lightning"],["ice"],["fire"],["ice"],["lightning"]]

func weaknesses():
	if beast>=0: return [PACK[beast][1]]
	return (WILD_WEAKNESSES if skirmish else WEAKNESSES)[zone]

const SKILLS = {"dragon":"Flame +15","owl":"Word clue","fox":"Restore 18 HP","otter":"Restore 2 mana","lynx":"Pounce +12","unicorn":"Block a hit"}
var skill_used = false
var clue = false
var power = 0
var shield = false
var revive = false
var potion_turn = false
var rescue = false

func can_assist():
	if skill_used or not pet_born() or status()!="playing": return false
	match pet_id:
		"fox": return hp<MAX_HP
		"otter": return mana<max_mana
		"unicorn": return not shield
	return pet_id in SKILLS

func assist():
	if not can_assist(): return false
	skill_used = true
	match pet_id:
		"dragon": power += 15
		"lynx": power += 12
		"owl": clue = true
		"fox": hp = mini(MAX_HP,hp+18)
		"otter": mana = mini(max_mana,mana+2)
		"unicorn": shield = true
	return true

func can_drink(i):
	if potion_turn or status()!="playing": return false
	match i:
		0: return hp<MAX_HP
		1: return mana<max_mana
		2: return power<20
		3: return not shield
		4: return not revive
	return false

func drink(i):
	if not can_drink(i): return false
	potion_turn = true
	match i:
		0: hp = mini(MAX_HP,hp+25)
		1: mana = mini(max_mana,mana+2)
		2: power += 20
		3: shield = true
		4: revive = true
	return true

func encounter(index,optional=false,monster=-1):
	skill_used = false
	clue = false
	power = 0
	shield = false
	revive = false
	potion_turn = false
	rescue = false
	beast = monster if optional else -1
	skirmish = optional
	zone = index
	enemy_max = (30+zone*10) if skirmish else 45+15*zone
	if beast>=0: enemy_max = 22+zone*7+6*(beast%2)
	slime_hp = enemy_max
	guardian_event = ""
	_turns = 0
	_miss_streak = 0
	_chilled = false
	_dive_used = false
	unicorn_used = false
	_otter_hits = 0
	chain.reset()

var attack_damage = 15
var protection = 0
var max_mana = 2
# Mascota activa ("" si no hay) y su fase (-1 sin mascota, 0 huevo ... 3 adulto).
var pet_id = ""
var pet_stage = -1
# Magnitud efectiva atribuible a la mascota en el último resolve() (0 si no aplica).
var pet_effect = 0
# Dragón y lince: daño extra. Búho: daño bloqueado. Zorro: HP curados.
# Nutria: maná recuperado. Unicornio: HP que conserva al salvarse.
# Unicornio: HP que conserva como máximo según la fase (1 bebé, 2 joven, 3 adulto).
const UNICORN_HP = [0, 1, 10, 20]
var unicorn_used = false
# Nutria: aciertos básicos acumulados mientras falta maná.
var _otter_hits = 0

# Mascota nacida (bebé o mayor): tiene poder y permite pista en retos de aventura.
func pet_born() -> bool:
	return pet_id != "" and pet_stage >= 1

func grants_hint() -> bool:
	return pet_born()

# Daño que la mascota suma a una acción acertada (para mostrar en los botones).
func pet_damage_bonus(action: String) -> int:
	if not pet_born(): return 0
	var total = 0
	if pet_id == "dragon" and action in ["attack", "fire"]: total += 2 * pet_stage
	if pet_id == "lynx" and action in ELEMENTS: total += 3 * pet_stage
	if pet_path == "solar" and pet_stage >= 3 and action in ELEMENTS: total += 3
	return total

# El unicornio aún puede salvar al aprendiz en este combate.
func unicorn_ready() -> bool:
	return pet_id == "unicorn" and pet_born() and not unicorn_used

# Evento de contraataque del último resolve(): se reinicia en cada llamada.
# enemy_strikes: hubo contraataque, aunque la armadura/búho lo absorban del todo.
# enemy_damage: HP realmente perdidos (tras armadura y búho, limitado por HP,
# antes de la curación del zorro).
var enemy_strikes: bool = false
var enemy_damage: int = 0

const ENEMY_POWERS = ["Venom Splash", "Boulder Bash", "Glacier Spikes", "Flame Breath", "Violet Storm", "Abyssal Surge", "Solar Flare","Sandstorm","Spore Cascade","Gear Barrage"]
const GUARDIAN_POWERS = ["Snap Bite", "Rock Tumble", "Frost Nip", "Ember Rush", "Static Jolt", "Coral Pinch", "Storm Dive","Dust Curse","Briar Claw","Steel Riposte"]

# Poder del enemigo de la zona actual (0..9), guardián o jefe.
func enemy_power() -> String:
	if beast>=0: return PACK[beast][2]
	var powers = GUARDIAN_POWERS if skirmish else ENEMY_POWERS
	return powers[clampi(zone, 0, powers.size() - 1)]

# Pasivas de los guardianes (solo skirmish), una por zona. Nunca cambian el daño
# ni el maná del jugador.
const GUARDIAN_HINTS = [
	"A miss makes it bite harder: +2 damage.",
	"Every third turn, it hits for +3.",
	"A miss chills you: the next hit deals +2.",
	"Below half HP, it hits for +2.",
	"Two misses in a row: +4 damage.",
	"A miss lets it recover 5 HP.",
	"Its first counterattack deals +4.",
	"A miss at full strength deals +3 damage.",
	"Every other turn, thorns deal +2 on a hit.",
	"Below a third of its HP, it strikes for +4.",
]
# Resultado breve de la pasiva en el último resolve() ("" si no se activó).
var guardian_event = ""
var _turns = 0
var _miss_streak = 0
var _chilled = false
var _dive_used = false

func passive_id():
	return PACK[beast][3] if beast>=0 else zone

func guardian_hint() -> String:
	return GUARDIAN_HINTS[passive_id()] if skirmish else ""

# Actualiza el estado de la pasiva tras un turno válido y devuelve el daño extra
# del contraataque. Sin contraataque (strike == 0) no hay daño extra.
func _guardian_passive(correct: bool, strike: int) -> int:
	if not skirmish: return 0
	_turns += 1
	_miss_streak = 0 if correct else _miss_streak + 1
	var extra = 0
	match passive_id():
		0:
			if not correct:
				extra = 2
				guardian_event = "Fierce bite! +2 damage."
		1:
			if _turns % 3 == 0 and strike > 0:
				extra = 3
				guardian_event = "Rockfall! +3 damage."
		2:
			if _chilled and strike > 0:
				extra = 2
				guardian_event = "Chill strikes! +2 damage."
				_chilled = false
			if not correct: _chilled = true
		3:
			if slime_hp * 2 < enemy_max and strike > 0:
				extra = 2
				guardian_event = "Ember rage! +2 damage."
		4:
			if _miss_streak >= 2:
				extra = 4
				guardian_event = "Overcharge! +4 damage."
		5:
			if not correct and slime_hp < enemy_max:
				var healed = mini(5, enemy_max - slime_hp)
				slime_hp += healed
				guardian_event = "Shell mends! +%d HP." % healed
		6:
			if not _dive_used and strike > 0:
				_dive_used = true
				extra = 4
				guardian_event = "Sky dive! +4 damage."
		7:
			if not correct and slime_hp==enemy_max:
				extra = 3
				guardian_event = "Dust curse! +3 damage."
		8:
			if _turns%2==0 and strike>0:
				extra = 2
				guardian_event = "Briar claw! +2 damage."
		9:
			if slime_hp*3<enemy_max and strike>0:
				extra = 4
				guardian_event = "Steel riposte! +4 damage."
	if beast>=0 and guardian_event!="":
		guardian_event = enemy_power()+"! "+guardian_event.get_slice("! ",1)
	return extra

# Aplica el equipo del perfil. Llamar antes de combatir: reinicia el maná inicial.
func configure(progress, profile, kit=null) -> void:
	apply_kit(progress.loadout(profile) if kit==null else kit)
	known = ["fire"]
	for element in ELEMENTS:
		if progress.owns(profile,"Hechizo de "+ELEMENTS[element][0]): known.append(element)
	pet_id = progress.active_pet(profile)
	pet_stage = progress.pet_stage(profile, pet_id) if pet_id != "" else -1
	var paths = progress.get_stat(profile, "pet_paths", {})
	pet_path = ""
	if pet_stage >= 3 and paths is Dictionary and str(paths.get(pet_id, "")) in ["solar", "lunar"]:
		pet_path = paths[pet_id]
	var spoils = Spoils.equipped_bonus(progress, profile)
	attack_damage += spoils.atk
	protection += spoils.def + (2 if pet_path == "lunar" else 0)
	max_mana += spoils.mana
	mana = max_mana

func apply_kit(kit):
	attack_damage = 15
	affinity = ""
	for element in ELEMENTS:
		if kit.weapon=="Bastón de "+ELEMENTS[element][0]:
			affinity = element
			attack_damage = 20
	match kit.weapon:
		"Bastón lunar": attack_damage = 20
		"Espada de ámbar": attack_damage = 23
	protection = 0
	match kit.armor:
		"Armadura de plata": protection = 3
		"Armadura de bronce": protection = 2
	max_mana = 3 if kit.cape == "Capa de estrellas" or kit.cape in preload("res://progress.gd").CLOAKS else 2
	# Reliquias de cofres: se suman al equipo, una sola vez cada una.
	var relics = kit.get("relics", [])
	if 0 in relics: attack_damage += 2 # Brazal
	if 1 in relics: protection += 1 # Hombrera
	if 2 in relics: max_mana += 1 # Amuleto
	if 3 in relics: attack_damage += 3 # Cinturón
	if 4 in relics: # Corona
		protection += 1
		max_mana += 1
	if 5 in relics: max_mana += 1 # Sunken Temple
	if 6 in relics: attack_damage += 3 # Sky Citadel
	if 7 in relics: protection += 2
	if 8 in relics:
		attack_damage += 2
		max_mana += 1
	if 9 in relics:
		attack_damage += 3
		protection += 1
	mana = max_mana

func status():
	if hp <= 0: return "lost"
	if slime_hp <= 0: return "won"
	return "playing"

# Devuelve true si la acción se aplicó; false si es inválida o el combate acabó.
func resolve(action: String, correct: bool) -> bool:
	pet_effect = 0
	enemy_strikes = false
	enemy_damage = 0
	guardian_event = ""
	if status() != "playing" or not can_use(action): return false
	var stage = maxi(pet_stage, 0)
	var bonus = pet_damage_bonus(action)
	# La cadena avanza una sola vez por turno válido.
	var chained = chain.resolve(action, correct)
	potion_turn = false
	rescue = false
	clue = false
	if correct and action!="heal":
		chained += power
		power = 0
	# Solo dragón y lince animan daño extra; en las demás, la rama Solar solo suma daño.
	var shown = bonus if pet_id in ["dragon", "lynx"] else 0
	if correct:
		var foe_before = slime_hp
		match action:
			"attack":
				var total = attack_damage + bonus + chained
				slime_hp -= total
				pet_effect = mini(foe_before, total) - mini(foe_before, total - shown)
			"fire":
				mana -= 1
				var total = damage(action) + bonus + chained
				slime_hp -= total
				pet_effect = mini(foe_before, total) - mini(foe_before, total - shown)
			"ice", "earth", "water", "light", "lightning", "nature":
				mana -= 1
				var total = damage(action) + bonus + chained
				slime_hp -= total
				pet_effect = mini(foe_before, total) - mini(foe_before, total - shown)
				if action=="water": hp = mini(MAX_HP,hp+10)
				if action=="light": hp = mini(MAX_HP,hp+6)
			"heal":
				mana -= 1
				hp += 20
	# Nutria: cada 3/2/1 aciertos básicos (según fase) recupera 1 de maná.
	if correct and action == "attack" and pet_id == "otter" and pet_born() and mana < max_mana:
		_otter_hits += 1
		if _otter_hits >= 4 - pet_stage:
			_otter_hits = 0
			mana += 1
			pet_effect = 1
	# El slime contraataca: 12 si fallas; 5 si aciertas, salvo al curar o si muere.
	var owl_guard = stage if pet_id == "owl" else 0
	var strike = 0
	if not correct:
		strike = 12 + zone
	elif action not in ["heal","ice","light","nature"] and slime_hp > 0:
		strike = 5 + zone - (4 if action=="earth" else 0)
	strike += _guardian_passive(correct, strike)
	if strike > 0:
		enemy_strikes = true
		var dealt = maxi(strike - protection - owl_guard, 0)
		if shield and dealt>0:
			dealt = 0
			shield = false
		if unicorn_ready() and hp > 0 and dealt >= hp:
			unicorn_used = true
			var kept = mini(hp, UNICORN_HP[pet_stage])
			dealt = hp - kept
			pet_effect = kept
		if revive and dealt>=hp:
			revive = false
			rescue = true
			hp = 25
			dealt = 0
		enemy_damage = mini(dealt, maxi(hp, 0))
		hp -= dealt
		if owl_guard > 0:
			pet_effect = maxi(strike - protection, 0) - maxi(strike - protection - owl_guard, 0)
	if correct and pet_id == "fox" and hp > 0:
		var hp_before_fox = mini(hp, MAX_HP)
		hp += 2 * stage
		pet_effect = mini(hp, MAX_HP) - hp_before_fox
	hp = clampi(hp, 0, MAX_HP)
	slime_hp = clampi(slime_hp, 0, enemy_max)
	mana = maxi(mana, 0)
	return true

func gold_reward():
	if beast==MIMIC: return 15+zone*3
	if beast>=0: return 5+zone
	return 10+zone*2 if skirmish else 20+zone*5

func xp_reward():
	if beast==MIMIC: return 20+zone*2
	if beast>=0: return 8+zone
	return 15+zone*2 if skirmish else 30+zone*5

# Recompensa única por victoria. No guarda: el llamador debe invocar persist().
func claim(progress, profile) -> bool:
	if status() != "won" or claimed: return false
	claimed = true
	progress.reward(profile,gold_reward(),xp_reward())
	if skirmish: return true
	progress.set_stat(profile,"cleared",maxi(progress.cleared(profile),zone+1))
	if not progress.owns(profile, BADGE):
		var bag = progress.items(profile).duplicate()
		bag.append(BADGE)
		progress.set_stat(profile, "items", bag)
	return true
