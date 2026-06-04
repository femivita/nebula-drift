extends Node

## Singleton / Autoload game manager
## Handles run state, meta-progression, and cross-scene communication

signal run_started
signal run_ended(score: int, systems_cleared: int)
signal system_entered(system_data: GalaxyGenerator.SystemData)
signal system_exited
signal credits_changed(amount: int)
signal hull_changed(current: int, max_hull: int)
signal shield_changed(current: int, max_shield: int)
signal fuel_changed(current: int, max_fuel: int)

## Run state (reset on death)
var current_run: Dictionary = {
	"credits": 0,
	"fuel": 100,
	"scrap": 0,
	"score": 0,
	"systems_cleared": 0,
	"current_system_id": -1,
	"hull": 100,
	"max_hull": 100,
	"shield": 50,
	"max_shield": 50,
	"player_position": Vector2.ZERO,
	"run_seed": 0,
}

## Meta-progression (persists between runs)
var meta: Dictionary = {
	"total_runs": 0,
	"best_score": 0,
	"best_systems": 0,
	"unlocked_upgrades": [],
	"upgrade_levels": {
		"hull_capacity": 0,
		"shield_capacity": 0,
		"weapon_damage": 0,
		"weapon_fire_rate": 0,
		"engine_speed": 0,
		"fuel_efficiency": 0,
		"credit_multiplier": 0,
		"scanner_range": 0,
	},
	"total_credits_earned": 0,
}

## Galaxy data (persisted during a run)
var galaxy: GalaxyGenerator
var is_in_run := false
var paused := false

const SAVE_PATH := "user://nebula_drift_save.json"
const MAX_UPGRADE_LEVEL := 5
const UPGRADE_COSTS := [50, 100, 200, 400, 800]

func _ready() -> void:
	load_meta()

func start_new_run(seed: int = -1) -> void:
	if seed < 0:
		seed = randi()
	current_run.run_seed = seed

	galaxy = GalaxyGenerator.new(seed)
	galaxy.generate()

	var start_system = galaxy.get_start_system()
	current_run.current_system_id = start_system.id
	current_run.player_position = Vector2(640, 360)
	current_run.hull = 100 + meta.upgrade_levels["hull_capacity"] * 20
	current_run.max_hull = current_run.hull
	current_run.shield = 50 + meta.upgrade_levels["shield_capacity"] * 15
	current_run.max_shield = current_run.shield
	current_run.fuel = 100 + meta.upgrade_levels["fuel_efficiency"] * 10
	current_run.max_fuel = current_run.fuel
	current_run.credits = 0
	current_run.scrap = 0
	current_run.score = 0
	current_run.systems_cleared = 0
	is_in_run = true
	paused = false

	meta.total_runs += 1
	save_meta()
	run_started.emit()

func end_run() -> void:
	is_in_run = false
	meta.total_credits_earned += current_run.credits
	if current_run.score > meta.best_score:
		meta.best_score = current_run.score
	if current_run.systems_cleared > meta.best_systems:
		meta.best_systems = current_run.systems_cleared
	save_meta()
	run_ended.emit(current_run.score, current_run.systems_cleared)

func enter_system(system_id: int) -> void:
	if not is_in_run:
		return
	current_run.current_system_id = system_id
	var sys = galaxy.systems[system_id]
	sys.visited = true
	system_entered.emit(sys)

func clear_current_system() -> void:
	var sys = galaxy.systems[current_run.current_system_id]
	if not sys.cleared:
		sys.cleared = true
		current_run.systems_cleared += 1
		current_run.score += sys.difficulty * 100
		current_run.credits += sys.resources["credits"]
		current_run.fuel += sys.resources["fuel"]
		current_run.scrap += sys.resources["scrap"]
		credits_changed.emit(current_run.credits)

func add_credits(amount: int) -> void:
	var multiplier = 1.0 + meta.upgrade_levels["credit_multiplier"] * 0.2
	current_run.credits += int(amount * multiplier)
	credits_changed.emit(current_run.credits)

func damage_player(amount: int) -> void:
	if current_run.shield > 0:
		var shield_absorb = mini(amount, current_run.shield)
		current_run.shield -= shield_absorb
		amount -= shield_absorb
		shield_changed.emit(current_run.shield, current_run.max_shield)

	if amount > 0:
		current_run.hull -= amount
		hull_changed.emit(current_run.hull, current_run.max_hull)
		if current_run.hull <= 0:
			end_run()

func heal_hull(amount: int) -> void:
	current_run.hull = mini(current_run.hull + amount, current_run.max_hull)
	hull_changed.emit(current_run.hull, current_run.max_hull)

func recharge_shield(amount: int) -> void:
	current_run.shield = mini(current_run.shield + amount, current_run.max_shield)
	shield_changed.emit(current_run.shield, current_run.max_shield)

func consume_fuel(amount: int) -> void:
	current_run.fuel = maxi(current_run.fuel - amount, 0)
	fuel_changed.emit(current_run.fuel, current_run.max_fuel)
	if current_run.fuel <= 0:
		end_run()

func get_current_system() -> GalaxyGenerator.SystemData:
	if galaxy and current_run.current_system_id >= 0:
		return galaxy.systems[current_run.current_system_id]
	return null

func can_purchase_upgrade(upgrade_id: String) -> bool:
	var level = meta.upgrade_levels[upgrade_id]
	if level >= MAX_UPGRADE_LEVEL:
		return false
	return current_run.credits >= UPGRADE_COSTS[level]

func purchase_upgrade(upgrade_id: String) -> bool:
	if not can_purchase_upgrade(upgrade_id):
		return false
	var level = meta.upgrade_levels[upgrade_id]
	var cost = UPGRADE_COSTS[level]
	current_run.credits -= cost
	meta.upgrade_levels[upgrade_id] += 1
	credits_changed.emit(current_run.credits)
	save_meta()
	return true

func get_upgrade_level(upgrade_id: String) -> int:
	return meta.upgrade_levels.get(upgrade_id, 0)

func get_upgrade_cost(upgrade_id: String) -> int:
	var level = meta.upgrade_levels[upgrade_id]
	if level >= MAX_UPGRADE_LEVEL:
		return -1
	return UPGRADE_COSTS[level]

func save_meta() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(meta))
		file.close()

func load_meta() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var json = JSON.parse_string(file.get_as_text())
		if json is Dictionary:
			meta = json
		file.close()
	# Ensure all keys exist
	var upgrade_keys = ["hull_capacity", "shield_capacity", "weapon_damage", "weapon_fire_rate", "engine_speed", "fuel_efficiency", "credit_multiplier", "scanner_range"]
	for key in upgrade_keys:
		if not meta.upgrade_levels.has(key):
			meta.upgrade_levels[key] = 0
