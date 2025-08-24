extends Area2D

@export var speed: float = 800.0
@export var damage: int = 45.0
@export var rotation_speed: float = 15.0 # velocidade de giro em rad/s
var direction: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite2D

@export var posture_breaker_add: int = 25

func _ready() -> void:
	if direction != Vector2.ZERO:
		rotation = direction.angle()

func _physics_process(delta: float) -> void:
	if direction == Vector2.ZERO:
		return

	# Move o machado
	position += direction * speed * delta

	# Gira o machado continuamente
	rotation += rotation_speed * delta

	# Remove se sair da tela
	var viewport = get_viewport_rect()
	if not viewport.has_point(global_position):
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox"):
		var inimigo = area.get_parent().get_parent()
		if inimigo.has_method("take_damage"):
			inimigo.take_damage(damage)
		if inimigo.has_method("take_posture"):
			inimigo.take_posture(posture_breaker_add)
		queue_free()
