extends CharacterBody2D

@export var velocidade: float = 100.0
@export var range_attack: float = 100.0

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $Sprite2D/Hitbox
@onready var hurtbox: Area2D = $Sprite2D/Hurtbox
@onready var fov: Area2D = $FOV_Goblin

var player: CharacterBody2D = null
var perseguindo: bool = false
var atacando: bool = false

var morto: bool = false

# Controle de estados
enum State { IDLE, CHASE, ATTACK, STUN }
var state: State = State.IDLE

# Controle de stun
var stun_duration: float = 0.0


func _ready() -> void:
	fov.body_entered.connect(_on_fov_body_entered)
	fov.body_exited.connect(_on_fov_body_exited)
	anim.animation_finished.connect(_on_anim_finished)


func _physics_process(delta: float) -> void:
  if morto:
		return  # Se morreu, não faz mais nada
	match state:
		State.IDLE:
			process_idle(delta)
		State.CHASE:
			process_chase(delta)
		State.ATTACK:
			process_attack(delta)
		State.STUN:
			process_stun(delta)


# ---------------- Estados ----------------
func process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	if anim.has_animation("idle") and not anim.is_playing():
		anim.play("idle")

	# Se o player estiver no FOV → persegue
	if player and perseguindo:
		change_state(State.CHASE)


func process_chase(delta: float) -> void:
	if not player or not perseguindo:
		change_state(State.IDLE)
		return

	var direcao = (player.global_position - global_position).normalized()
	var distancia = global_position.distance_to(player.global_position)

	# vira sprite
	sprite.scale.x = -1 if player.global_position.x < global_position.x else 1

	if distancia > range_attack:
		velocity = direcao * velocidade
		move_and_slide()
		if anim.has_animation("Goblin_Run") and not atacando:
			anim.play("Goblin_Run")
	else:
		change_state(State.ATTACK)


func process_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	# aqui só espera animação terminar → troca de estado acontece no _on_anim_finished()


func process_stun(delta: float) -> void:
	stun_duration -= delta
	velocity = Vector2.ZERO
	move_and_slide()
	if stun_duration <= 0:
		# Decide pra onde vai depois do stun
		if player and perseguindo:
			change_state(State.CHASE)
		else:
			change_state(State.IDLE)


# ---------------- Transição de Estados ----------------
func change_state(new_state: State) -> void:
	state = new_state
	match state:
		State.IDLE:
			atacando = false
			if anim.has_animation("idle"):
				anim.play("idle")

		State.CHASE:
			atacando = false
			if anim.has_animation("Goblin_Run"):
				anim.play("Goblin_Run")

		State.ATTACK:
			atacando = true
			velocity = Vector2.ZERO
			move_and_slide()
			if anim.has_animation("Goblin_Attack"):
				anim.play("Goblin_Attack")
			else:
				print("!! Animação 'Goblin_Attack' não encontrada.")

		State.STUN:
			atacando = false
			velocity = Vector2.ZERO
			if anim.has_animation("Goblin_Stun"):
				anim.play("Goblin_Stun")
			else:
				anim.play("idle")


# ---------------- FOV ----------------
func _on_fov_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		perseguindo = true
		player = body
		if state == State.IDLE:
			change_state(State.CHASE)


func _on_fov_body_exited(body: Node2D) -> void:
	if body == player:
		perseguindo = false
		player = null
		if state != State.STUN and state != State.ATTACK:
			change_state(State.IDLE)


# ---------------- Ataque ----------------
func _on_anim_finished(anim_name: StringName) -> void:
	if anim_name == "Goblin_Attack":
		atacando = false
		# Decide próximo estado
		if player and global_position.distance_to(player.global_position) <= range_attack:
			change_state(State.ATTACK)
		elif player and perseguindo:
			change_state(State.CHASE)
		else:
			change_state(State.IDLE)


# ---------------- Stun -----------------
func stun(time: float) -> void:
	stun_duration = time
	change_state(State.STUN)


# ---------------- Hitbox ----------------
func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox") and state == State.ATTACK:
		print("Goblin aplicou dano ao Player!")
		player.take_damage(20)


# ---------------- Hurtbox ----------------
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
		# Primeira animação (morte normal)
		anim.play("Dead_goblin")
		await anim.animation_finished
		# Segunda animação (caveira sumindo)
		anim.play("Dead_goblin2")
		await anim.animation_finished
		# Remove o goblin da cena

		queue_free()
