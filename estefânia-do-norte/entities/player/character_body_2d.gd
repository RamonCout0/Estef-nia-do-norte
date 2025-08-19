extends CharacterBody2D
class_name Player

# --------- Sinal ---------
signal updateHud

# --------- Velocidades ---------
const PLAYER_SPEED : float = 200.0
const SPRINT_SPEED : float = 400.0 # (não usado)
@export var DASH_SPEED : float = 1000

# --------- Direções ---------
var mouse_direction = Vector2.ZERO
var direction = Vector2()
var DASH_DIRECTION = Vector2()

# --------- Atributos ---------
@export var max_hp : int = 100
var current_hp : float
@export var max_mana : int = 50
var current_mana : float
@export var max_stamina : int = 100
var current_stamina : float

# --------- Taxas ---------
const STAMINA_REGEN : float = 10.0
const HP_REGEN : float = 1.0
const MANA_REGEN : float = 5.0

# --------- Controle de ação ---------
var atacando : bool = false
var attack2 : bool = false
var guardando : bool = false
var canDash : bool = true
var dashing : bool = false
var dash_duration := 0.25
var parry_window : bool = false
var parry_window_duration := 0.3

# --------- Nós ---------
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	# Inicia currents com os máximos (como você pediu)
	current_hp = float(max_hp)
	current_mana = float(max_mana)
	current_stamina = float(max_stamina)

	anim.animation_finished.connect(_on_animation_finished)

	# Atualiza HUD inicial
	updateHud.emit()

func _physics_process(delta: float) -> void:
	calcular_direcao()
	calcular_direcao_mouse()

	iniciar_dash()
	if dashing:
		return

	iniciar_ataque()
	if iniciar_defesa():
		return

	if not atacando:
		moviment_player(delta)
	else:
		velocity = Vector2.ZERO
		move_and_slide()

	regenerar_atributos(delta)

# --------- Movimentação (sem sprint) ---------
func moviment_player(delta: float) -> void:
	var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
	var velocidade = Vector2.ZERO

	if input_dir != Vector2.ZERO:
		velocidade = input_dir.normalized() * PLAYER_SPEED
		anim.play("Warrior_Run")
	else:
		anim.play("idle")

	velocity = velocidade
	move_and_slide()

# --------- Direção ---------
func calcular_direcao() -> void:
	direction = Vector2(
		Input.get_action_strength("mov_right") - Input.get_action_strength("mov_left"),
		Input.get_action_strength("mov_down") - Input.get_action_strength("mov_up")
	)

func calcular_direcao_mouse() -> void:
	mouse_direction = (get_global_mouse_position() - global_position).normalized()
	if abs(mouse_direction.x) > abs(mouse_direction.y):
		sprite.scale.x = -1 if mouse_direction.x < 0 else 1
	else:
		sprite.scale.x = 1

# --------- Regeneração ---------
func regenerar_atributos(delta: float) -> void:
	current_hp = min(current_hp + HP_REGEN * delta, max_hp)
	current_mana = min(current_mana + MANA_REGEN * delta, max_mana)
	current_stamina = min(current_stamina + STAMINA_REGEN * delta, max_stamina)
	updateHud.emit()

# --------- Ações ---------
func iniciar_ataque() -> void:
	if Input.is_action_just_pressed("attack") and not atacando:
		atacando = true
		var anim_prefix = ""
		if abs(mouse_direction.x) > abs(mouse_direction.y):
			anim_prefix = "Warrior_Attack"
		elif mouse_direction.y < 0:
			anim_prefix = "Warrior_AttackUp"
		else:
			anim_prefix = "Warrior_AttackDown"

		if not attack2:
			anim.play(anim_prefix)
			attack2 = true
		else:
			anim.play(anim_prefix + "2")
			attack2 = false

func iniciar_defesa() -> bool:
	if not atacando and Input.is_action_just_pressed("guard"):
		velocity = Vector2.ZERO
		move_and_slide()
		guardando = true
		anim.play("Warrior_Parry")
		parry_window = true
		$"../Parry_Timer".start(parry_window_duration)
		return true
	elif not atacando and Input.is_action_pressed("guard"):
		velocity = Vector2.ZERO
		move_and_slide()
		guardando = true
		anim.play("Warrior_Guard")
		return true
	else:
		guardando = false
		return false  

func iniciar_dash() -> void:
	if atacando:
		return
	if Input.is_action_just_pressed("dash") and canDash and direction != Vector2.ZERO:
		canDash = false
		dashing = true
		take_stamina(25)
		DASH_DIRECTION = direction.normalized()
		velocity = DASH_DIRECTION * DASH_SPEED
		$"../Dash_Coldown".start()
		$"../Dashing_timer".start(dash_duration)
	if dashing:
		anim.play("Warrior_Dash")
		move_and_slide()

func take_stamina(amount: int):
	current_stamina = max(current_stamina - amount, 0)
	updateHud.emit()

func take_damage(amount: int):
	current_hp = max(current_hp - amount, 0)
	updateHud.emit()
	if current_hp <= 0:
		queue_free()

# --------- Timers/Animações ---------
func _on_animation_finished(anim_name: String) -> void:
	if anim_name.begins_with("Warrior_Attack"):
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

# --------- Colisões (exemplo) ---------
func _on_hurt_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hitbox"):
		if guardando:
			if parry_window:
				parry_window = false
				var inimigo = area.get_parent().get_parent()
				if inimigo and inimigo.has_method("stun"):
					inimigo.stun(1.5)
			else:
				# defesa sem parry
				pass
		else:
			take_damage(10)


func _on_hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox"):
		print("Player enviando dano")

func _on_parry_timer_timeout() -> void:
	parry_window = false
