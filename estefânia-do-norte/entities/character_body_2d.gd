extends CharacterBody2D

# Velocidades
const PLAYER_SPEED : float = 200.0
const SPRINT_SPEED : float = 400.0

# Direções 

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

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	# Garante que as animações de ataque não estejam em loop
	if anim.sprite_frames:
		# Duplica só uma vez para não sobrescrever configurações
		anim.sprite_frames = anim.sprite_frames.duplicate(true)

		if anim.sprite_frames.has_animation("Warrior_Attack1"):
			anim.sprite_frames.set_animation_loop("Warrior_Attack1", false)

		if anim.sprite_frames.has_animation("Warrior_Attack2"):
			anim.sprite_frames.set_animation_loop("Warrior_Attack2", false)

	anim.animation_finished.connect(_on_animation_finished)


func _process(delta: float) -> void:
	# Ataque (Mouse esquerdo ou tecla configurada)
	
	if Input.is_action_just_pressed("attack") and not atacando:
		iniciar_ataque()
	
	# Guarda (Espaço segurado)
	if not atacando and Input.is_action_pressed("guard"):
		velocity = Vector2.ZERO
		move_and_slide()
		iniciar_defesa()
		return
	else:
		guardando = false


	# Movimento normal se não estiver atacando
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

func regenerar_atributos(delta: float) -> void:
	if not Input.is_action_pressed("sprint"):
		stamina = min(stamina + STAMINA_REGEN * delta, max_stamina)

	hp = min(hp + HP_REGEN * delta, max_hp)
	mana = min(mana + MANA_REGEN * delta, max_mana)

func iniciar_ataque() -> void:
	atacando = true
	if (attack2 == false):
		anim.play("Warrior_Attack1")
		attack2 = true
	else:
		anim.play("Warrior_Attack2")
		attack2 = false
	
func iniciar_defesa() -> void:
	guardando = true
	anim.play("Warrior_Guard")



func _on_animation_finished() -> void:
	if anim.animation == "Warrior_Attack1" or anim.animation == "Warrior_Attack2":
		atacando = false
		# Decide para qual animação voltar
		var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
		if guardando:
			anim.play("Warrior_Guard")
		elif input_dir != Vector2.ZERO:
			anim.play("Warrior_Run")
			anim.flip_h = input_dir.x < 0
		else:
			anim.play("idle")
