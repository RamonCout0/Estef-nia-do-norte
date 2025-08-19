extends CharacterBody2D

@export var speed: float = 100.0
@export var attack_range: float = 50.0
@export var chase_range: float = 300.0
@export var stop_distance: float = 30.0  # Distância mínima para parar antes do jogador

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D

var atacando: bool = false
var morto: bool = false
var player: CharacterBody2D = null

func _ready():
	player = get_tree().get_first_node_in_group("Player")
	if player == null:
		print("Aviso: Nenhum jogador encontrado na cena!")

func _physics_process(delta: float) -> void:
	if morto:
		return  # Se morreu, não faz mais nada

	if player == null:
		player = get_tree().get_first_node_in_group("Player")
		if player == null:
			velocity = Vector2.ZERO
			if not atacando:
				anim.play("idle_goblin")
			return

	var distance_to_player = global_position.distance_to(player.global_position)
	var direction = (player.global_position - global_position).normalized()

	# Flip sprite baseado na posição do player
	sprite.scale.x = -1 if player.global_position.x < global_position.x else 1

	# Parar se o jogador estiver muito longe
	if distance_to_player > chase_range:
		velocity = Vector2.ZERO
		if not atacando:
			anim.play("idle_goblin")
		return

	# Ataque se estiver no alcance
	if distance_to_player <= attack_range:
		if not atacando:
			atacando = true
			velocity = Vector2.ZERO
			anim.play("Goblin_Attack")
	else:
		# Cancelar ataque se saiu do alcance
		if atacando:
			atacando = false
			anim.play("idle_goblin")
		else:
			# Movimentação: para antes do player
			if distance_to_player > stop_distance:
				velocity = direction * speed
			else:
				velocity = Vector2.ZERO
			anim.play("goblin_run" if velocity.length() > 0 else "idle_goblin")

	# Movimenta respeitando colisões
	var collision = move_and_collide(velocity * delta)
	if collision and collision.get_collider() == player:
		velocity = Vector2.ZERO

# Recebe dano e toca animações de morte
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hitbox") and not morto:
		print("Goblin Recebendo Dano")
		morto = true
		velocity = Vector2.ZERO
		# Primeira animação (morte normal)
		anim.play("Dead_goblin")
		await anim.animation_finished
		# Segunda animação (caveira sumindo)
		anim.play("Dead_goblin2")
		await anim.animation_finished
		# Remove o goblin da cena
		queue_free()
