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

# Elementos a los que es vulnerable el enemigo de cada zona (índice = zona).
const WEAKNESSES = [["earth"], ["lightning"], ["fire", "nature"], ["water", "ice"], ["light"]]

# Bonus por debilidad: la mitad del daño base si el enemigo de la zona es vulnerable.
func weakness_bonus(element):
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

var skirmish = false
const WILD_WEAKNESSES = [["fire"],["light"],["fire"],["water","ice"],["light"]]

func weaknesses():
	return (WILD_WEAKNESSES if skirmish else WEAKNESSES)[zone]

func encounter(index,optional=false):
	skirmish = optional
	zone = index
	enemy_max = (30+zone*10) if skirmish else [45,60,75,90,105][zone]
	slime_hp = enemy_max

var attack_damage = 15
var protection = 0
var max_mana = 2
# Mascota activa ("" si no hay) y su fase (-1 sin mascota, 0 huevo ... 3 adulto).
var pet_id = ""
var pet_stage = -1
# Magnitud efectiva atribuible a la mascota en el último resolve() (0 si no aplica).
var pet_effect = 0
# Evento de contraataque del último resolve(): se reinicia en cada llamada.
# enemy_strikes: hubo contraataque, aunque la armadura/búho lo absorban del todo.
# enemy_damage: HP realmente perdidos (tras armadura y búho, limitado por HP,
# antes de la curación del zorro).
var enemy_strikes: bool = false
var enemy_damage: int = 0

const ENEMY_POWERS = ["Venom Splash", "Boulder Bash", "Glacier Spikes", "Flame Breath", "Violet Storm"]

# Poder del enemigo de la zona actual (0..4).
func enemy_power() -> String:
	return ENEMY_POWERS[clampi(zone, 0, ENEMY_POWERS.size() - 1)]

# Aplica el equipo del perfil. Llamar antes de combatir: reinicia el maná inicial.
func configure(progress, profile) -> void:
	apply_kit(progress.loadout(profile))
	known = ["fire"]
	for element in ELEMENTS:
		if progress.owns(profile,"Hechizo de "+ELEMENTS[element][0]): known.append(element)
	pet_id = progress.active_pet(profile)
	pet_stage = progress.pet_stage(profile, pet_id) if pet_id != "" else -1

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
	if status() != "playing" or not can_use(action): return false
	var stage = maxi(pet_stage, 0)
	var dragon_bonus = 2 * stage if pet_id == "dragon" else 0
	if correct:
		var foe_before = slime_hp
		match action:
			"attack":
				slime_hp -= attack_damage + dragon_bonus
				pet_effect = mini(foe_before, attack_damage + dragon_bonus) - mini(foe_before, attack_damage)
			"fire":
				mana -= 1
				slime_hp -= damage(action) + dragon_bonus
				pet_effect = mini(foe_before, damage(action) + dragon_bonus) - mini(foe_before, damage(action))
			"ice", "earth", "water", "light", "lightning", "nature":
				mana -= 1
				slime_hp -= damage(action)
				if action=="water": hp = mini(MAX_HP,hp+10)
				if action=="light": hp = mini(MAX_HP,hp+6)
			"heal":
				mana -= 1
				hp += 20
	# El slime contraataca: 12 si fallas; 5 si aciertas, salvo al curar o si muere.
	var owl_guard = stage if pet_id == "owl" else 0
	var strike = 0
	if not correct:
		strike = 12 + zone
	elif action not in ["heal","ice","light","nature"] and slime_hp > 0:
		strike = 5 + zone - (4 if action=="earth" else 0)
	if strike > 0:
		enemy_strikes = true
		var dealt = maxi(strike - protection - owl_guard, 0)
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
	return 10+zone*2 if skirmish else 20+zone*5

func xp_reward():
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
