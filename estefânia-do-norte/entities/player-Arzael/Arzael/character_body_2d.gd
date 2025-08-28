extends CharacterBody2D
class_name Player

const king : String = "Arzael"

# --------- Sinal ---------
signal updateHud
signal player_ready(player)

# --------- Velocidades ---------
const PLAYER_SPEED : float = 300.0
@export var DASH_SPEED : float = 1000

# --------- Enum de estados ---------
enum State { IDLE, RUN, ATTACK, GUARD, DASH, THROW, DEAD }
var current_state : State = State.IDLE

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

# --------- Controle ---------
var attack2 : bool = false
var canDash : bool = true
var dash_duration := 0.25
var parry_window : bool = false
var parry_window_duration := 0.3
@onready var throwpoint : Marker2D = $ThrowPoint

# --------- Custos/dano ---------
@export var throw_mana_cost: int = 10  
@export var dash_stamina_cost: int = 25  
@export var atack_damage: int = 15  
@export var atack_posture_add: int = 20
@export var parry_posture_add: int = 50    

# --------- Nós ---------
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D
@export var machado_scene : PackedScene


func _ready() -> void:
	current_hp = max_hp
	current_mana = max_mana
	current_stamina = max_stamina
	anim.animation_finished.connect(_on_animation_finished)
	updateHud.emit()
	print("Player pos:", position, " global:", global_position)
	

func _physics_process(delta: float) -> void:
	calcular_direcao()
	calcular_direcao_mouse()

	match current_state:
		State.IDLE: process_idle()
		State.RUN: process_run()
		State.ATTACK: process_attack()
		State.GUARD: process_guard()
		State.DASH: process_dash()
		State.THROW: process_throw()
		State.DEAD: return

	regenerar_atributos(delta)
	
# ---------------- Estados ----------------
func change_state(new_state: State) -> void:
	current_state = new_state

# ---------------- Processamentos ----------------
func process_idle() -> void:
	var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
	if Input.is_action_just_pressed("attack"):
		start_attack()
		return
	if Input.is_action_just_pressed("throw"):
		return
	if Input.is_action_pressed("guard"):
		start_guard()
		return
	if Input.is_action_just_pressed("dash") and canDash and direction != Vector2.ZERO:
		start_dash()
		return
	if input_dir != Vector2.ZERO:
		change_state(State.RUN)
		return

	velocity = Vector2.ZERO
	anim.play("idle_teste")
	move_and_slide()

func process_run() -> void:
	var input_dir = Input.get_vector("mov_left", "mov_right", "mov_up", "mov_down")
	if input_dir == Vector2.ZERO:
		change_state(State.IDLE)
		return
	if Input.is_action_just_pressed("attack"):
		start_attack()
		return
	if Input.is_action_just_pressed("throw"):
		return
	if Input.is_action_pressed("guard"):
		start_guard()
		return
	if Input.is_action_just_pressed("dash") and canDash:
		start_dash()
		return

	velocity = input_dir.normalized() * PLAYER_SPEED
	anim.play("Warrior_Run")
	move_and_slide()

func process_attack() -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	if not anim.is_playing():
		change_state(State.IDLE)

func process_throw() -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	if anim.current_animation != "Warrior_Throw":
		return
	if not anim.is_playing():
		change_state(State.IDLE)

func process_guard() -> void:
	# Enquanto segura defesa
	if Input.is_action_pressed("guard"):
		anim.play("Warrior_Guard")
	else:
		change_state(State.IDLE)

	velocity = Vector2.ZERO
	move_and_slide()

func process_dash() -> void:
	move_and_slide()
	anim.play("Warrior_Dash")

func process_dead() -> void:
	velocity = Vector2.ZERO
	move_and_slide()

# ---------------- Actions ----------------
func start_attack() -> void:
	change_state(State.ATTACK)
	velocity = Vector2.ZERO

	var anim_prefix = ""
	if abs(mouse_direction.x) > abs(mouse_direction.y):
		anim_prefix = "Warrior_Attack"
	elif mouse_direction.y < 0:
		anim_prefix = "Warrior_AttackUp"
	else:
		anim_prefix = "Warrior_AttackDown"

	if attack2:
		anim.play(anim_prefix + "2")
	else:
		anim.play(anim_prefix)
	attack2 = !attack2

func start_throw() -> void:
	if current_mana < throw_mana_cost:
		return
	take_mana(throw_mana_cost)
	updateHud.emit()
	
	change_state(State.THROW)
	velocity = Vector2.ZERO
	anim.play("Warrior_Throw")
	if machado_scene:
		var machado = machado_scene.instantiate()
		machado.global_position = throwpoint.global_position
		machado.rotation = mouse_direction.angle()
		machado.direction = mouse_direction
		get_tree().current_scene.add_child(machado)


func start_dash() -> void:
	if not canDash or direction == Vector2.ZERO:
		return
	if current_stamina < dash_stamina_cost:
		return
		
	take_stamina(dash_stamina_cost)
	updateHud.emit()	
		
	change_state(State.DASH)
	canDash = false
	DASH_DIRECTION = direction.normalized()
	velocity = DASH_DIRECTION * DASH_SPEED
	$"../Dash_Coldown".start()
	$"../Dashing_timer".start(dash_duration)

func start_guard() -> void:
	change_state(State.GUARD)
	anim.play("Warrior_Guard")

	# Abre a janela de parry
	parry_window = true
	$"../Parry_Timer".start(parry_window_duration)


# ---------------- Direções ----------------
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

# ---------------- Regen ----------------
func regenerar_atributos(delta: float) -> void:
	current_hp = min(current_hp + HP_REGEN * delta, max_hp)
	current_mana = min(current_mana + MANA_REGEN * delta, max_mana)
	current_stamina = min(current_stamina + STAMINA_REGEN * delta, max_stamina)
	updateHud.emit()

# ---------------- Aux ----------------
func take_mana(amount: int):
	current_mana = max(current_mana - amount, 0)
	updateHud.emit()

func take_stamina(amount: int):
	current_stamina = max(current_stamina - amount, 0)
	updateHud.emit()

func take_damage(amount: int):
	if current_state == State.GUARD and not parry_window:
		# Defesa normal → reduz dano
		amount = int(amount * 0.3) 
		print("Defendeu (Dano mitigado)")
	elif parry_window:
		print("Parry ativo, dano anulado!")
		parry_window = false 
		return
		
	current_hp = max(current_hp - amount, 0)
	updateHud.emit()
	if current_hp <= 0:
		change_state(State.DEAD)
		queue_free()

# ---------------- Timers/Anim ----------------
func _on_animation_finished(anim_name: String) -> void:
	if anim_name.begins_with("Warrior_Attack") or anim_name == "Warrior_Throw":
		change_state(State.IDLE)

func _on_dash_coldown_timeout() -> void:
	canDash = true

func _on_dashing_timer_timeout() -> void:
	change_state(State.IDLE)

func _on_parry_timer_timeout() -> void:
	parry_window = false
	
	
# ---------------- HitBox/HurtBox ----------------
func _on_hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hurtbox"):
		var enemy = area.get_parent().get_parent()
		if enemy.has_method("take_damage"):
			enemy.take_damage(atack_damage)
		if enemy.has_method("take_posture"):
			enemy.take_posture(atack_posture_add)
		

func _on_hurt_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("Hitbox"):
		if parry_window:
			print("Parry executado!")
			var enemy = area.get_parent().get_parent()
			if enemy.has_method("take_posture"):
				enemy.take_posture(parry_posture_add) 
			
