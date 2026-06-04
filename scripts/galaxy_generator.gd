class_name GalaxyGenerator
extends RefCounted

## Galaxy generation parameters
const GALAXY_SIZE := Vector2(2000, 2000)
const MIN_SYSTEMS := 12
const MAX_SYSTEMS := 24
const MIN_CONNECTION_DIST := 250.0
const MAX_CONNECTION_DIST := 500.0

## Noise seeds for reproducibility
var galaxy_seed: int = randi()
var noise: FastNoiseLite

## Generated data
var systems: Array[SystemData] = []
var connections: Array[ConnectionData] = []
var factions: Array[FactionData] = []

class SystemData:
	var id: int
	var position: Vector2
	var name: String
	var faction_id: int
	var difficulty: int  # 1-5
	var size: float  # affects enemy count
	var has_station: bool
	var resources: Dictionary  # { "credits": int, "fuel": int, "scrap": int }
	var cleared: bool = false
	var visited: bool = false

	func _init(p_id: int, p_pos: Vector2, p_name: String):
		id = p_id
		position = p_pos
		name = p_name
		faction_id = -1
		difficulty = 1
		size = 1.0
		has_station = false
		resources = {}

class ConnectionData:
	var from_id: int
	var to_id: int
	var distance: float

class FactionData:
	var id: int
	var name: String
	var color: Color
	var territory_center: Vector2
	var aggression: float  # 0.0-1.0

func _init(p_seed: int = -1):
	if p_seed >= 0:
		galaxy_seed = p_seed
	noise = FastNoiseLite.new()
	noise.seed = galaxy_seed
	noise.frequency = 0.01
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4

func generate() -> void:
	systems.clear()
	connections.clear()
	factions.clear()

	_generate_factions()
	_generate_systems()
	_generate_connections()
	_assign_factions()
	_assign_difficulty()

func _generate_factions() -> void:
	var faction_names = ["Void Corsairs", "Nebula Collective", "Iron Remnant", "Starweavers", "Deep Null"]
	var faction_colors = [Color(0.9, 0.2, 0.2), Color(0.2, 0.7, 0.3), Color(0.3, 0.3, 0.9), Color(0.8, 0.6, 0.1), Color(0.5, 0.2, 0.7)]

	for i in range(faction_names.size()):
		var f = FactionData.new()
		f.id = i
		f.name = faction_names[i]
		f.color = faction_colors[i]
		f.territory_center = Vector2(randf() * GALAXY_SIZE.x, randf() * GALAXY_SIZE.y)
		f.aggression = 0.3 + randf() * 0.5
		factions.append(f)

func _generate_systems() -> void:
	var system_count = MIN_SYSTEMS + randi() % (MAX_SYSTEMS - MIN_SYSTEMS)
	var used_positions: Array[Vector2] = []
	var system_names = _generate_system_names()

	for i in range(system_count):
		var pos: Vector2
		var attempts := 0
		while attempts < 100:
			pos = Vector2(
				randf_range(150, GALAXY_SIZE.x - 150),
				randf_range(150, GALAXY_SIZE.y - 150)
			)
			var valid := true
			for used in used_positions:
				if pos.distance_to(used) < 120:
					valid = false
					break
			if valid:
				break
			attempts += 1

		used_positions.append(pos)
		var sys = SystemData.new(i, pos, system_names[i])
		sys.size = 0.8 + randf() * 0.6
		sys.has_station = randf() < 0.4
		sys.resources = {
			"credits": 50 + randi() % 150,
			"fuel": 20 + randi() % 60,
			"scrap": 10 + randi() % 40
		}
		systems.append(sys)

func _generate_connections() -> void:
	for i in range(systems.size()):
		var sys_a = systems[i]
		var nearest: Array[SystemData] = []

		for j in range(systems.size()):
			if i == j:
				continue
			var sys_b = systems[j]
			var dist = sys_a.position.distance_to(sys_b.position)
			if dist <= MAX_CONNECTION_DIST:
				nearest.append(sys_b)

		# Sort by distance
		nearest.sort_custom(func(a, b): return sys_a.position.distance_to(a.position) < sys_a.position.distance_to(b.position))

		# Connect to 1-3 nearest systems
		var connect_count = mini(1 + randi() % 3, nearest.size())
		for k in range(connect_count):
			var target = nearest[k]
			# Avoid duplicate connections
			var already_connected := false
			for conn in connections:
				if (conn.from_id == sys_a.id and conn.to_id == target.id) or \
				   (conn.from_id == target.id and conn.to_id == sys_a.id):
					already_connected = true
					break
			if not already_connected:
				var conn = ConnectionData.new()
				conn.from_id = sys_a.id
				conn.to_id = target.id
				conn.distance = sys_a.position.distance_to(target.position)
				connections.append(conn)

func _assign_factions() -> void:
	for sys in systems:
		var closest_faction := 0
		var closest_dist := INF
		for f in factions:
			var dist = sys.position.distance_to(f.territory_center)
			if dist < closest_dist:
				closest_dist = dist
				closest_faction = f.id
		sys.faction_id = closest_faction

func _assign_difficulty() -> void:
	# Difficulty increases with distance from center
	var center = GALAXY_SIZE / 2
	for sys in systems:
		var dist_from_center = sys.position.distance_to(center)
		var normalized_dist = clampf(dist_from_center / (GALAXY_SIZE.length() / 2), 0, 1)
		sys.difficulty = 1 + int(normalized_dist * 4)  # 1-5

func get_start_system() -> SystemData:
	# Find the system closest to center with lowest difficulty
	var center = GALAXY_SIZE / 2
	var candidates = systems.filter(func(s): return s.difficulty == 1)
	candidates.sort_custom(func(a, b): return a.position.distance_to(center) < b.position.distance_to(center))
	return candidates[0] if candidates.size() > 0 else systems[0]

func get_connected_systems(system_id: int) -> Array[SystemData]:
	var result: Array[SystemData] = []
	for conn in connections:
		if conn.from_id == system_id:
			result.append(systems[conn.to_id])
		elif conn.to_id == system_id:
			result.append(systems[conn.from_id])
	return result

func _generate_system_names() -> Array[String]:
	var prefixes = ["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Theta", "Kappa", "Lambda", "Omega",
					"Nova", "Proxima", "Cygni", "Draconis", "Lyrae", "Orion", "Sirius", "Vega", "Altair", "Rigel",
					"Antares", "Castor", "Pollux", "Spica", "Deneb"]
	var suffixes = ["Prime", "Major", "Minor", "System", "Nebula", "Cluster", "Void", "Drift", "Haven", "Reach"]

	var names: Array[String] = []
	var used: Dictionary = {}
	for i in range(30):
		var name = prefixes[randi() % prefixes.size()] + " " + suffixes[randi() % suffixes.size()]
		while used.has(name):
			name = prefixes[randi() % prefixes.size()] + " " + suffixes[randi() % suffixes.size()]
		used[name] = true
		names.append(name)
	return names
