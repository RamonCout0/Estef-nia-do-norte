extends CharacterBody2D

@export var velocidade: float = 180.0
@export var range_attack: float = 100.0
@export var distancia_minima: float = 150.0 # distância em que ele foge do player
@export var tnt_scene: PackedScene = preload("res://entities/Enemies/Goblin_TNT/tnt.tscn") # ajuste o caminho da sua TNT

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $Sprite2D/Hurtbox
@onready var fov: Area2D = $FOV_Goblin

var player: CharacterBody2D = null
var perseguindo: bool = false
var atacando: bool = false

# Estados
enum State { IDLE, ATTACK, RUN, DEAD }
var state: State = State.IDLE

func _ready() -> void:
	fov.body_entered.connect(_on_fov_body_entered)
	fov.body_exited.connect(_on_fov_body_exited)
	anim.animation_finished.connect(_on_anim_finished)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return # morto não faz nada

	match state:
		State.IDLE:
			process_idle(delta)
		State.ATTACK:
			process_attack(delta)
		State.RUN:
			process_run(delta)

# ---------------- Estados ----------------
func process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	if anim.has_animation("idle_TNT") and not anim.is_playing():
		anim.play("idle_TNT")

	if player:
		sprite.scale.x = -1 if player.global_position.x < global_position.x else 1

	if player and perseguindo:
		change_state(State.ATTACK)

func process_attack(delta: float) -> void:
	if not player or not perseguindo:
		change_state(State.IDLE)
		return

	var distancia = global_position.distance_to(player.global_position)
	sprite.scale.x = -1 if player.global_position.x < global_position.x else 1

	if distancia <= distancia_minima:
		change_state(State.RUN)
		return

	velocity = Vector2.ZERO
	move_and_slide()

	if anim.has_animation("attack_TNT") and not anim.is_playing():
		anim.play("attack_TNT")

func process_run(delta: float) -> void:
	if not player:
		change_state(State.IDLE)
		return

	var direcao_fuga = (global_position - player.global_position).normalized()
	velocity = direcao_fuga * velocidade
	move_and_slide()
	sprite.scale.x = -1 if velocity.x < 0 else 1

	if anim.has_animation("run_TNT") and not anim.is_playing():
		anim.play("run_TNT")

	var distancia = global_position.distance_to(player.global_position)
	if distancia > distancia_minima * 2:
		change_state(State.ATTACK)

# ---------------- Transição de Estados ----------------
func change_state(new_state: State) -> void:
	state = new_state
	match state:
		State.IDLE:
			atacando = false
			if anim.has_animation("idle_TNT"):
				anim.play("idle_TNT")

		State.ATTACK:
			atacando = true
			velocity = Vector2.ZERO
			move_and_slide()
			if anim.has_animation("attack_TNT"):
				anim.play("attack_TNT")

		State.RUN:
			atacando = false
			if anim.has_animation("run_TNT"):
				anim.play("run_TNT")

		State.DEAD:
			atacando = false
			perseguindo = false
			velocity = Vector2.ZERO
			move_and_slide()
			hurtbox.monitoring = false
			fov.monitoring = false
			collision_layer = 0
			collision_mask = 0
			if anim.has_animation("dead_TNT"):
				anim.play("dead_TNT")
			else:
				queue_free()

# ---------------- FOV ----------------
func _on_fov_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and state != State.DEAD:
		perseguindo = true
		player = body
		if state == State.IDLE:
			change_state(State.ATTACK)

func _on_fov_body_exited(body: Node2D) -> void:
	if body == player:
		perseguindo = false
		player = null
		if state != State.DEAD:
			change_state(State.IDLE)

# ---------------- Ataque ----------------
func _on_anim_finished(anim_name: StringName) -> void:
	if state == State.DEAD and anim_name == "dead_TNT":
		queue_free() # remove do jogo depois da animação

	if anim_name == "attack_TNT" and state == State.ATTACK:
		atacando = false
		if player and global_position.distance_to(player.global_position) <= range_attack and global_position.distance_to(player.global_position) > distancia_minima:
			change_state(State.ATTACK)

# ---------------- Hurtbox ----------------
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if state == State.DEAD:
		return
	if area.is_in_group("Hitbox"):
		print("TNT recebeu dano -> morreu")
		change_state(State.DEAD)

# ---------------- Lançar TNT ----------------
func lancar_tnt():
	if not player or not tnt_scene:
		return

	var tnt = tnt_scene.instantiate()
	get_parent().add_child(tnt)
	tnt.global_position = global_position

	var direcao = (player.global_position - global_position).normalized()
	if tnt.has_method("set_direcao"):
		tnt.set_direcao(direcao)
