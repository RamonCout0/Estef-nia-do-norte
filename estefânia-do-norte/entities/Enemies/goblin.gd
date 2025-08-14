extends CharacterBody2D

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D  # Nome do seu sprite no Goblin
var atacando : bool = false
var player: Node2D = null

func _process(delta: float) -> void:
	if atacando == false:
		anim.play("idle")

	# Se tiver player, ajusta a direção do olhar
	if player:
		if player.global_position.x < global_position.x:
			sprite.scale.x = -1   # Olha para a esquerda
		else:
			sprite.scale.x = 1  # Olha para a direita

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox"):
		print("Goblin Enviando Dano")

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hitbox"):
		print("Goblin Recebendo Dano")
		owner.queue_free()

func _on_fov_goblin_body_entered(body: Node2D) -> void:
	atacando = true
	if body.is_in_group("Player"):
		player = body
		anim.play("Goblin_Attack")
		print ("Goblin Atacando")
		
func _on_fov_goblin_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		atacando = false
		player = null
