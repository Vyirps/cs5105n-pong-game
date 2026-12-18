extends Node2D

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
	_setup_audio()
	_apply_accessibility()
	_build_level_tiles()
	_update_hud()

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
		# Gentle static bumpers at top and bottom midfield
		tile_map.set_cell(Vector2i(17, 4), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(18, 4), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(17, 16), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(18, 16), 0, TILE_BUMPER)
	else:
		# Tighter space: extra top/bottom walls in midfield
		for x in range(10, 26):
			tile_map.set_cell(Vector2i(x, 1), 0, TILE_BUMPER)
			tile_map.set_cell(Vector2i(x, 19), 0, TILE_BUMPER)
		# Midfield bumper blocks
		tile_map.set_cell(Vector2i(13, 6), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(22, 6), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(13, 14), 0, TILE_BUMPER)
		tile_map.set_cell(Vector2i(22, 14), 0, TILE_BUMPER)
		# Hazard pits (amber X-tiles)
		tile_map.set_cell(Vector2i(17, 3), 0, TILE_HAZARD)
		tile_map.set_cell(Vector2i(18, 17), 0, TILE_HAZARD)

func _physics_process(_delta):
	if level_complete or tile_map == null or ball == null:
		return
	var cell := tile_map.local_to_map(tile_map.to_local(ball.global_position))
	if tile_map.get_cell_atlas_coords(cell) == TILE_HAZARD:
		status_label.text = "Hazard! Ball Reset"
		ball.reset()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://main_menu.tscn")
		elif event.keycode == KEY_R:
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
	if p1_score >= target_score or p2_score >= target_score:
		level_complete = true
		ball.velocity = Vector2.ZERO
		_play_sfx(_sfx_level)
		if next_level_path != "":
			status_label.text = "Level %d Clear! Loading Level %d..." % [level_number, level_number + 1]
			await get_tree().create_timer(1.2).timeout
			get_tree().change_scene_to_file(next_level_path)
		else:
			var winner := "P1" if p1_score >= target_score else "P2"
			status_label.text = "%s Wins! R: Restart | Esc: Menu" % winner
	else:
		_play_sfx(_sfx_score)
		status_label.text = ""
		ball.reset()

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
		ball.hit_paddle.connect(func(): _play_sfx(_sfx_paddle))
		ball.hit_wall.connect(func(): _play_sfx(_sfx_wall))

func _play_sfx(stream: AudioStream):
	if _sfx_player and stream:
		_sfx_player.stream = stream
		_sfx_player.play()

func _apply_accessibility():
	var large: bool = Engine.get_meta("large_text", false)
	var sz := 28 if large else 18
	var col := Color(1, 1, 1, 1) if large else Color(0.886, 0.91, 0.941, 1)
	for lbl in [level_label, score_label, status_label]:
		if lbl:
			lbl.add_theme_font_size_override("font_size", sz)
			lbl.add_theme_color_override("font_color", col)
			lbl.add_theme_constant_override("outline_size", 4 if large else 2)
			lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

func _update_hud():
	if level_label:
		level_label.text = "Level %d  (First to %d)" % [level_number, target_score]
	if score_label:
		score_label.text = "%d  -  %d" % [p1_score, p2_score]
