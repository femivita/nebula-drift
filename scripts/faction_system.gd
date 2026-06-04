extends RefCounted
class_name FactionSystem

## Faction relationship matrix
## 0 = neutral, positive = allied, negative = hostile
var relations: Dictionary = {}  # { "0,1": -50 } means faction 0 is hostile to faction 1

## Standing between player and each faction
var player_standing: Dictionary = {}  # { faction_id: standing_value }

const STANDING_HOSTILE := -50
const STANDING_UNFRIENDLY := -20
const STANDING_NEUTRAL := 0
const STANDING_FRIENDLY := 30
const STANDING_ALLIED := 70

func _init(galaxy: GalaxyGenerator) -> void:
	# Initialize random relations between NPC factions
	for i in range(galaxy.factions.size()):
		for j in range(i + 1, galaxy.factions.size()):
			var key = "%d,%d" % [i, j]
			# More likely to be hostile than friendly
			var roll = randf()
			if roll < 0.5:
				relations[key] = randi_range(-80, -20)
			elif roll < 0.75:
				relations[key] = randi_range(-20, 20)
			else:
				relations[key] = randi_range(20, 60)

		# Player starts neutral with all
		player_standing[i] = STANDING_NEUTRAL

func get_relation(faction_a: int, faction_b: int) -> int:
	var key = "%d,%d" % [mini(faction_a, faction_b), maxi(faction_a, faction_b)]
	return relations.get(key, STANDING_NEUTRAL)

func get_player_standing(faction_id: int) -> int:
	return player_standing.get(faction_id, STANDING_NEUTRAL)

func get_standing_label(faction_id: int) -> String:
	var standing = get_player_standing(faction_id)
	if standing >= STANDING_ALLIED:
		return "Allied"
	elif standing >= STANDING_FRIENDLY:
		return "Friendly"
	elif standing >= STANDING_NEUTRAL:
		return "Neutral"
	elif standing >= STANDING_UNFRIENDLY:
		return "Unfriendly"
	else:
		return "Hostile"

func get_standing_color(faction_id: int) -> Color:
	var standing = get_player_standing(faction_id)
	if standing >= STANDING_ALLIED:
		return Color(0.2, 0.8, 0.3)
	elif standing >= STANDING_FRIENDLY:
		return Color(0.4, 0.8, 0.4)
	elif standing >= STANDING_NEUTRAL:
		return Color(0.8, 0.8, 0.4)
	elif standing >= STANDING_UNFRIENDLY:
		return Color(0.9, 0.5, 0.2)
	else:
		return Color(0.9, 0.2, 0.2)

func modify_player_standing(faction_id: int, delta: int) -> void:
	player_standing[faction_id] = clampi(
		player_standing.get(faction_id, 0) + delta,
		-100, 100
	)

func on_enemy_killed(enemy_faction: int) -> void:
	# Killing enemies hurts standing with their faction
	modify_player_standing(enemy_faction, -5)
	# But helps standing with their enemies
	for other_faction in player_standing.keys():
		if other_faction == enemy_faction:
			continue
		var relation = get_relation(enemy_faction, other_faction)
		if relation < 0:
			modify_player_standing(other_faction, 2)

func should_enemies_attack(faction_id: int) -> bool:
	var standing = get_player_standing(faction_id)
	# Enemies attack if standing is unfriendly or worse
	return standing < STANDING_NEUTRAL
