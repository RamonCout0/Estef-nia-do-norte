extends Node2D

@export var goblin_scene: PackedScene   # arraste aqui o Goblin_Body.tscn no inspector
@export var spawn_time: float = 5.0     # tempo entre cada spawn
@export var spawn_positions: Array[Vector2] = [] # pontos de spawn

@onready var timer: Timer = $Timer

func _ready():
	timer.wait_time = spawn_time
	timer.start()
	timer.timeout.connect(_on_spawn_timeout)

func _on_spawn_timeout():
	if goblin_scene == null:
		return
	
	# Define onde o goblin vai nascer
	var pos: Vector2
	if spawn_positions.size() > 0:
		pos = spawn_positions[randi() % spawn_positions.size()] # ponto aleatório
	else:
		pos = global_position  # se não tiver posições definidas, nasce no próprio spawner

	# Instancia o Goblin_Body
	var goblin = goblin_scene.instantiate()
	goblin.position = pos
	get_parent().add_child(goblin)
