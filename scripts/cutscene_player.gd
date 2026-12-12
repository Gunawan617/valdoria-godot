extends Node2D
class_name CutscenePlayer

## Pemutar Mini-Scene Prolog & Ending bergaya Castlevania RPG
## Mendukung:
## - Ilustrasi CG full-screen 16:9 dengan transisi crossfade & kamera Ken Burns
## - Screen shake, flash dramatis, partikel atmosfer, & pause_before
## - Potret kosong (otomatis tersembunyi untuk Lira / Bu Senna)
## - Alur Ending Bercabang: ending_shared -> Pilihan (TANAM / BAKAR / MAKAN / rahasia PANEN)
##   + validasi potions_drunk (ending_plant_locked) & Easter Egg Cheat 1945!

@export_enum("prologue", "ending", "ending_shared") var cutscene_key: String = "prologue"
@export var bgm_path: String = "res://assets/audio/bgm_prologue_tragedy.wav"
@export var next_scene_path: String = "res://scenes/asset_showcase.tscn"

@onready var bg_rect: ColorRect = $BgRect
@onready var chapter_label: Label = $UI/ChapterLabel
@onready var prompt_label: Label = $UI/PromptLabel
@onready var speaker_label: Label = $UI/DialogMargin/Panel/HBox/VBox/SpeakerLabel
@onready var body_label: RichTextLabel = $UI/DialogMargin/Panel/HBox/VBox/BodyLabel
@onready var portrait_box: Control = $UI/DialogMargin/Panel/HBox/PortraitBox
@onready var portrait_sprite: Sprite2D = $UI/DialogMargin/Panel/HBox/PortraitBox/PortraitSprite
@onready var fade_rect: ColorRect = $UI/FadeRect
@onready var stages_root: Node2D = $Stages

const VIEWPORT_CENTER := Vector2(240.0, 135.0)
const BASE_CG_WIDTH := 480.0
const BASE_CG_HEIGHT := 270.0

var bgm_player: AudioStreamPlayer
var blip_player: AudioStreamPlayer
var confirm_player: AudioStreamPlayer

var cg_container: Node2D
var cg_prev: Sprite2D
var cg_curr: Sprite2D
var flash_rect: ColorRect
var particles: CPUParticles2D

var choice_panel: PanelContainer
var choice_vbox: VBoxContainer
var choice_active: bool = false
var plant_rejected_once: bool = false

var ken_burns_tween: Tween
var crossfade_tween: Tween
var flash_tween: Tween
var shake_time: float = 0.0
var shake_strength: float = 0.0

var lore_data: Dictionary = {}
var beats: Array = []
var beat_idx: int = 0
var char_progress: float = 0.0
var last_chars: int = 0
var typing_speed: float = 38.0
var pause_timer: float = 0.0
var is_transitioning: bool = false

# Phase untuk scene ending: "shared" -> "choice" -> "locked_return" atau "final"
var ending_phase: String = "single"

func _ready() -> void:
	_setup_audio()
	_setup_cg_layers()
	_setup_choice_ui()
	_load_cutscene_data()
	fade_rect.color = Color(0, 0, 0, 1)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.9)
	_show_beat(0)

func _setup_audio() -> void:
	bgm_player = AudioStreamPlayer.new()
	if ResourceLoader.exists(bgm_path):
		bgm_player.stream = load(bgm_path)
	bgm_player.volume_db = -4.0
	add_child(bgm_player)
	bgm_player.finished.connect(func(): bgm_player.play())
	if bgm_player.stream:
		bgm_player.play()

	blip_player = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/sfx_text_blip.wav"):
		blip_player.stream = load("res://assets/audio/sfx_text_blip.wav")
	blip_player.volume_db = -11.0
	add_child(blip_player)

	confirm_player = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/sfx_dialogue_next.wav"):
		confirm_player.stream = load("res://assets/audio/sfx_dialogue_next.wav")
	confirm_player.volume_db = -6.0
	add_child(confirm_player)

func _setup_cg_layers() -> void:
	cg_container = Node2D.new()
	cg_container.name = "CGLayer"
	cg_container.position = Vector2.ZERO
	add_child(cg_container)
	if bg_rect:
		move_child(cg_container, bg_rect.get_index())

	cg_prev = Sprite2D.new()
	cg_prev.name = "CGPrev"
	cg_prev.centered = true
	cg_prev.position = VIEWPORT_CENTER
	cg_prev.modulate = Color(1, 1, 1, 0)
	cg_container.add_child(cg_prev)

	cg_curr = Sprite2D.new()
	cg_curr.name = "CGCurr"
	cg_curr.centered = true
	cg_curr.position = VIEWPORT_CENTER
	cg_curr.modulate = Color(1, 1, 1, 0)
	cg_container.add_child(cg_curr)

	particles = CPUParticles2D.new()
	particles.name = "AtmosphereParticles"
	particles.position = Vector2(240.0, 120.0)
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(250.0, 120.0)
	particles.amount = 28
	particles.lifetime = 4.5
	particles.preprocess = 1.5
	particles.gravity = Vector2(4.0, -10.0)
	particles.initial_velocity_min = 4.0
	particles.initial_velocity_max = 14.0
	particles.scale_amount_min = 1.2
	particles.scale_amount_max = 2.8
	particles.color = Color(0.85, 0.85, 0.95, 0.55)
	particles.emitting = false
	cg_container.add_child(particles)

	var ui_layer := get_node_or_null("UI")
	if ui_layer:
		flash_rect = ColorRect.new()
		flash_rect.name = "FlashRect"
		flash_rect.offset_right = BASE_CG_WIDTH
		flash_rect.offset_bottom = BASE_CG_HEIGHT
		flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash_rect.color = Color(1, 1, 1, 0)
		ui_layer.add_child(flash_rect)
		if fade_rect:
			ui_layer.move_child(flash_rect, fade_rect.get_index())

func _setup_choice_ui() -> void:
	var ui_layer := get_node_or_null("UI")
	if not ui_layer:
		return
	choice_panel = PanelContainer.new()
	choice_panel.name = "EndingChoicePanel"
	choice_panel.position = Vector2(36.0, 34.0)
	choice_panel.size = Vector2(408.0, 126.0)
	choice_panel.visible = false

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.11, 0.92)
	style.border_color = Color(0.84, 0.70, 0.36, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	choice_panel.add_theme_stylebox_override("panel", style)

	choice_vbox = VBoxContainer.new()
	choice_vbox.add_theme_constant_override("separation", 5)
	choice_panel.add_child(choice_vbox)

	ui_layer.add_child(choice_panel)
	if fade_rect:
		ui_layer.move_child(choice_panel, fade_rect.get_index())

func _load_cutscene_data() -> void:
	var path := "res://data/world_lore_dialogues.json"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	lore_data = parsed
	var cutscenes: Dictionary = lore_data.get("cutscenes", {})
	if cutscene_key == "ending" or cutscene_key == "ending_shared":
		ending_phase = "shared"
		if cutscenes.has("ending_shared"):
			beats = cutscenes["ending_shared"].duplicate(true)
		elif cutscenes.has("ending"):
			ending_phase = "final"
			beats = cutscenes["ending"].duplicate(true)
	elif cutscenes.has(cutscene_key):
		ending_phase = "single"
		beats = cutscenes[cutscene_key].duplicate(true)

func _compute_cover_scale(tex: Texture2D) -> float:
	if tex == null:
		return 1.0
	var sz := tex.get_size()
	if sz.x <= 0.0 or sz.y <= 0.0:
		return 1.0
	return max(BASE_CG_WIDTH / sz.x, BASE_CG_HEIGHT / sz.y)

func _apply_cg_and_ken_burns(beat: Dictionary) -> bool:
	var cg_path: String = beat.get("cg", "")
	if cg_path == "" or not ResourceLoader.exists(cg_path):
		if cg_container:
			cg_container.visible = false
		return false

	var tex := load(cg_path) as Texture2D
	if tex == null:
		if cg_container:
			cg_container.visible = false
		return false

	cg_container.visible = true

	if cg_curr.texture != null:
		cg_prev.texture = cg_curr.texture
		cg_prev.position = cg_curr.position
		cg_prev.scale = cg_curr.scale
		cg_prev.modulate = Color(1, 1, 1, 1)
	else:
		cg_prev.modulate = Color(1, 1, 1, 0)

	cg_curr.texture = tex
	var base_scale := _compute_cover_scale(tex)
	var camera_mode: String = beat.get("camera", "zoom_in")

	var start_scale := base_scale * 1.04
	var end_scale := base_scale * 1.13
	var start_pos := VIEWPORT_CENTER
	var end_pos := VIEWPORT_CENTER

	match camera_mode:
		"zoom_in":
			start_scale = base_scale * 1.02
			end_scale = base_scale * 1.13
			start_pos = VIEWPORT_CENTER + Vector2(0.0, 4.0)
			end_pos = VIEWPORT_CENTER + Vector2(0.0, -4.0)
		"zoom_out":
			start_scale = base_scale * 1.14
			end_scale = base_scale * 1.03
			start_pos = VIEWPORT_CENTER + Vector2(0.0, -4.0)
			end_pos = VIEWPORT_CENTER + Vector2(0.0, 2.0)
		"pan_right":
			start_scale = base_scale * 1.10
			end_scale = base_scale * 1.12
			start_pos = VIEWPORT_CENTER + Vector2(18.0, 0.0)
			end_pos = VIEWPORT_CENTER + Vector2(-18.0, 0.0)
		"pan_left":
			start_scale = base_scale * 1.10
			end_scale = base_scale * 1.12
			start_pos = VIEWPORT_CENTER + Vector2(-18.0, 0.0)
			end_pos = VIEWPORT_CENTER + Vector2(18.0, 0.0)
		"tilt_up":
			start_scale = base_scale * 1.11
			end_scale = base_scale * 1.14
			start_pos = VIEWPORT_CENTER + Vector2(0.0, -10.0)
			end_pos = VIEWPORT_CENTER + Vector2(0.0, 10.0)
		"tilt_down":
			start_scale = base_scale * 1.11
			end_scale = base_scale * 1.14
			start_pos = VIEWPORT_CENTER + Vector2(0.0, 10.0)
			end_pos = VIEWPORT_CENTER + Vector2(0.0, -10.0)

	cg_curr.position = start_pos
	cg_curr.scale = Vector2(start_scale, start_scale)

	if crossfade_tween and crossfade_tween.is_valid():
		crossfade_tween.kill()
	cg_curr.modulate = Color(1, 1, 1, 0.0)
	crossfade_tween = create_tween().set_parallel(true)
	crossfade_tween.tween_property(cg_curr, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	crossfade_tween.tween_property(cg_prev, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	if ken_burns_tween and ken_burns_tween.is_valid():
		ken_burns_tween.kill()
	ken_burns_tween = create_tween().set_parallel(true)
	ken_burns_tween.tween_property(cg_curr, "scale", Vector2(end_scale, end_scale), 9.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ken_burns_tween.tween_property(cg_curr, "position", end_pos, 9.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	return true

func _apply_particles(mode: String) -> void:
	if particles == null:
		return
	match mode:
		"spores":
			particles.emitting = true
			particles.amount = 34
			particles.gravity = Vector2(6.0, -8.0)
			particles.color = Color(0.42, 0.95, 0.45, 0.65)
		"embers":
			particles.emitting = true
			particles.amount = 42
			particles.gravity = Vector2(8.0, -24.0)
			particles.color = Color(1.0, 0.48, 0.18, 0.78)
		"holy":
			particles.emitting = true
			particles.amount = 36
			particles.gravity = Vector2(0.0, -16.0)
			particles.color = Color(0.75, 0.92, 1.0, 0.75)
		"dawn":
			particles.emitting = true
			particles.amount = 32
			particles.gravity = Vector2(10.0, -6.0)
			particles.color = Color(1.0, 0.86, 0.48, 0.72)
		"dust":
			particles.emitting = true
			particles.amount = 22
			particles.gravity = Vector2(-5.0, -4.0)
			particles.color = Color(0.85, 0.80, 0.92, 0.42)
		_:
			particles.emitting = false

func _trigger_flash(flash_arr: Array) -> void:
	if flash_rect == null or flash_arr.size() < 4:
		return
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
	flash_rect.color = Color(float(flash_arr[0]), float(flash_arr[1]), float(flash_arr[2]), float(flash_arr[3]))
	flash_tween = create_tween()
	flash_tween.tween_property(flash_rect, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_portrait(p_key: String) -> void:
	if p_key != "" and portrait_sprite and lore_data.has("portraits") and lore_data["portraits"].has(p_key):
		var c: Array = lore_data["portraits"][p_key]
		portrait_sprite.frame_coords = Vector2i(int(c[0]), int(c[1]))
		if portrait_box:
			portrait_box.visible = true
	else:
		if portrait_box:
			portrait_box.visible = false

func _show_beat(index: int) -> void:
	if index >= beats.size():
		_on_beats_completed()
		return
	beat_idx = index
	var beat: Dictionary = beats[beat_idx]
	chapter_label.text = beat.get("chapter", "")
	speaker_label.text = beat.get("speaker", "")
	body_label.text = beat.get("text", "")
	body_label.visible_characters = 0
	char_progress = 0.0
	last_chars = 0
	pause_timer = float(beat.get("pause_before", 0.0))

	var has_cg := _apply_cg_and_ken_burns(beat)

	var tint_arr: Array = beat.get("bg_tint", [0.09, 0.06, 0.14])
	var tint_alpha := 0.12 if has_cg else 0.42
	var target_col := Color(float(tint_arr[0]), float(tint_arr[1]), float(tint_arr[2]), tint_alpha)
	var tw := create_tween()
	tw.tween_property(bg_rect, "color", target_col, 0.65)

	_apply_particles(beat.get("particles", "dust" if has_cg else ""))
	if beat.get("shake", false):
		shake_time = 0.55
		shake_strength = 4.5
	if beat.has("flash") and typeof(beat["flash"]) == TYPE_ARRAY:
		_trigger_flash(beat["flash"])

	_set_portrait(String(beat.get("portrait", "")))

	var active_stage: String = beat.get("stage", "")
	if stages_root:
		stages_root.visible = not has_cg
		if not has_cg:
			for child in stages_root.get_children():
				child.visible = (child.name == active_stage)

func _on_beats_completed() -> void:
	if ending_phase == "shared" or ending_phase == "locked_return":
		_show_ending_choices()
	else:
		_finish_cutscene()

func _show_ending_choices() -> void:
	var ec: Dictionary = lore_data.get("dialogues", {}).get("ending_choice", {})
	var ec_lines: Array = ec.get("lines", [])
	if not ec_lines.is_empty():
		var first_line: Dictionary = ec_lines[0]
		chapter_label.text = "PILIHAN AKHIR — LIONTIN RATU"
		speaker_label.text = String(first_line.get("speaker", "Arwah Ratu Valdoria"))
		body_label.text = String(first_line.get("text", "Pilih."))
		body_label.visible_characters = body_label.text.length()
		_set_portrait(String(first_line.get("portrait", "queen_spirit")))

	for child in choice_vbox.get_children():
		child.queue_free()

	var stat_lbl := Label.new()
	stat_lbl.text = "Ramuan diminum: %d   |   Catatan nama terkumpul: %d/%d" % [
		StoryState.potions_drunk, StoryState.get_notes_count(), StoryState.lore_note_total
	]
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_lbl.add_theme_font_size_override("font_size", 8)
	stat_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	choice_vbox.add_child(stat_lbl)

	var choices: Array = ec.get("choices", [])
	var first_btn: Button = null
	for ch in choices:
		var cid: String = String(ch.get("id", ""))
		var is_hidden: bool = bool(ch.get("hidden", false))
		if is_hidden and not StoryState.can_choose_panen():
			continue

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 9)

		if cid == "plant" and plant_rejected_once:
			btn.text = "[TERKUNCI] " + String(ch.get("label", "TANAM"))
			btn.disabled = true
		else:
			btn.text = String(ch.get("label", cid.to_upper()))

		if cid == "panen":
			btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))

		btn.pressed.connect(func(): _on_ending_choice_selected(ch))
		choice_vbox.add_child(btn)
		if first_btn == null and not btn.disabled:
			first_btn = btn

	choice_active = true
	choice_panel.visible = true
	prompt_label.text = "[Panah / Klik] Pilih Takdir"
	if first_btn:
		first_btn.call_deferred("grab_focus")

func _on_ending_choice_selected(ch: Dictionary) -> void:
	if confirm_player and confirm_player.stream:
		confirm_player.play()
	choice_active = false
	choice_panel.visible = false

	var cid: String = String(ch.get("id", ""))
	var cutscenes: Dictionary = lore_data.get("cutscenes", {})

	if cid == "plant" and not StoryState.can_choose_plant():
		plant_rejected_once = true
		ending_phase = "locked_return"
		var locked_key: String = String(ch.get("locked_cutscene", "ending_plant_locked"))
		beats = cutscenes.get(locked_key, []).duplicate(true)
		_show_beat(0)
		return

	ending_phase = "final"
	var target_key: String = String(ch.get("cutscene", "ending_burn"))
	_swap_bgm("res://assets/audio/bgm_ending_harvest.wav" if cid in ["plant", "panen"] else "res://assets/audio/bgm_ending_sad.wav")
	beats = cutscenes.get(target_key, []).duplicate(true)

	# Choice-driven epilogue beats (spared Warden, rescued neighbour, purged potions, Aldric's fate)
	for fe in lore_data.get("flag_epilogues", []):
		if StoryState.has_flag(String(fe.get("flag", ""))) and cid in fe.get("endings", []):
			beats.insert(maxi(0, beats.size() - 1), fe["beat"].duplicate(true))

	# Jika pemain memakai Cheat 1945, tambahkan epilog rahasia yang menyadarinya
	if StoryState.cheat_1945_used:
		var cheat_lines: Array = lore_data.get("dialogues", {}).get("ending_cheat_1945", [])
		for cl in cheat_lines:
			beats.append({
				"chapter": "CATATAN TAK TERDUGA",
				"speaker": cl.get("speaker", "Kael"),
				"portrait": cl.get("portrait", "kael_tier3"),
				"cg": "res://assets/cutscenes/ending_05_epilogue_castle_fall.png",
				"camera": "zoom_in",
				"particles": "dust",
				"bg_tint": [0.08, 0.08, 0.14],
				"text": cl.get("text", "")
			})

	_show_beat(0)

func _process(delta: float) -> void:
	if shake_time > 0.0 and cg_container:
		shake_time = max(0.0, shake_time - delta)
		var mag := shake_strength * (shake_time / 0.55)
		cg_container.position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	elif cg_container and cg_container.position != Vector2.ZERO:
		cg_container.position = Vector2.ZERO

	if is_transitioning or choice_active or beats.is_empty():
		return

	if pause_timer > 0.0:
		pause_timer -= delta
		prompt_label.text = "..."
		return

	if body_label.visible_characters < body_label.text.length():
		char_progress += delta * typing_speed
		var new_c := int(char_progress)
		body_label.visible_characters = new_c
		if new_c > last_chars and (new_c % 3 == 0):
			if blip_player and blip_player.stream:
				blip_player.pitch_scale = randf_range(0.90, 1.08)
				blip_player.play()
		last_chars = new_c
		prompt_label.text = "[Space / J] Percepat"
	else:
		prompt_label.text = "[Space / J] Lanjut >>"

	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack"):
		if body_label.visible_characters < body_label.text.length():
			body_label.visible_characters = body_label.text.length()
		else:
			if confirm_player and confirm_player.stream:
				confirm_player.play()
			_show_beat(beat_idx + 1)

func _swap_bgm(path: String) -> void:
	if bgm_player and ResourceLoader.exists(path):
		bgm_player.stream = load(path)
		bgm_player.play()

func _finish_cutscene() -> void:
	is_transitioning = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.9)
	tw.tween_callback(func():
		if next_scene_path != "" and ResourceLoader.exists(next_scene_path):
			get_tree().change_scene_to_file(next_scene_path)
	)
