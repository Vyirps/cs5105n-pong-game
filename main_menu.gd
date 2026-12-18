extends Control

const SAVE_PATH := "user://save.cfg"

@onready var continue_btn: Button = $Card/VBox/ContinueButton
@onready var start_btn: Button = $Card/VBox/StartButton
@onready var vs_ai_btn: Button = $Card/VBox/VsAIButton
@onready var quit_btn: Button = $Card/VBox/QuitButton
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var left_paddle: TextureRect = $DecorLeftPaddle
@onready var right_paddle: TextureRect = $DecorRightPaddle
@onready var decor_ball: TextureRect = $DecorBall

var _ball_vel := Vector2(360, 240)
var _left_dir := 1.0
var _right_dir := -1.0

func _process(delta):
	decor_ball.position += _ball_vel * delta
	if decor_ball.position.y <= 26 or decor_ball.position.y >= 598:
		_ball_vel.y *= -1
	if decor_ball.position.x <= 72 and decor_ball.position.x >= 50 and abs(decor_ball.position.y - (left_paddle.position.y + 60)) < 75:
		_ball_vel.x = abs(_ball_vel.x)
	elif decor_ball.position.x >= 1056 and decor_ball.position.x <= 1082 and abs(decor_ball.position.y - (right_paddle.position.y + 60)) < 75:
		_ball_vel.x = -abs(_ball_vel.x)
	elif decor_ball.position.x < -30 or decor_ball.position.x > 1160:
		decor_ball.position = Vector2(565, 313)
		_ball_vel.x = 360 if randi() % 2 == 0 else -360

	if _ball_vel.x < 0:
		left_paddle.position.y = clampf(move_toward(left_paddle.position.y, decor_ball.position.y - 60, 260.0 * delta), 32, 490)
	else:
		left_paddle.position.y += _left_dir * 160.0 * delta
		if left_paddle.position.y <= 32 or left_paddle.position.y >= 490:
			_left_dir *= -1.0
			left_paddle.position.y = clampf(left_paddle.position.y, 32, 490)

	if _ball_vel.x > 0:
		right_paddle.position.y = clampf(move_toward(right_paddle.position.y, decor_ball.position.y - 60, 260.0 * delta), 32, 490)
	else:
		right_paddle.position.y += _right_dir * 190.0 * delta
		if right_paddle.position.y <= 32 or right_paddle.position.y >= 490:
			_right_dir *= -1.0
			right_paddle.position.y = clampf(right_paddle.position.y, 32, 490)

func _ready():
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)

	var arcade_font := SystemFont.new()
	arcade_font.font_names = PackedStringArray(["Bahnschrift", "Consolas", "Segoe UI"])
	arcade_font.font_weight = 700
	for node in [$Card/VBox/TitleLabel, $Card/VBox/SubtitleLabel, continue_btn, start_btn, quit_btn, $Card/VBox/ControlsHint, $CreditLabel]:
		node.add_theme_font_override("font", arcade_font)
	$Card/VBox/TitleLabel.add_theme_constant_override("outline_size", 6)
	$Card/VBox/TitleLabel.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.12, 1))
	$Card/VBox/TitleLabel.add_theme_constant_override("shadow_offset_x", 3)
	$Card/VBox/TitleLabel.add_theme_constant_override("shadow_offset_y", 4)
	$Card/VBox/TitleLabel.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))

	var cfg := ConfigFile.new()
	continue_btn.disabled = cfg.load(SAVE_PATH) != OK

	for btn in [continue_btn, start_btn, vs_ai_btn, quit_btn]:
		btn.pivot_offset = btn.size / 2.0
		btn.mouse_entered.connect(func(): _tween_btn(btn, Vector2(1.06, 1.06)))
		btn.mouse_exited.connect(func(): _tween_btn(btn, Vector2.ONE))

	music_player.finished.connect(func(): music_player.play())

func _tween_btn(btn: Button, target: Vector2):
	if btn.disabled:
		return
	btn.pivot_offset = btn.size / 2.0
	create_tween().tween_property(btn, "scale", target, 0.1).set_trans(Tween.TRANS_QUAD)

func _on_continue_button_pressed():
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	Engine.set_meta("load_saved", true)
	Engine.set_meta("vs_ai", cfg.get_value("progress", "vs_ai", false))
	var lvl: int = cfg.get_value("progress", "level", 1)
	var scene := "res://node_2d.tscn"
	if lvl == 2:
		scene = "res://level_2.tscn"
	elif lvl >= 3:
		scene = "res://level_3.tscn"
	get_tree().change_scene_to_file(scene)

func _on_start_button_pressed():
	_start_new_game(false)

func _on_vs_ai_button_pressed():
	_start_new_game(true)

func _start_new_game(vs_ai: bool):
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "level", 1)
	cfg.set_value("progress", "p1_score", 0)
	cfg.set_value("progress", "p2_score", 0)
	cfg.set_value("progress", "vs_ai", vs_ai)
	cfg.save(SAVE_PATH)
	Engine.set_meta("load_saved", false)
	Engine.set_meta("vs_ai", vs_ai)
	get_tree().change_scene_to_file("res://node_2d.tscn")

func _on_quit_button_pressed():
	get_tree().quit()
