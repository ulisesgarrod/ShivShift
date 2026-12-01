extends Upgrade
#When a perfect dash ends, a shockwave hits and pushes every enemy around. Every next pick makes it bigger and stronger


const Shockwave = preload("res://scripts/shockwave.gd")

@export var base_radius : float = 80
@export var radius_per_level : float = 20
@export var base_damage_scale : float = 1 #Damage = dash damage x this
@export var damage_scale_per_level : float = 0.5


func apply(player: CharacterBody2D) -> void:
	var wave = player.get_node_or_null("Shockwave")
	if wave == null:
		wave = Shockwave.new()
		wave.name = "Shockwave"
		wave.radius = base_radius
		wave.damage_scale = base_damage_scale
		player.add_child(wave)
	else:
		wave.radius += radius_per_level
		wave.damage_scale += damage_scale_per_level


func get_card_text(player: CharacterBody2D) -> String:
	var wave = player.get_node_or_null("Shockwave")
	if wave == null:
		return "%s\n\nRadius: %s\nDamage: %s" % [description, format_stat(base_radius), format_stat(player.base_dash_damage * base_damage_scale)]
	var damage_now = player.base_dash_damage * wave.damage_scale
	var damage_next = player.base_dash_damage * (wave.damage_scale + damage_scale_per_level)
	return "%s\nRadius: %s -> %s\nDamage: %s -> %s" % [description, format_stat(wave.radius), format_stat(wave.radius + radius_per_level), format_stat(damage_now), format_stat(damage_next)]
