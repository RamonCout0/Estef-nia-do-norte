extends Node2D

@export var player : CharacterBody2D
@export var goblin : PackedScene
@export var goblintnt : PackedScene

var distance : float = 400

# -------- Timer Vars --------
var minute : int = 0:
	set(value):
		minute = value
		%Minute.text = str(value)

var second : int = 0:
	set(value):
		second = value
		if second >= 20:
			second = 0
			minute += 1
			# quando um minuto completo passar → spawn da wave
			spawn_wave()
		%Second.text = str(second).lpad(2, "0")


# -------- Spawns --------
func spawn_enemy(scene: PackedScene, pos: Vector2):
	var instance = scene.instantiate()
	instance.global_position = pos
	instance.player = player
	get_tree().current_scene.add_child(instance)

func get_random_position() -> Vector2:
	return player.global_position + distance * Vector2.RIGHT.rotated(randf_range(0, 2 * PI))  # <-- usar global_position

func spawn_wave():
	# 5 goblins
	for i in range(5):
		spawn_enemy(goblin, get_random_position())
	# 2 goblinTNT
	for i in range(2):
		spawn_enemy(goblintnt, get_random_position())

func _ready() -> void:
	# wave inicial logo no começo
	call_deferred("spawn_wave") 

# -------- Timer --------
func _on_timer_timeout() -> void:
	second += 1
