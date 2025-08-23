extends ProgressBar
@export var player : Player

func _ready() -> void:
	if player == null:
		push_error("ManaBar: arraste o nó Player para o campo 'player' no Inspector.")
		return
	step = 0
	min_value = 0
	max_value = player.max_mana
	player.updateHud.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if player:
		value = player.current_mana
