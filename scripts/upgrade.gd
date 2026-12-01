extends Resource
class_name Upgrade
#Base class for every ability. Each ability extends this script and overrides apply()


@export var name : String
@export_multiline var description : String
@export var icon : Texture2D
@export var max_level : int = 0 #How many times it can be picked (0 = no limit)
@export var requires : Upgrade #Only shows up once the player has this upgrade
@export var weight : float = 1 #Chance to show up compared to others (lower = rarer)


func apply(_player: CharacterBody2D) -> void:
	pass


#Level the player already has in this ability (0 = not unlocked yet)
func get_level(player: CharacterBody2D) -> int:
	return player.upgrades.count(self)


#Level tag shown on the card: "NEW", "Lv 1 -> 2 (max 4)" or "Lv 3 -> 4" when it has no limit
func get_level_text(player: CharacterBody2D) -> String:
	var level = get_level(player)
	if level == 0:
		return "NEW"
	var text = "Lv %d -> %d" % [level, level + 1]
	if max_level > 0:
		text += "  (max %d)" % max_level
	return text


#Whether it can be offered right now
func is_available(player: CharacterBody2D) -> bool:
	if max_level > 0 and get_level(player) >= max_level:
		return false
	if requires and not player.upgrades.has(requires):
		return false
	return true


#Text shown on the level up card. Override it to show stats like "Damage: 1 -> 2"
func get_card_text(_player: CharacterBody2D) -> String:
	return description


#Shows 1.0 as "1" and 1.25 as "1.25"
func format_stat(value: float) -> String:
	var text = "%.2f" % value
	return text.rstrip("0").rstrip(".")
