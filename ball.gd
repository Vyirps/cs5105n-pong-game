extends CharacterBody2D

signal hit_paddle
signal hit_wall

@export var start_speed := 400.0
@export var speed_up := 1.05
var speed := 400.0

func _ready():
	reset()

func reset():
	position = get_viewport_rect().size / 2
	speed = start_speed
	var dir := Vector2.RIGHT.rotated(randf_range(-PI / 4, PI / 4))
	if randi() % 2 == 0:
		dir.x *= -1
	velocity = dir * speed

func _physics_process(delta):
	var collision := move_and_collide(velocity * delta)
	if collision:
		velocity = velocity.bounce(collision.get_normal())
		if collision.get_collider() is CharacterBody2D:
			speed *= speed_up
			velocity = velocity.normalized() * speed
			hit_paddle.emit()
		else:
			hit_wall.emit()
