extends ProgressBar
@export var player : Player

func _ready() -> void:
	if player == null:
		push_error("HealthBar: arraste o nó Player para o campo 'player' no Inspector.")
		return
	step = 0                # aceita valores fracionados
	min_value = 0
	max_value = player.max_hp
	player.updateHud.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if player:
		value = player.current_hp  # valor absoluto (0..max_hp)
