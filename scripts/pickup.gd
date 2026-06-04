extends Area2D
class_name Pickup

enum PickupType { CREDITS, FUEL, SHIELD, SCRAP }

@export var pickup_type: PickupType = PickupType.CREDITS
@export var value: int = 10

@onready var sprite: Polygon2D = $Polygon2D
@onready var glow: PointLight2D = $Glow
@onready var bob_timer: Timer = $BobTimer

var bob_offset := 0.0
var base_y := 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	bob_timer.timeout.connect(_on_bob_timer_timeout)
	bob_timer.start()
	base_y = position.y

	# Visual by type
	match pickup_type:
		PickupType.CREDITS:
			sprite.color = Color(1.0, 0.85, 0.2)  # Gold
			glow.color = Color(1.0, 0.85, 0.2)
			value = 20 + randi() % 30
		PickupType.FUEL:
			sprite.color = Color(0.2, 0.7, 1.0)  # Cyan
			glow.color = Color(0.2, 0.7, 1.0)
			value = 15 + randi() % 25
		PickupType.SHIELD:
			sprite.color = Color(0.3, 1.0, 0.4)  # Green
			glow.color = Color(0.3, 1.0, 0.4)
			value = 20 + randi() % 20
		PickupType.SCRAP:
			sprite.color = Color(0.7, 0.5, 0.3)  # Brown
			glow.color = Color(0.7, 0.5, 0.3)
			value = 5 + randi() % 15

func _process(delta: float) -> void:
	rotation += delta * 2.0
	position.y = base_y + sin(bob_offset) * 5.0

func _on_bob_timer_timeout() -> void:
	bob_offset += 0.3

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	match pickup_type:
		PickupType.CREDITS:
			GameManager.add_credits(value)
		PickupType.FUEL:
			GameManager.current_run.fuel = mini(
				GameManager.current_run.fuel + value,
				GameManager.current_run.max_fuel
			)
			GameManager.fuel_changed.emit(GameManager.current_run.fuel, GameManager.current_run.max_fuel)
		PickupType.SHIELD:
			GameManager.recharge_shield(value)
		PickupType.SCRAP:
			GameManager.current_run.scrap += value

	# Collect effect
	var flash = CPUParticles2D.new()
	flash.one_shot = true
	flash.explosiveness = 1.0
	flash.amount = 12
	flash.lifetime = 0.3
	flash.gravity = Vector2.ZERO
	flash.initial_velocity_min = 40
	flash.initial_velocity_max = 80
	flash.scale_amount_min = 1
	flash.scale_amount_max = 3
	flash.color = sprite.color
	get_parent().add_child(flash)
	flash.global_position = global_position
	flash.emitting = true

	queue_free()
