extends CharacterBody2D

@export var max_speed: float = 300.0
@export var acceleration: float = 400.0
@export var rotation_speed: float = 5.0
@export var boost_multiplier: float = 1.8
@export var boost_cost: float = 15.0  # fuel per second

@onready var sprite: Polygon2D = $Polygon2D
@onready var engine_trail: GPUParticles2D = $EngineTrail
@onready var shield_visual: Node2D = $ShieldVisual
@onready var muzzle_flash: PointLight2D = $MuzzleFlash
@onready var shoot_cooldown: Timer = $ShootCooldown
@onready var shield_recharge_timer: Timer = $ShieldRechargeTimer
@onready var weapon_manager: Node2D = $WeaponManager

var weapon_damage: int = 10
var weapon_fire_rate: float = 0.25  # seconds between shots
var can_shoot := true
var is_boosting := false

const PROJECTILE_SCENE = preload("res://scenes/projectile.tscn")

func _ready() -> void:
	# Apply meta upgrades
	var engine_level = GameManager.get_upgrade_level("engine_speed")
	max_speed += engine_level * 30
	acceleration += engine_level * 40

	var weapon_level = GameManager.get_upgrade_level("weapon_damage")
	weapon_damage += weapon_level * 5

	var fire_rate_level = GameManager.get_upgrade_level("weapon_fire_rate")
	weapon_fire_rate = maxf(0.08, weapon_fire_rate - fire_rate_level * 0.035)

	shoot_cooldown.wait_time = weapon_fire_rate
	GameManager.hull_changed.connect(_on_hull_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	update_shield_visual()

func _physics_process(delta: float) -> void:
	_handle_input(delta)
	_handle_movement(delta)
	_update_visuals()

func _handle_input(delta: float) -> void:
	var input_dir := Vector2.ZERO
	input_dir.x = Input.get_axis("move_left", "move_right")
	input_dir.y = Input.get_axis("move_up", "move_down")
	input_dir = input_dir.normalized()

	is_boosting = Input.is_action_pressed("boost") and GameManager.current_run.fuel > 0

	if input_dir != Vector2.ZERO:
		var target_rotation = input_dir.angle() + PI / 2
		rotation = lerp_angle(rotation, target_rotation, rotation_speed * delta)

	if Input.is_action_pressed("shoot") and can_shoot:
		_shoot()

func _handle_movement(delta: float) -> void:
	var input_dir := Vector2.ZERO
	input_dir.x = Input.get_axis("move_left", "move_right")
	input_dir.y = Input.get_axis("move_up", "move_down")
	input_dir = input_dir.normalized()

	var current_max_speed = max_speed
	if is_boosting:
		current_max_speed *= boost_multiplier
		GameManager.consume_fuel(boost_cost * delta)

	if input_dir != Vector2.ZERO:
		velocity = velocity.move_toward(input_dir * current_max_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * 0.5 * delta)

	move_and_slide()
	GameManager.current_run.player_position = global_position

func _update_visuals() -> void:
	engine_trail.emitting = velocity.length() > 50
	if velocity.length() > 50:
		engine_trail.position = Vector2(0, 10)
		engine_trail.rotation = -rotation

func _shoot() -> void:
	can_shoot = false
	shoot_cooldown.start()

	var proj = PROJECTILE_SCENE.instantiate() as Projectile
	proj.global_position = weapon_manager.global_position
	proj.rotation = rotation - PI / 2
	proj.direction = Vector2.UP.rotated(rotation)
	proj.damage = weapon_damage
	proj.speed = 600.0
	proj.is_player_projectile = true
	get_parent().add_child(proj)

	muzzle_flash.energy = 2.0
	var tween = create_tween()
	tween.tween_property(muzzle_flash, "energy", 0.0, 0.1)

func _on_shoot_cooldown_timeout() -> void:
	can_shoot = true

func _on_shield_recharge_timer_timeout() -> void:
	if GameManager.current_run.shield < GameManager.current_run.max_shield:
		GameManager.recharge_shield(5)

func take_damage(amount: int) -> void:
	GameManager.damage_player(amount)
	# Flash red
	modulate = Color(1, 0.3, 0.3)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.2)

func update_shield_visual() -> void:
	if shield_visual:
		var shield_ratio = float(GameManager.current_run.shield) / float(GameManager.current_run.max_shield)
		shield_visual.modulate.a = shield_ratio * 0.4
		shield_visual.visible = shield_ratio > 0

func _on_hull_changed(_current: int, _max_hull: int) -> void:
	pass

func _on_shield_changed(_current: int, _max_shield: int) -> void:
	update_shield_visual()
