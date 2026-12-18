extends Node2D

const SAVE_PATH := "user://save.cfg"

@export var level_number := 1
@export var target_score := 3
@export var next_level_path := "res://level_2.tscn"

@onready var ball = $Ball
@onready var tile_map: TileMapLayer = $TileMapLayer
@onready var score_label: Label = $HUD/ScoreLabel
@onready var level_label: Label = $HUD/LevelLabel
@onready var status_label: Label = $HUD/StatusLabel

var p1_score := 0
var p2_score := 0
var level_complete := false
var _ready_to_proceed := false
var _win_overlay: PanelContainer
var _proceed_btn: Button

var _camera: Camera2D
var _shake_amount := 0.0
var _sfx_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _sfx_paddle := preload("res://audio/sfx_paddle.wav")
var _sfx_wall := preload("res://audio/sfx_wall.wav")
var _sfx_score := preload("res://audio/sfx_score.wav")
var _sfx_level := preload("res://audio/sfx_level.wav")
var _music_loop := preload("res://audio/music_loop.wav")

const TILE_FLOOR := Vector2i(0, 0)
const TILE_BUMPER := Vector2i(1, 0)
const TILE_HAZARD := Vector2i(2, 0)
const TILE_START := Vector2i(3, 0)
const TILE_GOAL := Vector2i(4, 0)

func _ready():
	p1_score = 0
	p2_score = 0
	level_complete = false
	_load_if_continuing()
	_setup_vs_ai()
	_setup_camera()
	_setup_audio()
	_setup_touch_controls()
	_setup_table_lines()
	_setup_hud_style()
	_apply_accessibility()
	_build_level_tiles()
	_update_hud()

func _process(delta):
	if _camera and _shake_amount > 0.1:
		_camera.offset = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
		_shake_amount = lerpf(_shake_amount, 0.0, minf(1.0, delta * 18.0))
	elif _camera and _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO
		_shake_amount = 0.0

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not level_complete:
		_save_progress(level_number, p1_score, p2_score)

func _setup_vs_ai():
	var p2 := get_node_or_null("Paddle2")
	if p2 and Engine.get_meta("vs_ai", false):
		p2.is_ai = true
		p2.ai_speed_factor = 0.65 if level_number == 1 else (0.80 if level_number == 2 else 0.92)

func _setup_camera():
	_camera = Camera2D.new()
	_camera.position = Vector2(576, 324)
	add_child(_camera)

func _load_if_continuing():
	if not Engine.get_meta("load_saved", false):
		return
	Engine.set_meta("load_saved", false)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK and cfg.get_value("progress", "level", 1) == level_number:
		p1_score = cfg.get_value("progress", "p1_score", 0)
		p2_score = cfg.get_value("progress", "p2_score", 0)

func _save_progress(lvl: int, s1: int, s2: int):
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "level", lvl)
	cfg.set_value("progress", "p1_score", s1)
	cfg.set_value("progress", "p2_score", s2)
	cfg.set_value("progress", "vs_ai", Engine.get_meta("vs_ai", false))
	cfg.save(SAVE_PATH)

func _build_level_tiles():
	if tile_map == null:
		return
	tile_map.clear()
	for x in range(36):
		for y in range(21):
			tile_map.set_cell(Vector2i(x, y), 0, TILE_FLOOR)
	for y in range(21):
		tile_map.set_cell(Vector2i(0, y), 0, TILE_GOAL)
		tile_map.set_cell(Vector2i(35, y), 0, TILE_GOAL)
	tile_map.set_cell(Vector2i(17, 10), 0, TILE_START)
	tile_map.set_cell(Vector2i(18, 10), 0, TILE_START)

	if level_number == 1:
		tile_map.set_cell(Vector2i(17, 4), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(18, 4), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(17, 16), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(18, 16), 0, TILE_BUMPER)
	elif level_number == 2:
		for x in range(10, 26):
			tile_map.set_cell(Vector2i(x, 1), 0, TILE_BUMPER)
			tile_map.set_cell(Vector2i(x, 19), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(13, 6), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(22, 6), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(13, 14), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(22, 14), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(17, 3), 0, TILE_HAZARD)
		tile_map.set_cell(Vector2i(18, 17), 0, TILE_HAZARD)
	else:
		for x in range(8, 28):
			tile_map.set_cell(Vector2i(x, 1), 0, TILE_BUMPER)
			tile_map.set_cell(Vector2i(x, 19), 0, TILE_BUMPER)
		for pos in [Vector2i(12, 5), Vector2i(23, 5), Vector2i(12, 15), Vector2i(23, 15)]:
			tile_map.set_cell(pos, 0, TILE_BUMPER)
		for pos in [Vector2i(17, 3), Vector2i(18, 3), Vector2i(17, 17), Vector2i(18, 17)]:
			tile_map.set_cell(pos, 0, TILE_HAZARD)

func _physics_process(_delta):
	if level_complete or tile_map == null or ball == null:
		return
	var cell := tile_map.local_to_map(tile_map.to_local(ball.global_position))
	if tile_map.get_cell_atlas_coords(cell) == TILE_HAZARD:
		status_label.text = "Hazard! Ball Reset"
		ball.reset()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed:
		if _ready_to_proceed and event.keycode == KEY_SPACE:
			_on_proceed_pressed()
		elif event.keycode == KEY_ESCAPE:
			if not level_complete:
				_save_progress(level_number, p1_score, p2_score)
			get_tree().change_scene_to_file("res://main_menu.tscn")
		elif event.keycode == KEY_R:
			_save_progress(1, 0, 0)
			get_tree().change_scene_to_file("res://node_2d.tscn")

func _on_left_goal_body_entered(body):
	if level_complete or body != ball:
		return
	p2_score += 1
	_check_goal_or_reset()

func _on_right_goal_body_entered(body):
	if level_complete or body != ball:
		return
	p1_score += 1
	_check_goal_or_reset()

func _check_goal_or_reset():
	_update_hud()
	_pop_score_label()
	_shake(7.0)
	_hit_stop(0.04)
	if p1_score >= target_score or p2_score >= target_score:
		level_complete = true
		ball.velocity = Vector2.ZERO
		_play_sfx(_sfx_level)
		var winner_num := 1 if p1_score >= target_score else 2
		if next_level_path != "":
			_save_progress(level_number + 1, 0, 0)
			_show_win_screen("Player %d has won Level %d!" % [winner_num, level_number], "Press Space to Proceed")
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
			_show_win_screen("Player %d has won the game!" % winner_num, "Press Space to Exit to Menu")
	else:
		_save_progress(level_number, p1_score, p2_score)
		_play_sfx(_sfx_score)
		status_label.text = ""
		ball.reset()

func _show_win_screen(title_text: String, btn_text: String):
	_win_overlay = PanelContainer.new()
	_win_overlay.position = Vector2(356, 204)
	_win_overlay.size = Vector2(440, 240)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.135, 0.135, 0.94)
	style.border_color = Color(0.898, 0.753, 0.482, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(24)
	_win_overlay.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_win_overlay.add_child(vbox)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 26 if Engine.get_meta("large_text", false) else 22)
	vbox.add_child(lbl)

	_proceed_btn = Button.new()
	_proceed_btn.text = btn_text
	_proceed_btn.disabled = true
	_proceed_btn.pressed.connect(_on_proceed_pressed)
	vbox.add_child(_proceed_btn)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	vbox.add_child(bar)

	$HUD.add_child(_win_overlay)
	_spawn_confetti()
	var tw := create_tween()
	tw.tween_property(bar, "value", 100.0, 0.7)
	tw.finished.connect(func():
		_ready_to_proceed = true
		_proceed_btn.disabled = false
	)

func _spawn_confetti():
	var p := CPUParticles2D.new()
	p.position = Vector2(576, 260)
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 48
	p.lifetime = 1.6
	p.spread = 180.0
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 380.0
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 9.0
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.898, 0.753, 0.482), Color(0.92, 0.32, 0.35), Color(0.32, 0.58, 0.96), Color(0.337, 0.714, 0.761)])
	p.color_initial_ramp = grad
	$HUD.add_child(p)

func _on_proceed_pressed():
	if not _ready_to_proceed:
		return
	var target := next_level_path if next_level_path != "" else "res://main_menu.tscn"
	get_tree().change_scene_to_file(target)

func _shake(amount: float):
	_shake_amount = maxf(_shake_amount, amount)

func _hit_stop(duration: float):
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0

func _pop_score_label():
	if score_label == null:
		return
	score_label.pivot_offset = score_label.size / 2.0
	var tw := create_tween()
	tw.tween_property(score_label, "scale", Vector2(1.25, 1.25), 0.08).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(score_label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD)

func _setup_audio():
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = &"SFX"
	add_child(_sfx_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.stream = _music_loop
	_music_player.finished.connect(func(): _music_player.play())
	add_child(_music_player)
	_music_player.play()
	if ball:
		ball.hit_paddle.connect(func():
			_play_sfx(_sfx_paddle)
			_shake(4.0)
			_hit_stop(0.03)
		)
		ball.hit_wall.connect(func():
			_play_sfx(_sfx_wall)
			_shake(2.5)
		)

func _play_sfx(stream: AudioStream):
	if _sfx_player and stream:
		_sfx_player.stream = stream
		_sfx_player.play()

func _setup_touch_controls():
	if not DisplayServer.is_touchscreen_available():
		return
	var hud := $HUD
	var tex := preload("res://paddle_sprite.png")
	var specs := [
		["p1_up", Vector2(70, 480)],
		["p1_down", Vector2(70, 560)],
		["p2_up", Vector2(1042, 480)],
		["p2_down", Vector2(1042, 560)],
	]
	for s in specs:
		var btn := TouchScreenButton.new()
		btn.texture_normal = tex
		btn.scale = Vector2(2.0, 0.45)
		btn.modulate = Color(1, 1, 1, 0.35)
		btn.position = s[1]
		btn.action = s[0]
		hud.add_child(btn)

func _setup_table_lines():
	var lines := [
		[Vector2(24, 20), Vector2(1104, 6), Color(0.88, 0.92, 0.94, 0.35)],
		[Vector2(24, 622), Vector2(1104, 6), Color(0.88, 0.92, 0.94, 0.35)],
		[Vector2(24, 322), Vector2(1104, 4), Color(0.88, 0.92, 0.94, 0.18)],
		[Vector2(574, 20), Vector2(4, 608), Color(0.95, 0.97, 1.0, 0.3)],
	]
	for l in lines:
		var r := ColorRect.new()
		r.position = l[0]
		r.size = l[1]
		r.color = l[2]
		r.z_index = 0
		add_child(r)

func _setup_hud_style():
	var hud := $HUD
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.055, 0.135, 0.135, 0.9)
	pstyle.border_color = Color(0.898, 0.753, 0.482, 0.8)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(12)
	pstyle.set_content_margin_all(8)

	if level_label:
		var top_pill := PanelContainer.new()
		top_pill.position = Vector2(436, 8)
		top_pill.size = Vector2(280, 40)
		top_pill.add_theme_stylebox_override("panel", pstyle)
		hud.add_child(top_pill)
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.reparent(top_pill)

	if score_label:
		var bot_pill := PanelContainer.new()
		bot_pill.position = Vector2(496, 598)
		bot_pill.size = Vector2(160, 42)
		bot_pill.add_theme_stylebox_override("panel", pstyle)
		hud.add_child(bot_pill)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		score_label.reparent(bot_pill)

	var hint := Label.new()
	hint.text = "Esc: Menu | R: Restart"
	hint.position = Vector2(28, 16)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.7, 0.78, 0.88, 0.85))
	hud.add_child(hint)

func _apply_accessibility():
	var arcade_font := SystemFont.new()
	arcade_font.font_names = PackedStringArray(["Bahnschrift", "Consolas", "Segoe UI"])
	arcade_font.font_weight = 700
	var large: bool = Engine.get_meta("large_text", false)
	var sz := 28 if large else 20
	var col := Color(1, 1, 1, 1) if large else Color(0.886, 0.91, 0.941, 1)
	for lbl in [level_label, score_label, status_label]:
		if lbl:
			lbl.add_theme_font_override("font", arcade_font)
			lbl.add_theme_font_size_override("font_size", sz)
			lbl.add_theme_color_override("font_color", col)
			lbl.add_theme_constant_override("outline_size", 4 if large else 3)
			lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

func _update_hud():
	if level_label:
		level_label.text = "Level %d  (First to %d)" % [level_number, target_score]
	if score_label:
		score_label.text = "%d  -  %d" % [p1_score, p2_score]
