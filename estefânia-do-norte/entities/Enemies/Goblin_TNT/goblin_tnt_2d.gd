extends CharacterBody2D

@export var velocidade: float = 180.0
@export var range_attack: float = 100.0
@export var distancia_minima: float = 150.0
@export var tnt_scene: PackedScene = preload("res://entities/Enemies/Goblin_TNT/tnt.tscn")

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $Sprite2D/Hurtbox
@onready var fov: Area2D = $FOV_Goblin

var player: CharacterBody2D = null
var perseguindo := false

enum State { IDLE, ATTACK, RUN, DEAD }
var state: State = State.IDLE

func _ready() -> void:
	fov.body_entered.connect(_on_fov_body_entered)
	fov.body_exited.connect(_on_fov_body_exited)
	anim.animation_finished.connect(_on_anim_finished)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	match state:
		State.IDLE:   process_idle()
		State.ATTACK: process_attack()
		State.RUN:    process_run()

# ---------------- Estados ----------------
func process_idle() -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	anim.play("idle_TNT")

	if player:
		sprite.scale.x = -1 if player.global_position.x < global_position.x else 1
		if perseguindo:
			change_state(State.ATTACK)

func process_attack() -> void:
	if not player or not perseguindo:
		return change_state(State.IDLE)

	var distancia = global_position.distance_to(player.global_position)
	sprite.scale.x = -1 if player.global_position.x < global_position.x else 1

	if distancia <= distancia_minima:
		return change_state(State.RUN)

	velocity = Vector2.ZERO
	move_and_slide()
	anim.play("attack_TNT")

func process_run() -> void:
	if not player:
		return change_state(State.IDLE)

	velocity = (global_position - player.global_position).normalized() * velocidade
	move_and_slide()
	sprite.scale.x = -1 if velocity.x < 0 else 1
	anim.play("run_TNT")

	if global_position.distance_to(player.global_position) > distancia_minima * 2:
		change_state(State.ATTACK)

# ---------------- Transição de Estados ----------------
func change_state(new_state: State) -> void:
	state = new_state
	match state:
		State.IDLE:   anim.play("idle_TNT")
		State.ATTACK: anim.play("attack_TNT")
		State.RUN:    anim.play("run_TNT")
		State.DEAD:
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

# ---------------- Animações ----------------
func _on_anim_finished(anim_name: StringName) -> void:
	if state == State.DEAD and anim_name == "dead_TNT":
		queue_free()

# ---------------- Hurtbox ----------------
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if state != State.DEAD and area.is_in_group("Hitbox"):
		print("TNT recebeu dano -> morreu")
		change_state(State.DEAD)

# ---------------- Lançar TNT ----------------
func lancar_tnt() -> void:
	if not player or not tnt_scene:
		return

	var tnt = tnt_scene.instantiate()
	get_parent().add_child(tnt)
	tnt.global_position = global_position

	var direcao = (player.global_position - global_position).normalized()
	if tnt.has_method("set_direcao"):
		tnt.set_direcao(direcao)
