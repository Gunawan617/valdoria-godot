extends Node2D
class_name TitleScreen

## Layar Judul Gothic: VALDORIA — AKAR KUTUKAN (Rise from Rags)

@onready var start_btn: Button = $UI/CenterBox/VBox/StartBtn
@onready var skip_btn: Button = $UI/CenterBox/VBox/QuickPlayBtn
@onready var ending_btn: Button = $UI/CenterBox/VBox/EndingBtn

var bgm_player: AudioStreamPlayer
var confirm_sfx: AudioStream = preload("res://assets/audio/sfx_dialogue_next.wav")

func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = preload("res://assets/audio/bgm_prologue_tragedy.wav")
	bgm_player.volume_db = -5.0
	add_child(bgm_player)
	bgm_player.finished.connect(func(): bgm_player.play())
	bgm_player.play()

	start_btn.pressed.connect(func():
		StoryState.reset_run()
		_go("res://scenes/prologue_cutscene.tscn")
	)
	skip_btn.pressed.connect(func():
		StoryState.reset_run()
		_go("res://scenes/main_game.tscn")
	)
	ending_btn.pressed.connect(func(): _go("res://scenes/ending_cutscene.tscn"))
	start_btn.grab_focus()

func _go(scene_path: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = confirm_sfx
	add_child(p)
	p.play()
	get_tree().change_scene_to_file(scene_path)
