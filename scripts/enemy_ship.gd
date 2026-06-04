extends CharacterBody2D

enum EnemyType { DRONE, FIGHTER, BOMBER, ELITE }

@export var enemy_type: EnemyType = EnemyType.DRONE
@export var faction_id: int = 0

@onready var sprite: Polygon2D = $Polygon2D
@onready var engine_trail: GPUParticles2D = $EngineTrail
@onready var detection_area: Area2D = $DetectionArea
@onready var attack_cooldown: Timer = $AttackCooldown
@onready var weapon_point: Marker2D = $WeaponPoint

var health: int = 20
var max_health: int = 20
var speed: float = 150.0
var attack_range: float = 400.0
var projectile_speed: float = 400.0
var projectile_damage: int = 5
var score_value: int = 10

var player: Node2D = null
var is_alive := true
var can_attack := true

const PROJECTILE_SCENE = preload("res://scenes/projectile.tscn")
const PICKUP_SCENE = preload("res://scenes/pickup.tscn")

func _ready() -> void:
	_setup_by_type()
	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)
	attack_cooldown.timeout.connect(_on_attack_cooldown_timeout)
	# Find player
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")

func _setup_by_type() -> void:
	match enemy_type:
		EnemyType.DRONE:
			health = 15
			speed = 120.0
			attack_range = 350.0
			projectile_speed = 350.0
			projectile_damage = 3
			score_value = 10
			_set_polygon_shape(Vector2Array([Vector2(0, -10), Vector2(8, 8), Vector2(0, 4), Vector2(-8, 8)]))
		EnemyType.FIGHTER:
			health = 30
			speed = 180.0
			attack_range = 450.0
			projectile_speed = 450.0
			projectile_damage = 6
			score_value = 25
			_set_polygon_shape(PackedVector2Array([Vector2(0, -14), Vector2(6, -4), Vector2(12, 6), Vector2(0, 10), Vector2(-12, 6), Vector2(-6, -4)]))
		EnemyType.BOMBER:
			health = 50
			speed = 80.0
			attack_range = 300.0
			projectile_speed = 300.0
			projectile_damage = 15
			score_value = 40
			_set_polygon_shape(PackedVector2Array([Vector2(0, -16), Vector2(10, -4), Vector2(16, 8), Vector2(0, 14), Vector2(-16, 8), Vector2(-10, -4)]))
		EnemyType.ELITE:
			health = 80
			speed = 220.0
			attack_range = 500.0
			projectile_speed = 500.0
			projectile_damage = 10
			score_value = 100
			_set_polygon_shape(PackedVector2Array([Vector2(0, -18), Vector2(8, -8), Vector2(16, 0), Vector2(10, 12), Vector2(0, 16), Vector2(-10, 12), Vector2(-16, 0), Vector2(-8, -8)]))
	max_health = health
	# Set color by faction
	if faction_id >= 0 and faction_id < GameManager.galaxy.factions.size():
		sprite.color = GameManager.galaxy.factions[faction_id].color

func _set_polygon_shape(points: PackedVector2Array) -> void:
	if sprite:
		sprite.polygon = points

func _physics_process(delta: float) -> void:
	if not is_alive or not player:
		return

	var to_player = player.global_position - global_position
	var dist = to_player.length()

	if dist > attack_range * 1.5:
		# Patrol / idle
		velocity = velocity.move_toward(Vector2.ZERO, speed * 0.5 * delta)
	elif dist > attack_range * 0.6:
		# Approach
		var target_vel = to_player.normalized() * speed
		velocity = velocity.move_toward(target_vel, speed * delta)
		rotation = lerp_angle(rotation, to_player.angle() + PI / 2, 3.0 * delta)
	else:
		# Circle / retreat
		var tangent = to_player.normalized().rotated(PI / 2)
		var target_vel = tangent * speed
		velocity = velocity.move_toward(target_vel, speed * delta)
		rotation = lerp_angle(rotation, to_player.angle() + PI / 2, 3.0 * delta)

		if can_attack and dist <= attack_range:
			_attack()

	move_and_slide()

func _attack() -> void:
	can_attack = false
	attack_cooldown.start()

	var proj = PROJECTILE_SCENE.instantiate() as Projectile
	proj.global_position = weapon_point.global_position
	proj.direction = (player.global_position - global_position).normalized()
	proj.rotation = proj.direction.angle() + PI / 2
	proj.damage = projectile_damage
	proj.speed = projectile_speed
	proj.is_player_projectile = false
	get_parent().add_child(proj)

func take_damage(amount: int) -> void:
	if not is_alive:
		return
	health -= amount
	sprite.modulate = Color(1, 0.3, 0.3)
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

	if health <= 0:
		_die()

func _die() -> void:
	is_alive = false
	GameManager.current_run.score += score_value
	GameManager.add_credits(score_value / 2)
	# Explosion particles
	var explosion = CPUParticles2D.new()
	explosion.one_shot = true
	explosion.explosiveness = 1.0
	explosion.amount = 20
	explosion.lifetime = 0.5
	explosion.color = sprite.color
	explosion.gravity = Vector2.ZERO
	explosion.initial_velocity_min = 50
	explosion.initial_velocity_max = 150
	explosion.scale_amount_min = 2
	explosion.scale_amount_max = 4
	get_parent().add_child(explosion)
	explosion.global_position = global_position
	explosion.emitting = true

	# Drop pickup sometimes
	if randf() < 0.3:
		_spawn_pickup()

	# Despawn after explosion
	visible = false
	collision_layer = 0
	collision_mask = 0
	await get_tree().create_timer(0.6).timeout
	queue_free()

func _spawn_pickup() -> void:
	var pickup = PICKUP_SCENE.instantiate() as Pickup
	pickup.global_position = global_position
	var types = [Pickup.PickupType.CREDITS, Pickup.PickupType.FUEL, Pickup.PickupType.SHIELD]
	pickup.pickup_type = types[randi() % types.size()]
	get_parent().add_child(pickup)

func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body

func _on_detection_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		pass  # Keep tracking for a bit

func _on_attack_cooldown_timeout() -> void:
	can_attack = true
