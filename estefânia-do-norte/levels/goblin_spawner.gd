extends Node2D

@export var goblin_scene: PackedScene = preload("res://entities/Enemies/Goblin/Goblin.tscn") 
@export var spawn_time: float = 5.0
@export var spawn_positions: Array[Vector2] = [
	Vector2(100, 200),
	Vector2(400, 300),
	Vector2(700, 150),
	Vector2(900, 400)
]
@export var max_goblins: int = 10  
@export var min_distance: float = 10.0 # distância mínima entre goblins no spawn

@onready var timer: Timer = $Timer


func _ready() -> void:
	randomize()
	timer.wait_time = spawn_time
	timer.timeout.connect(_spawn_goblin)


func _spawn_goblin() -> void:
	# conta quantos goblins já existem
	var goblins_no_mapa := 0
	for child in get_parent().get_children():
		if child.scene_file_path == goblin_scene.resource_path:
			goblins_no_mapa += 1

	if goblins_no_mapa >= max_goblins:
		return  

	# escolhe uma posição aleatória
	var pos: Vector2 = spawn_positions[randi() % spawn_positions.size()]

	# checa se tem outro goblin muito perto
	for child in get_parent().get_children():
		if child.scene_file_path == goblin_scene.resource_path:
			if child.global_position.distance_to(pos) < min_distance:
				print("⚠️ Spawn cancelado: goblin muito perto")
				return  # cancela spawn

	# instancia o goblin
	var goblin = goblin_scene.instantiate()
	goblin.position = pos
	get_parent().add_child(goblin)
