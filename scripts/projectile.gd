extends Area2D
class_name Projectile

@export var speed: float = 600.0
@export var damage: int = 10
@export var lifetime: float = 2.0
@export var is_player_projectile: bool = true

var direction := Vector2.UP

@onready var sprite: Polygon2D = $Polygon2D
@onready var trail: GPUParticles2D = $Trail
@onready var lifetime_timer: Timer = $LifetimeTimer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	lifetime_timer.timeout.connect(_on_lifetime_timeout)
	lifetime_timer.start(lifetime)

	# Visual setup
	if is_player_projectile:
		sprite.color = Color(0.2, 0.9, 1.0)
		set_collision_layer_value(3, true)  # Projectile layer
		set_collision_mask_value(2, true)     # Enemy layer
		set_collision_mask_value(5, true)     # Obstacles
	else:
		sprite.color = Color(1.0, 0.3, 0.2)
		set_collision_layer_value(3, true)
		set_collision_mask_value(1, true)     # Player layer
		set_collision_mask_value(5, true)

func _process(delta: float) -> void:
	position += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if is_player_projectile and body.is_in_group("enemies"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		_destroy()
	elif not is_player_projectile and body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		_destroy()

func _on_area_entered(area: Area2D) -> void:
	# Could hit shields or other areas
	pass

func _on_lifetime_timeout() -> void:
	_destroy()

func _destroy() -> void:
	# Small impact particles
	var impact = CPUParticles2D.new()
	impact.one_shot = true
	impact.explosiveness = 1.0
	impact.amount = 8
	impact.lifetime = 0.2
	impact.gravity = Vector2.ZERO
	impact.initial_velocity_min = 30
	impact.initial_velocity_max = 80
	impact.scale_amount_min = 1
	impact.scale_amount_max = 2
	impact.color = sprite.color
	get_parent().add_child(impact)
	impact.global_position = global_position
	impact.emitting = true
	queue_free()
