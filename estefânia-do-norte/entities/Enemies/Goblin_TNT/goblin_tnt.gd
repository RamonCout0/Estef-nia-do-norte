extends CharacterBody2D

@export var velocidade: float = 180.0
@export var range_attack: float = 100.0
@export var distancia_minima: float = 150.0
@export var tnt_scene: PackedScene

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $Sprite2D/Hurtbox
@onready var fov: Area2D = $FOV_Goblin

# Atributos

@export var max_hp: int: set = _set_max_hp
func _set_max_hp(value: int):
	max_hp = value
	$Enemy_HUD/Enemy_HeathBar.max_value = value
	
var current_hp : int: set = _set_hp
func  _set_hp(value:int ):
	current_hp = value
	$Enemy_HUD/Enemy_HeathBar.value = value
	
@export var max_postureBreaker : int: set = _set_max_postureBreaker
func _set_max_postureBreaker(value: int):
	max_postureBreaker = value
	$Enemy_HUD/Enemy_PostureBar.value = value
	
var current_postureBreaker : int: set = _set_postureBreaker
func _set_postureBreaker(value: int):
	current_postureBreaker = value
	$Enemy_HUD/Enemy_PostureBar. value = value

# Controle de stun
var stun_duration: float = 2.0

var player: CharacterBody2D = null
var perseguindo := false

enum State { IDLE, ATTACK, RUN, DEAD, STUN }
var state: State = State.IDLE

func _ready() -> void:
	max_hp = 100
	current_hp = max_hp
	max_postureBreaker = 100
	current_postureBreaker = 0
	fov.body_entered.connect(_on_fov_body_entered)
	fov.body_exited.connect(_on_fov_body_exited)
	anim.animation_finished.connect(_on_anim_finished)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	match state:
		State.IDLE:   
			process_idle()
		State.ATTACK: 
			process_attack()
		State.RUN:    
			process_run()
		State.STUN:
			process_stun(delta)

# ---------------- Estados ----------------
func process_idle() -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	anim.play("idle_serafim")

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
	anim.play("attack_serafim")

func process_run() -> void:
	if not player:
		return change_state(State.IDLE)

	velocity = (global_position - player.global_position).normalized() * velocidade
	move_and_slide()
	sprite.scale.x = -1 if velocity.x < 0 else 1
	anim.play("idle_serafim")

	if global_position.distance_to(player.global_position) > distancia_minima * 2:
		change_state(State.ATTACK)
		
func process_stun(delta: float) -> void:
	stun_duration -= delta
	velocity = Vector2.ZERO
	move_and_slide()
	if stun_duration <= 0:
		current_postureBreaker = 0
		stun_duration = 2.0
		change_state(State.IDLE)

# ---------------- Transição de Estados ----------------
func change_state(new_state: State) -> void:
	state = new_state
	match state:
		State.IDLE:   
			anim.play("idle_serafim")
		State.ATTACK: 
			anim.play("attack_serafim")
		State.RUN:    
			anim.play("idle_serafim")
		State.DEAD:
			perseguindo = false
			velocity = Vector2.ZERO
			move_and_slide()
			hurtbox.monitoring = false
			fov.monitoring = false
			collision_layer = 0
			collision_mask = 0
			if anim.has_animation("die_serafim"):
				anim.play("die_serafim")
			else:
				queue_free()
		State.STUN:
			
			velocity = Vector2.ZERO
			if anim.has_animation("Goblin_Stun"):
				anim.play("Goblin_Stun")
			else:
				anim.play("idle_serafim")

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
	if state == State.DEAD and anim_name == "die_serafim":
		queue_free()

# --------------- Take ------------------

func take_damage(amount: int):
	current_hp -= amount
	if current_hp <= 0:
		change_state(State.DEAD)
		
func take_posture(amount: int):
	current_postureBreaker += amount
	if current_postureBreaker >= 100:
		stun(stun_duration)

# ---------------- Stun -----------------
func stun(time: float) -> void:
	if state == State.DEAD:
		return
	stun_duration = time
	change_state(State.STUN)
	

# ---------------- Hurtbox ----------------
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if state == State.DEAD:
		return
	if area.is_in_group("Hitbox"):
		print("Serafim Recebeu dano")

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
