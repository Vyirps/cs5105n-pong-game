extends StaticBody2D

@export var move_speed := 180.0
@export var min_y := 160.0
@export var max_y := 488.0

var _dir := 1.0

func _physics_process(delta):
	position.y += _dir * move_speed * delta
	if position.y >= max_y:
		position.y = max_y
		_dir = -1.0
	elif position.y <= min_y:
		position.y = min_y
		_dir = 1.0
