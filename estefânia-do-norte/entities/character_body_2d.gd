extends CharacterBody2D

# Velocidade
const PLAYER_SPEED : float = 200.0    # Velocidade normal
const SPRINT_SPEED : float = 400.0    # Velocidade correndo

# Atributos
var max_hp : int = 100
var hp : int = max_hp

var max_mana : int = 50
var mana : int = max_mana

var max_stamina : int = 100
var stamina : int = max_stamina

# Taxas de regeneração/consumo
const STAMINA_CONSUMO_SPRINT : float = 20.0   # Consumo por segundo correndo
const STAMINA_REGEN : float = 10.0            # Regen por segundo
const HP_REGEN : float = 1.0
const MANA_REGEN : float = 5.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _process(delta: float) -> void:
	moviment_player(delta)
	regenerar_atributos(delta)

func moviment_player(delta: float) -> void:
	var velocity = Input.get_vector("mov_left","mov_right","mov_up","mov_down")

	if velocity.length() > 0:
		# Se estiver segurando Shift e tiver estamina → correr
		if Input.is_action_pressed("sprint") and stamina > 0:
			velocity = velocity.normalized() * SPRINT_SPEED
			stamina -= STAMINA_CONSUMO_SPRINT * delta
		else:
			velocity = velocity.normalized() * PLAYER_SPEED

		if velocity.x != 0:
			anim.play("running_left")
		elif velocity.y > 0:
			anim.play("running_down")
		elif velocity.y < 0:
			anim.play("running_up")
	else:
		anim.play("idle")

	anim.flip_h = velocity.x > 0
	position += velocity * delta
	stamina = clamp(stamina, 0, max_stamina)

func regenerar_atributos(delta: float) -> void:
	# Regenera estamina apenas se não estiver correndo
	if not Input.is_action_pressed("sprint"):
		stamina += STAMINA_REGEN * delta
		stamina = min(stamina, max_stamina)

	# Regeneração de vida e mana
	hp = min(hp + HP_REGEN * delta, max_hp)
	mana = min(mana + MANA_REGEN * delta, max_mana)
