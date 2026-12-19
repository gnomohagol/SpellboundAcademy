extends RefCounted
# Motor de combate sin interfaz. No guarda partidas: quien llama usa persist().

const MAX_HP = 60
const MAX_SLIME_HP = 45
const BADGE = "Insignia del bosque"
const ACTIONS = ["attack", "fire", "heal"]

var hp = 60
var slime_hp = 45
var mana = 2
var claimed = false
var zone = 0
var enemy_max = 45

func encounter(index):
	zone = index
	enemy_max = [45,60,75,90,105][zone]
	slime_hp = enemy_max

var attack_damage = 15
var protection = 0
var max_mana = 2

# Aplica el equipo del perfil. Llamar antes de combatir: reinicia el maná inicial.
func configure(progress, profile) -> void:
	apply_kit(progress.loadout(profile))

func apply_kit(kit):
	attack_damage = 15
	match kit.weapon:
		"Bastón lunar": attack_damage = 20
		"Espada de ámbar": attack_damage = 23
	protection = 0
	match kit.armor:
		"Armadura de plata": protection = 3
		"Armadura de bronce": protection = 2
	max_mana = 3 if kit.cape == "Capa de estrellas" else 2
	mana = max_mana

func status():
	if hp <= 0: return "lost"
	if slime_hp <= 0: return "won"
	return "playing"

# Devuelve true si la acción se aplicó; false si es inválida o el combate acabó.
func resolve(action: String, correct: bool) -> bool:
	if status() != "playing" or not action in ACTIONS: return false
	if action != "attack" and mana < 1: return false
	if correct:
		match action:
			"attack":
				slime_hp -= attack_damage
			"fire":
				mana -= 1
				slime_hp -= 25
			"heal":
				mana -= 1
				hp += 20
	# El slime contraataca: 12 si fallas; 5 si aciertas, salvo al curar o si muere.
	if not correct:
		hp -= maxi(12 + zone - protection, 0)
	elif action != "heal" and slime_hp > 0:
		hp -= maxi(5 + zone - protection, 0)
	hp = clampi(hp, 0, MAX_HP)
	slime_hp = clampi(slime_hp, 0, enemy_max)
	mana = maxi(mana, 0)
	return true

# Recompensa única por victoria. No guarda: el llamador debe invocar persist().
func claim(progress, profile) -> bool:
	if status() != "won" or claimed: return false
	claimed = true
	progress.reward(profile, 20+zone*5, 30+zone*5)
	progress.set_stat(profile,"cleared",maxi(progress.cleared(profile),zone+1))
	if not progress.owns(profile, BADGE):
		var bag = progress.items(profile).duplicate()
		bag.append(BADGE)
		progress.set_stat(profile, "items", bag)
	return true
