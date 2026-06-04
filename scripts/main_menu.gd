extends Control

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var start_button: Button = $VBoxContainer/StartButton
@onready var seed_input: LineEdit = $VBoxContainer/SeedInput
@onready var stats_label: Label = $VBoxContainer/StatsLabel
@onready var nebula_bg: Node2D = $NebulaBackground

func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	$VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)

	# Animate title
	var tween = create_tween().set_loops()
	tween.tween_property(title_label, "modulate", Color(1, 1, 1, 0.7), 2.0)
	tween.tween_property(title_label, "modulate", Color(1, 1, 1, 1.0), 2.0)

	# Update stats
	var stats_text = "Best Score: %d  |  Best Run: %d systems  |  Total Runs: %d" % [
		GameManager.meta.best_score,
		GameManager.meta.best_systems,
		GameManager.meta.total_runs
	]
	stats_label.text = stats_text

	# Random seed if empty
	seed_input.placeholder_text = "Random seed (optional)"

func _on_start_pressed() -> void:
	var seed_val := -1
	if seed_input.text.length() > 0:
		seed_val = seed_input.text.hash()

	GameManager.start_new_run(seed_val)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
