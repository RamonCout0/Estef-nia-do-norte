extends ProgressBar
@export var player : Player

func _ready() -> void:
	if player == null:
		push_error("StaminaBar: arraste o nó Player para o campo 'player' no Inspector.")
		return
	step = 0
	min_value = 0
	max_value = player.max_stamina
	player.updateHud.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if player:
		value = player.current_stamina
