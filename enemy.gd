extends CharacterBody2D

enum State { PATROL, CHASE, ATTACK }

@export var patrol_speed := 110.0
@export var chase_speed := 145.0
@export var attack_cooldown := 1.0
@export var patrol_a := Vector2(420, 200)
@export var patrol_b := Vector2(732, 448)

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var visual: ColorRect = $Visual

var state: State = State.PATROL
var _patrol_target := patrol_a
var _target_ball: CharacterBody2D = null
var _cooldown_timer := 0.0
var _repath_timer := 0.0

func _ready():
	nav_agent.target_position = _patrol_target

func _physics_process(delta):
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	match state:
		State.PATROL:
			if nav_agent.is_navigation_finished():
				_patrol_target = patrol_b if _patrol_target == patrol_a else patrol_a
				nav_agent.target_position = _patrol_target
			_move_along_path(patrol_speed)

		State.CHASE:
			if _target_ball == null:
				_set_state(State.PATROL)
				return
			_repath_timer -= delta
			if _repath_timer <= 0.0:
				nav_agent.target_position = _target_ball.global_position
				_repath_timer = 0.15
			_move_along_path(chase_speed)

		State.ATTACK:
			velocity = Vector2.ZERO
			if _cooldown_timer <= 0.0:
				_set_state(State.CHASE if _target_ball != null else State.PATROL)

func _move_along_path(speed: float):
	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return
	var next_pos := nav_agent.get_next_path_position()
	velocity = (next_pos - global_position).normalized() * speed
	move_and_slide()

func _set_state(new_state: State):
	state = new_state
	if state == State.PATROL:
		visual.color = Color(0.753, 0.518, 0.988, 1)
		nav_agent.target_position = _patrol_target
	elif state == State.CHASE:
		visual.color = Color(0.957, 0.447, 0.714, 1)
		_repath_timer = 0.0
	elif state == State.ATTACK:
		visual.color = Color(1.0, 1.0, 1.0, 1)

func _on_detection_zone_body_entered(body):
	if body.name == "Ball":
		_target_ball = body
		if state == State.PATROL:
			_set_state(State.CHASE)

func _on_detection_zone_body_exited(body):
	if body == _target_ball:
		_target_ball = null
		if state == State.CHASE:
			_set_state(State.PATROL)

func _on_attack_zone_body_entered(body):
	if body.name == "Ball" and _cooldown_timer <= 0.0:
		var push_dir: Vector2 = (body.global_position - global_position).normalized()
		if push_dir == Vector2.ZERO:
			push_dir = Vector2.RIGHT
		body.velocity = push_dir * body.speed
		_cooldown_timer = attack_cooldown
		_set_state(State.ATTACK)
