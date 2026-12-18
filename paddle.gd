extends CharacterBody2D

@export var speed := 500.0
@export var up_action := "p1_up"
@export var down_action := "p1_down"
@export var is_ai := false
@export var ai_speed_factor := 0.75

@onready var anim: AnimationPlayer = $AnimationPlayer

func _physics_process(_delta):
	var dir := 0.0
	if is_ai:
		var b := get_parent().get_node_or_null("Ball")
		if b:
			dir = clampf((b.global_position.y - global_position.y) / 28.0, -1.0, 1.0) * ai_speed_factor
	else:
		dir = Input.get_axis(up_action, down_action)
	velocity = Vector2(0, dir * speed)
	move_and_slide()
	position.y = clamp(position.y, 60, get_viewport_rect().size.y - 60)

	if anim:
		if dir != 0.0:
			if anim.current_animation != "swing":
				anim.play("swing")
		elif not anim.is_playing() or anim.current_animation != "swing":
			if anim.current_animation != "idle":
				anim.play("idle")
