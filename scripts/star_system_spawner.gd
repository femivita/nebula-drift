extends Node2D

@export var system_size: float = 1500.0

@onready var nebula_bg: ColorRect = $NebulaBackground
@onready var enemy_container: Node2D = $Enemies
@onready var pickup_container: Node2D = $Pickups
@onready var station: Area2D = $Station
@onready var jump_gate: Area2D = $JumpGate
@onready var hud: CanvasLayer = $HUD

const ENEMY_SCENE = preload("res://scenes/enemy_ship.tscn")
const PICKUP_SCENE = preload("res://scenes/pickup.tscn")

var enemies_remaining := 0
var system_data: GalaxyGenerator.SystemData = null

func _ready() -> void:
	# Get current system from GameManager
	system_data = GameManager.get_current_system()
	if system_data == null:
		push_error("No current system data!")
		return

	_setup_system()
	_spawn_enemies()
	_spawn_pickups()
	_setup_station()
	_setup_jump_gate()
	_update_hud()

	GameManager.system_entered.emit(system_data)

func _setup_system() -> void:
	# Set nebula colors based on faction
	if system_data.faction_id >= 0 and system_data.faction_id < GameManager.galaxy.factions.size():
		var faction_color = GameManager.galaxy.factions[system_data.faction_id].color
		var material = nebula_bg.material as ShaderMaterial
		if material:
			material.set_shader_parameter("base_color", faction_color)
			material.set_shader_parameter("seed_offset", float(system_data.id))

func _spawn_enemies() -> void:
	var base_count = 3 + system_data.difficulty * 2
	var count = int(base_count * system_data.size)

	for i in range(count):
		var enemy = ENEMY_SCENE.instantiate() as EnemyShip
		var angle = randf() * PI * 2
		var dist = 300 + randf() * (system_size / 2 - 400)
		enemy.global_position = Vector2(cos(angle), sin(angle)) * dist
		enemy.faction_id = system_data.faction_id

		# Higher difficulty = more elite enemies
		if system_data.difficulty >= 4 and randf() < 0.3:
			enemy.enemy_type = EnemyShip.EnemyType.ELITE
		elif system_data.difficulty >= 3 and randf() < 0.4:
			enemy.enemy_type = EnemyShip.EnemyType.BOMBER
		elif system_data.difficulty >= 2 and randf() < 0.5:
			enemy.enemy_type = EnemyShip.EnemyType.FIGHTER
		else:
			enemy.enemy_type = EnemyShip.EnemyType.DRONE

		enemy_container.add_child(enemy)

	enemies_remaining = count

func _spawn_pickups() -> void:
	var pickup_count = 2 + randi() % 4
	for i in range(pickup_count):
		var pickup = PICKUP_SCENE.instantiate() as Pickup
		var angle = randf() * PI * 2
		var dist = 200 + randf() * 500
		pickup.global_position = Vector2(cos(angle), sin(angle)) * dist
		pickup_container.add_child(pickup)

func _setup_station() -> void:
	if system_data.has_station:
		station.visible = true
		station.global_position = Vector2(0, -400)
		station.body_entered.connect(_on_station_entered)
	else:
		station.visible = false

func _setup_jump_gate() -> void:
	jump_gate.global_position = Vector2(0, 500)
	jump_gate.body_entered.connect(_on_jump_gate_entered)
	jump_gate.visible = false  # Hidden until enemies cleared

func _update_hud() -> void:
	var hud_script = hud.get_script() if hud else null
	if hud_script and hud.has_method("_on_system_entered"):
		hud._on_system_entered(system_data)

func _on_station_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Open upgrade/shop panel
		if hud and hud.has_method("show_upgrade_panel"):
			hud.show_upgrade_panel()

func _on_jump_gate_entered(body: Node2D) -> void:
	if body.is_in_group("player") and enemies_remaining <= 0:
		GameManager.clear_current_system()
		# Show galaxy map to choose next system
		if hud and hud.has_method("show_map"):
			hud.show_map()

func _process(_delta: float) -> void:
	# Count remaining enemies
	var alive_enemies = 0
	for enemy in enemy_container.get_children():
		if enemy is EnemyShip and enemy.is_alive:
			alive_enemies += 1
		enemies_remaining = alive_enemies

	# Show jump gate when all enemies dead
	if enemies_remaining <= 0 and not jump_gate.visible:
		jump_gate.visible = true
		# Pulse animation
		var tween = create_tween().set_loops()
		tween.tween_property(jump_gate, "modulate:a", 0.5, 0.5)
		tween.tween_property(jump_gate, "modulate:a", 1.0, 0.5)

	# Update enemy count in HUD
	if hud:
		var enemy_label = hud.get_node_or_null("VBoxContainer/SystemInfo/EnemyCountLabel")
		if enemy_label:
			enemy_label.text = "Enemies: %d" % enemies_remaining
