extends CharacterBody2D

# Velocidades
const PLAYER_SPEED : float = 200.0
const SPRINT_SPEED : float = 400.0
@export var DASH_SPEED : float = 1000

# Direções 
var direction = Vector2()
var DASH_DIRECTION = Vector2()

# Atributos
var max_hp : int = 100
var hp : int = max_hp

var max_mana : int = 50
var mana : int = max_mana

var max_stamina : int = 100
var stamina : int = max_stamina

# Taxas de regeneração/consumo
const STAMINA_CONSUMO_SPRINT : float = 20.0
const STAMINA_REGEN : float = 10.0
const HP_REGEN : float = 1.0
const MANA_REGEN : float = 5.0

# Controle de ataque e guarda
var atacando : bool = false
var attack2 : bool = false
var guardando : bool = false
var canDash : bool = true
var dashing : bool = false
var dash_duration := 0.25 # segundos

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	if anim.sprite_frames:
		anim.sprite_frames = anim.sprite_frames.duplicate(true)

		if anim.sprite_frames.has_animation("Warrior_Attack1"):
			anim.sprite_frames.set_animation_loop("Warrior_Attack1", false)

		if anim.sprite_frames.has_animation("Warrior_Attack2"):
			anim.sprite_frames.set_animation_loop("Warrior_Attack2", false)

	anim.animation_finished.connect(_on_animation_finished)

func _process(delta: float) -> void:
	# Calcula direção primeiro
	calcular_direcao()

	

	# Dash
	iniciar_dash()
	if dashing:
		return
	

	# Ataque
	
	iniciar_ataque()

	# Guarda
	if iniciar_defesa():
		return


	# Movimento normal
	if not atacando:
		moviment_player(delta)
	else:
		velocity = Vector2.ZERO
		move_and_slide()

	regenerar_atributos(delta)

func moviment_player(delta: float) -> void:

	var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
	var velocidade = Vector2.ZERO

	if input_dir != Vector2.ZERO:
		if Input.is_action_pressed("sprint") and stamina > 0:
			velocidade = input_dir.normalized() * SPRINT_SPEED
			stamina -= STAMINA_CONSUMO_SPRINT * delta
		else:
			velocidade = input_dir.normalized() * PLAYER_SPEED

		anim.play("Warrior_Run")
		anim.flip_h = input_dir.x < 0
	else:
		anim.play("idle")

	velocity = velocidade
	move_and_slide()
	stamina = clamp(stamina, 0, max_stamina)

func calcular_direcao() -> void:
	direction = Vector2(
		Input.get_action_strength("mov_right") - Input.get_action_strength("mov_left"),
		Input.get_action_strength("mov_down") - Input.get_action_strength("mov_up")
	)

func regenerar_atributos(delta: float) -> void:
	if not Input.is_action_pressed("sprint"):
		stamina = min(stamina + STAMINA_REGEN * delta, max_stamina)

	hp = min(hp + HP_REGEN * delta, max_hp)
	mana = min(mana + MANA_REGEN * delta, max_mana)

# ----------- Sistema de Ações -------------

func iniciar_ataque() -> void:
	if Input.is_action_just_pressed("attack") and not atacando:
		atacando = true
		if not attack2:
			anim.play("Warrior_Attack1")
			attack2 = true
		else:
			anim.play("Warrior_Attack2")
			attack2 = false

func iniciar_defesa() -> bool:
	if not atacando and Input.is_action_pressed("guard"):
		velocity = Vector2.ZERO
		move_and_slide()
		guardando = true
		anim.play("Warrior_Guard")
		return true
	else:
		guardando = false
		return false  
	
func iniciar_dash() -> void:
	if Input.is_action_just_pressed("dash") and canDash and direction != Vector2.ZERO:
		canDash = false
		dashing = true
		DASH_DIRECTION = direction.normalized()
		velocity = DASH_DIRECTION * DASH_SPEED
		$"../Dash_Coldown".start()
		$"../Dashing_timer".start(dash_duration)
		
	if dashing:
		anim.play("Warrior_Dash")
		move_and_slide()
		return
	

#--------------- Timers -------------#

func _on_animation_finished() -> void:
	if anim.animation == "Warrior_Attack1" or anim.animation == "Warrior_Attack2":
		atacando = false
		var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
		if guardando:
			anim.play("Warrior_Guard")
		elif input_dir != Vector2.ZERO:
			anim.play("Warrior_Run")
			anim.flip_h = input_dir.x < 0
		else:
			anim.play("idle")

func _on_dash_coldown_timeout() -> void:
	canDash = true

func _on_dashing_timer_timeout() -> void:
	dashing = false
