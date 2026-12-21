extends Node
# Autoload de la exportación Web: sube el volumen general con un limitador.
# Las voces y los efectos tienen picos altos pero volumen medio bajo.

func _ready():
	var limiter = AudioEffectHardLimiter.new()
	limiter.pre_gain_db = 7.0
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
