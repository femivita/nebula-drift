extends Camera2D

@export var follow_target: NodePath
@export var smoothing: float = 5.0
@export var lookahead: float = 50.0

var target: Node2D = null
var velocity_offset := Vector2.ZERO

func _ready() -> void:
	if follow_target:
		target = get_node(follow_target)

func _process(delta: float) -> void:
	if target:
		# Add slight lookahead based on target velocity
		if target is CharacterBody2D:
			velocity_offset = velocity_offset.lerp(target.velocity.normalized() * lookahead, delta * 3.0)
			
		var target_pos = target.global_position + velocity_offset
		global_position = global_position.lerp(target_pos, smoothing * delta)
	
	# Subtle screen shake from combat could be added here
