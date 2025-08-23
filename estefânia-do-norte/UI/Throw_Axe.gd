extends Skill
class_name Throw_axe

func _init(target):
	cooldown = 1.0
	animation_name = "Warrior_Throw"
	texture = preload("res://Sprites/Skills/Arzael-ThrowAxe.png")

	super._init(target)
		
func cast_spell(target):
	super.cast_spell(target)
	target.start_throw()
	print("Castado")
	
