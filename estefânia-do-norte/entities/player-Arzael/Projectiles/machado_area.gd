extends Area2D
class_name Machado

@export var speed : float = 800.0
var direction : Vector2 = Vector2.ZERO
@export var damage : int = 25

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	if direction != Vector2.ZERO:
		# Rotaciona o sprite para apontar na direção do lançamento
		rotation = direction.angle()

func _physics_process(delta: float) -> void:
	if direction == Vector2.ZERO:
		return

	position += direction * speed * delta

	# Remove o machado se sair da tela
	var viewport = get_viewport_rect()
	if not viewport.has_point(global_position):
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox"):
		var inimigo = area.get_parent()
		if inimigo.has_method("take_damage"):
			inimigo.take_damage(damage)
		queue_free()
