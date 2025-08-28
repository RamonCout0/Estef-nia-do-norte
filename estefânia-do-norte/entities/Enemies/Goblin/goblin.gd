extends CharacterBody2D

@export var velocidade: float = 100.0
@export var range_attack: float = 100.0
@export var atack_damage: float = 20.0

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $Sprite2D/Hitbox
@onready var hurtbox: Area2D = $Sprite2D/Hurtbox
@onready var fov: Area2D = $FOV_Goblin

var player: CharacterBody2D = null
var perseguindo: bool = false
var atacando: bool = false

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

# Signals

signal updateHud

# Controle de estados
enum State { IDLE, CHASE, ATTACK, STUN, DEAD }
var state: State = State.IDLE

# Controle de stun
var stun_duration: float = 2.0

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
		return  # morto não faz nada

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
	if player and perseguindo:
		change_state(State.CHASE)

func process_chase(delta: float) -> void:
	if not player or not perseguindo:
		change_state(State.IDLE)
		return
	var direcao = (player.global_position - global_position).normalized()
	var distancia = global_position.distance_to(player.global_position)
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

func process_stun(delta: float) -> void:
	stun_duration -= delta
	velocity = Vector2.ZERO
	move_and_slide()
	if stun_duration <= 0:
		current_postureBreaker = 0
		stun_duration = 2.0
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

		State.STUN:
			atacando = false
			velocity = Vector2.ZERO
			if anim.has_animation("Goblin_Stun"):
				anim.play("Goblin_Stun")
			else:
				anim.play("idle")

		State.DEAD:
			velocity = Vector2.ZERO
			atacando = false
			perseguindo = false

			# ---------- DESATIVA COLISÕES ----------
			hitbox.monitoring = false
			hurtbox.monitoring = false
			fov.monitoring = false
			collision_layer = 0
			collision_mask = 0
			# ---------------------------------------

			if anim.has_animation("Dead_goblin"):
				anim.play("Dead_goblin")
			else:
				queue_free()  # caso não tenha animação, remove direto

# ---------------- FOV ----------------
func _on_fov_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and state != State.DEAD:
		perseguindo = true
		player = body
		if state == State.IDLE:
			change_state(State.CHASE)

func _on_fov_body_exited(body: Node2D) -> void:
	if body == player:
		perseguindo = false
		player = null
		if state not in [State.STUN, State.ATTACK, State.DEAD]:
			change_state(State.IDLE)

# ---------------- Ataque ----------------
func _on_anim_finished(anim_name: StringName) -> void:
	if state == State.DEAD and anim_name == "Dead_goblin":
		queue_free()  # remove o goblin depois da animação

	if anim_name == "Goblin_Attack" and state == State.ATTACK:
		atacando = false
		if player and global_position.distance_to(player.global_position) <= range_attack:
			change_state(State.ATTACK)
		elif player and perseguindo:
			change_state(State.CHASE)
		else:
			change_state(State.IDLE)

# ---------------- Stun -----------------
func stun(time: float) -> void:
	if state == State.DEAD:
		return
	stun_duration = time
	change_state(State.STUN)
	
	
# --------------- Take ------------------

func take_damage(amount: int):
	current_hp -= amount
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.RED, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	if current_hp <= 0:
		change_state(State.DEAD)
		
func take_posture(amount: int):
	current_postureBreaker += amount
	if current_postureBreaker >= 100:
		stun(stun_duration)

# ---------------- Hitbox ----------------
func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox") and state == State.ATTACK:
		print("Goblin aplicou dano ao Player!")
		player.take_damage(atack_damage)

# ---------------- Hurtbox ----------------
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if state == State.DEAD:
		return
	if area.is_in_group("Hitbox"):
		print("Goblin Recebeu dano")
