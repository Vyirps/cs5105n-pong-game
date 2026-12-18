extends Control

@onready var title_label: Label = $VBox/TitleLabel
@onready var start_btn: Button = $VBox/StartButton
@onready var quit_btn: Button = $VBox/QuitButton
@onready var access_toggle: CheckButton = $VBox/AccessToggle
@onready var music_player: AudioStreamPlayer = $MusicPlayer

func _ready():
	var large: bool = Engine.get_meta("large_text", false)
	access_toggle.button_pressed = large
	_apply_accessibility(large)
	music_player.finished.connect(func(): music_player.play())

func _on_start_button_pressed():
	get_tree().change_scene_to_file("res://node_2d.tscn")

func _on_quit_button_pressed():
	get_tree().quit()

func _on_access_toggle_toggled(toggled_on: bool):
	Engine.set_meta("large_text", toggled_on)
	_apply_accessibility(toggled_on)

func _apply_accessibility(large: bool):
	var sz := 28 if large else 18
	var title_sz := 56 if large else 40
	var col := Color(1, 1, 1, 1) if large else Color(0.886, 0.91, 0.941, 1)
	title_label.add_theme_font_size_override("font_size", title_sz)
	title_label.add_theme_color_override("font_color", col)
	for ctrl in [start_btn, quit_btn, access_toggle]:
		ctrl.add_theme_font_size_override("font_size", sz)
		ctrl.add_theme_color_override("font_color", col)
