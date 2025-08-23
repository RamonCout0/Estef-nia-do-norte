extends CharacterBody2D

# Nós
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var sprite_tnt: Sprite2D = $TNT
@onready var hurtbox: Area2D = $TNT/Hurtbox
@onready var hitbox_explosao: Area2D = $TNT/Hitbox_Explosao
@onready var hitbox_shape: CollisionShape2D = $TNT/Hitbox_Explosao/CollisionShape2D

# Variáveis de controle
var explodiu: bool = false
var direction: Vector2 = Vector2.ZERO
var girando: bool = false
var corpos_atingidos: Array = []

# Configurações exportáveis
@export var speed: float = 300.0
@export var dano: int = 50
@export var rotacao_speed: float = 720.0

func _ready():
	# Configuração inicial da hurtbox
	hurtbox.monitoring = true
	hurtbox.body_entered.connect(_on_hurtbox_body_entered)

	# Hitbox da explosão: monitoring true, mas shape desabilitado inicialmente
	hitbox_explosao.monitoring = true
	hitbox_shape.disabled = true
	hitbox_explosao.body_entered.connect(_on_hitbox_explosao_body_entered)
	hitbox_explosao.area_entered.connect(_on_hitbox_explosao_area_entered)

	anim.play("idle_TNT")
	anim.animation_finished.connect(_on_anim_finished)

func set_direcao(force: Vector2):
	direction = force.normalized() * speed
	girando = true  

func _physics_process(delta: float) -> void:
	if not explodiu and direction != Vector2.ZERO:
		velocity = direction
		move_and_slide()
		if girando:
			sprite_tnt.rotation_degrees += rotacao_speed * delta

func _on_hurtbox_body_entered(body: Node):
	if explodiu:
		return
	if body.is_in_group("Player") or body.is_in_group("Chao"):
		explodir()

func explodir():
	if explodiu:
		return
	explodiu = true
	velocity = Vector2.ZERO
	girando = false
	sprite_tnt.rotation_degrees = 0

	# Desativa a hurtbox
	hurtbox.monitoring = false

	# Ativa o shape da hitbox de explosão
	hitbox_shape.disabled = false

	# Dano imediato a quem já está na área
	var corpos_na_area = hitbox_explosao.get_overlapping_bodies()
	for body in corpos_na_area:
		_aplicar_dano(body)

	var areas_na_area = hitbox_explosao.get_overlapping_areas()
	for area in areas_na_area:
		_aplicar_dano(area)

	anim.play("explosao_TNT")

# Sinais da hitbox da explosão
func _on_hitbox_explosao_body_entered(body: Node) -> void:
	_aplicar_dano(body)

func _on_hitbox_explosao_area_entered(area: Area2D) -> void:
	_aplicar_dano(area)

# Função auxiliar para aplicar dano
func _aplicar_dano(body: Node):
	if body.is_in_group("Player") and body.has_method("take_damage") and body not in corpos_atingidos:
		body.take_damage(dano)
		corpos_atingidos.append(body)
		print("Dano aplicado a: ", body.name)  # Debug

func _on_anim_finished(anim_name: StringName) -> void:
	if anim_name == "explosao_TNT":
		queue_free()
