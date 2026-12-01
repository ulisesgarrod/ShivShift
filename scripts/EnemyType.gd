extends Resource
class_name Enemy

@export var name : String
@export var texture : Texture2D
@export var health : float
@export var damage : float = 10 #Damage per touch, the player has 100 health
@export var speed : float = 100
@export var xp_value : float = 1 #XP of the orb it drops
@export var sheet_column : int = 6 #First column of its character in the enemy sprite sheet
@export var spawn_weight : float = 1 #Chance to spawn compared to other types (lower = rarer)
@export var knockback_scale : float = 1 #How much knockback it takes (0.5 = half, heavier enemies)
@export var tint : Color = Color.WHITE #Color multiplied on the sprite, to tell types that share a character apart
@export var size : float = 1 #Sprite and collision scale (0.8 = smaller)
@export var min_minute : int = 0 #Doesn't spawn before this minute of the run
