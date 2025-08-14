extends CharacterBody2D

# Velocidades
const PLAYER_SPEED : float = 200.0
const SPRINT_SPEED : float = 400.0
@export var DASH_SPEED : float = 1000

# Direções 
var mouse_direction = Vector2.ZERO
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

		var attack_anims = [
			"Warrior_Attack", "Warrior_Attack2",
			"Warrior_AttackUp", "Warrior_AttackUp2",
			"Warrior_AttackDown", "Warrior_AttackDown2"
		]
		for a in attack_anims:
			if anim.sprite_frames.has_animation(a):
				anim.sprite_frames.set_animation_loop(a, false)

	anim.animation_finished.connect(_on_animation_finished)
	
func _process(delta: float) -> void:
	
	# Calcula direção primeiro
	calcular_direcao()
	
	calcular_direcao_mouse() # NOVO
	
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
	
func calcular_direcao_mouse() -> void:
	mouse_direction = (get_global_mouse_position() - global_position).normalized()
	# Define flip horizontal apenas quando for horizontal
	if abs(mouse_direction.x) > abs(mouse_direction.y):
		anim.flip_h = mouse_direction.x < 0
	else:
		anim.flip_h = false
		
func regenerar_atributos(delta: float) -> void:
	if not Input.is_action_pressed("sprint"):
		stamina = min(stamina + STAMINA_REGEN * delta, max_stamina)
	hp = min(hp + HP_REGEN * delta, max_hp)
	mana = min(mana + MANA_REGEN * delta, max_mana)
	
# ----------- Sistema de Ações -------------

func iniciar_ataque() -> void:
	if Input.is_action_just_pressed("attack") and not atacando:
		atacando = true
		var anim_prefix = ""
		# Escolhe prefixo da animação baseado na direção do mouse
		if abs(mouse_direction.x) > abs(mouse_direction.y):
			anim_prefix = "Warrior_Attack"
		elif mouse_direction.y < 0:
			anim_prefix = "Warrior_AttackUp"
		else:
			anim_prefix = "Warrior_AttackDown"
		# Alterna entre o ataque 1 e 2
		if not attack2:
			anim.play(anim_prefix)
			attack2 = true
		else:
			anim.play(anim_prefix + "2")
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
	# Impede o dash durante ataque (ou remove essa linha se quiser cancelar o ataque)
	if atacando:
		return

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

	
#--------------- Timers -------------#

func _on_animation_finished() -> void:
	# Qualquer animação que comece com "Warrior_Attack" conta como ataque
	if anim.animation.begins_with("Warrior_Attack"):
		atacando = false
		var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
		if guardando:
			anim.play("Warrior_Guard")
		elif input_dir != Vector2.ZERO:
			anim.play("Warrior_Run")
		else:
			anim.play("idle")
			
func _on_dash_coldown_timeout() -> void:
	canDash = true
	
func _on_dashing_timer_timeout() -> void:
	dashing = false
