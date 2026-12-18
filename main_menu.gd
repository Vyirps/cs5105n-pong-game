extends Control

const SAVE_PATH := "user://save.cfg"

@onready var title_label: Label = $VBox/TitleLabel
@onready var continue_btn: Button = $VBox/ContinueButton
@onready var start_btn: Button = $VBox/StartButton
@onready var quit_btn: Button = $VBox/QuitButton
@onready var access_toggle: CheckButton = $VBox/AccessToggle
@onready var music_player: AudioStreamPlayer = $MusicPlayer

func _ready():
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)

	var cfg := ConfigFile.new()
	var has_save := cfg.load(SAVE_PATH) == OK
	continue_btn.disabled = not has_save

	var large: bool = Engine.get_meta("large_text", false)
	access_toggle.button_pressed = large
	_apply_accessibility(large)

	for btn in [continue_btn, start_btn, quit_btn]:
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
	var lvl: int = cfg.get_value("progress", "level", 1)
	var scene := "res://level_2.tscn" if lvl >= 2 else "res://node_2d.tscn"
	get_tree().change_scene_to_file(scene)

func _on_start_button_pressed():
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "level", 1)
	cfg.set_value("progress", "p1_score", 0)
	cfg.set_value("progress", "p2_score", 0)
	cfg.save(SAVE_PATH)
	Engine.set_meta("load_saved", false)
	get_tree().change_scene_to_file("res://node_2d.tscn")

func _on_quit_button_pressed():
	get_tree().quit()

func _on_access_toggle_toggled(toggled_on: bool):
	Engine.set_meta("large_text", toggled_on)
	_apply_accessibility(toggled_on)

func _apply_accessibility(large: bool):
	var sz := 26 if large else 18
	var title_sz := 56 if large else 42
	var col := Color(1, 1, 1, 1) if large else Color(0.886, 0.91, 0.941, 1)
	title_label.add_theme_font_size_override("font_size", title_sz)
	title_label.add_theme_color_override("font_color", col)
	for ctrl in [continue_btn, start_btn, quit_btn, access_toggle]:
		ctrl.add_theme_font_size_override("font_size", sz)
		ctrl.add_theme_color_override("font_color", col)
