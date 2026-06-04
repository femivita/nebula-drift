extends CanvasLayer

@onready var hull_bar: ProgressBar = $VBoxContainer/StatusBars/HullBar
@onready var shield_bar: ProgressBar = $VBoxContainer/StatusBars/ShieldBar
@onready var fuel_bar: ProgressBar = $VBoxContainer/StatusBars/FuelBar
@onready var credits_label: Label = $VBoxContainer/Resources/CreditsLabel
@onready var scrap_label: Label = $VBoxContainer/Resources/ScrapLabel
@onready var score_label: Label = $VBoxContainer/Resources/ScoreLabel
@onready var system_label: Label = $VBoxContainer/SystemInfo/SystemLabel
@onready var faction_label: Label = $VBoxContainer/SystemInfo/FactionLabel
@onready var difficulty_label: Label = $VBoxContainer/SystemInfo/DifficultyLabel
@onready var enemy_count_label: Label = $VBoxContainer/SystemInfo/EnemyCountLabel
@onready var minimap: Control = $Minimap
@onready var minimap_player: ColorRect = $Minimap/PlayerDot
@onready var minimap_enemies: Node2D = $Minimap/Enemies
@onready var minimap_systems: Node2D = $Minimap/Systems
@onready var pause_menu: Control = $PauseMenu
@onready var map_panel: Control = $GalaxyMapPanel
@onready var upgrade_panel: Control = $UpgradePanel

var enemy_dots: Dictionary = {}
var system_dots: Dictionary = {}

func _ready() -> void:
	GameManager.hull_changed.connect(_on_hull_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	GameManager.fuel_changed.connect(_on_fuel_changed)
	GameManager.credits_changed.connect(_on_credits_changed)
	GameManager.system_entered.connect(_on_system_entered)
	pause_menu.visible = false
	map_panel.visible = false
	upgrade_panel.visible = false
	_update_all_bars()
	_update_resources()

func _process(_delta: float) -> void:
	_update_minimap()
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if Input.is_action_just_pressed("map_toggle"):
		_toggle_map()

func _toggle_pause() -> void:
	GameManager.paused = not GameManager.paused
	pause_menu.visible = GameManager.paused
	get_tree().paused = GameManager.paused

func _toggle_map() -> void:
	map_panel.visible = not map_panel.visible
	if map_panel.visible:
		_populate_galaxy_map()

func _on_hull_changed(current: int, max_hull: int) -> void:
	hull_bar.max_value = max_hull
	hull_bar.value = current

func _on_shield_changed(current: int, max_shield: int) -> void:
	shield_bar.max_value = max_shield
	shield_bar.value = current

func _on_fuel_changed(current: int, max_fuel: int) -> void:
	fuel_bar.max_value = max_fuel
	fuel_bar.value = current

func _on_credits_changed(credits: int) -> void:
	credits_label.text = "Credits: %d" % credits
	scrap_label.text = "Scrap: %d" % GameManager.current_run.scrap

func _update_all_bars() -> void:
	_on_hull_changed(GameManager.current_run.hull, GameManager.current_run.max_hull)
	_on_shield_changed(GameManager.current_run.shield, GameManager.current_run.max_shield)
	_on_fuel_changed(GameManager.current_run.fuel, GameManager.current_run.max_fuel)

func _update_resources() -> void:
	_on_credits_changed(GameManager.current_run.credits)
	score_label.text = "Score: %d" % GameManager.current_run.score

func _on_system_entered(sys: GalaxyGenerator.SystemData) -> void:
	system_label.text = "System: %s" % sys.name
	if sys.faction_id >= 0 and sys.faction_id < GameManager.galaxy.factions.size():
		var faction = GameManager.galaxy.factions[sys.faction_id]
		faction_label.text = "Faction: %s" % faction.name
		faction_label.add_theme_color_override("font_color", faction.color)
	difficulty_label.text = "Difficulty: %d/5" % sys.difficulty

func _update_minimap() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return

	var minimap_size = Vector2(160, 120)
	var world_bounds = Rect2(-1000, -1000, 2000, 2000)

	# Player dot
	var rel_x = (player.global_position.x - world_bounds.position.x) / world_bounds.size.x
	var rel_y = (player.global_position.y - world_bounds.position.y) / world_bounds.size.y
	minimap_player.position = Vector2(rel_x * minimap_size.x, rel_y * minimap_size.y)

	# Enemy dots
	var enemies = get_tree().get_nodes_in_group("enemies")
	for dot in minimap_enemies.get_children():
		dot.queue_free()
	for enemy in enemies:
		if not enemy.is_alive:
			continue
		var dot = ColorRect.new()
		dot.size = Vector2(3, 3)
		dot.color = Color(1, 0.3, 0.3)
		var ex = (enemy.global_position.x - world_bounds.position.x) / world_bounds.size.x
		var ey = (enemy.global_position.y - world_bounds.position.y) / world_bounds.size.y
		dot.position = Vector2(ex * minimap_size.x, ey * minimap_size.y)
		minimap_enemies.add_child(dot)

func _populate_galaxy_map() -> void:
	for child in minimap_systems.get_children():
		child.queue_free()

	var map_size = Vector2(300, 300)
	var galaxy_size = GalaxyGenerator.GALAXY_SIZE

	for sys in GameManager.galaxy.systems:
		var dot = Button.new()
		dot.size = Vector2(12, 12)
		var mx = (sys.position.x / galaxy_size.x) * map_size.x
		var my = (sys.position.y / galaxy_size.y) * map_size.y
		dot.position = Vector2(mx, my) - dot.size / 2
		if sys.faction_id >= 0 and sys.faction_id < GameManager.galaxy.factions.size():
			dot.modulate = GameManager.galaxy.factions[sys.faction_id].color
		if sys.cleared:
			dot.modulate = dot.modulate.lightened(0.4)
		if sys.id == GameManager.current_run.current_system_id:
			dot.modulate = Color.WHITE
		dot.tooltip_text = sys.name
		dot.pressed.connect(func():
			if sys.id == GameManager.current_run.current_system_id:
				return
			var connected = GameManager.galaxy.get_connected_systems(GameManager.current_run.current_system_id)
			for c in connected:
				if c.id == sys.id:
					GameManager.consume_fuel(10)
					GameManager.enter_system(sys.id)
					map_panel.visible = false
					break
		)
		minimap_systems.add_child(dot)

func _on_resume_pressed() -> void:
	_toggle_pause()

func _on_quit_run_pressed() -> void:
	GameManager.end_run()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
