extends Node2D
class_name TitleScreen

## Layar Judul Gothic: VALDORIA — AKAR KUTUKAN (Rise from Rags)

@onready var start_btn: Button = $UI/CenterBox/VBox/StartBtn
@onready var skip_btn: Button = $UI/CenterBox/VBox/QuickPlayBtn
@onready var ending_btn: Button = $UI/CenterBox/VBox/EndingBtn

var continue_btn: Button = null
var bgm_player: AudioStreamPlayer
var confirm_sfx: AudioStream = preload("res://assets/audio/sfx_dialogue_next.wav")

func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = preload("res://assets/audio/bgm_prologue_tragedy.wav")
	bgm_player.volume_db = -5.0
	add_child(bgm_player)
	bgm_player.finished.connect(func(): bgm_player.play())
	bgm_player.play()

	if StoryState.has_disk_save():
		var vbox := $UI/CenterBox/VBox
		continue_btn = Button.new()
		continue_btn.custom_minimum_size = Vector2(196, 26)
		continue_btn.text = "Lanjutkan Save Terakhir"
		continue_btn.add_theme_color_override("font_color", Color(0.62, 1.0, 0.72))
		vbox.add_child(continue_btn)
		vbox.move_child(continue_btn, start_btn.get_index())
		continue_btn.pressed.connect(func():
			if StoryState.load_from_disk():
				_go("res://scenes/main_game.tscn")
		)

	start_btn.pressed.connect(func():
		StoryState.reset_run()
		_go("res://scenes/prologue_cutscene.tscn")
	)
	skip_btn.pressed.connect(func():
		StoryState.reset_run()
		_go("res://scenes/main_game.tscn")
	)
	ending_btn.pressed.connect(func(): _go("res://scenes/ending_cutscene.tscn"))
	if continue_btn:
		continue_btn.grab_focus()
	else:
		start_btn.grab_focus()

func _go(scene_path: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = confirm_sfx
	add_child(p)
	p.play()
	get_tree().change_scene_to_file(scene_path)
