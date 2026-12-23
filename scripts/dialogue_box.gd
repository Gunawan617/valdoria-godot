extends CanvasLayer
class_name GothicDialogueBox

## Sistem Dialog RPG bergaya Castlevania: Symphony of the Night
## Mendukung potret 4x3 (otomatis tersembunyi jika portrait kosong),
## custom lines (catatan lore / penduduk desa), serta overlay CG Kilas Balik Ingatan Liontin!

signal dialogue_finished(dialogue_id: String)

@export var dialogue_json_path: String = "res://data/world_lore_dialogues.json"
@export var portrait_texture: Texture2D

@onready var panel: PanelContainer = $MarginContainer/PanelContainer
@onready var portrait_holder: Control = $MarginContainer/PanelContainer/HBox/PortraitHolder
@onready var portrait_sprite: Sprite2D = $MarginContainer/PanelContainer/HBox/PortraitHolder/PortraitSprite
@onready var speaker_label: Label = $MarginContainer/PanelContainer/HBox/VBox/SpeakerLabel
@onready var body_label: RichTextLabel = $MarginContainer/PanelContainer/HBox/VBox/BodyLabel

var blip_player: AudioStreamPlayer
var confirm_player: AudioStreamPlayer
var data: Dictionary = {}
var current_id: String = ""
var lines: Array = []
var line_index: int = 0
var is_active: bool = false
var char_progress: float = 0.0
var last_visible_chars: int = 0
var typing_speed: float = 42.0

# Overlay kilas balik CG (untuk memory_after_warden, memory_after_vespera, memory_after_morvane)
var flashback_root: Control
var flashback_bg: ColorRect
var flashback_cg: TextureRect
var flashback_chapter: Label
var flashback_flash: ColorRect
var is_flashback: bool = false
var choice_box: VBoxContainer
var choosing: bool = false

func _ready() -> void:
	_load_lore_data()
	_setup_audio()
	_setup_flashback_overlay()
	choice_box = VBoxContainer.new()
	choice_box.visible = false
	$MarginContainer/PanelContainer/HBox/VBox.add_child(choice_box)
	visible = false

func _setup_audio() -> void:
	blip_player = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/sfx_text_blip.wav"):
		blip_player.stream = load("res://assets/audio/sfx_text_blip.wav")
	blip_player.volume_db = -10.0
	add_child(blip_player)

	confirm_player = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/sfx_dialogue_next.wav"):
		confirm_player.stream = load("res://assets/audio/sfx_dialogue_next.wav")
	confirm_player.volume_db = -6.0
	add_child(confirm_player)

func _setup_flashback_overlay() -> void:
	flashback_root = Control.new()
	flashback_root.name = "FlashbackOverlay"
	flashback_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	flashback_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flashback_root.visible = false
	add_child(flashback_root)
	move_child(flashback_root, 0)

	flashback_bg = ColorRect.new()
	flashback_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	flashback_bg.color = Color(0.03, 0.02, 0.06, 0.92)
	flashback_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flashback_root.add_child(flashback_bg)

	flashback_cg = TextureRect.new()
	flashback_cg.set_anchors_preset(Control.PRESET_FULL_RECT)
	flashback_cg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flashback_cg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	flashback_cg.modulate = Color(1, 1, 1, 0.88)
	flashback_cg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flashback_root.add_child(flashback_cg)

	flashback_chapter = Label.new()
	flashback_chapter.position = Vector2(14, 10)
	flashback_chapter.size = Vector2(452, 22)
	flashback_chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flashback_chapter.add_theme_font_size_override("font_size", 11)
	flashback_chapter.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
	flashback_chapter.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	flashback_chapter.add_theme_constant_override("shadow_offset_x", 1)
	flashback_chapter.add_theme_constant_override("shadow_offset_y", 1)
	flashback_root.add_child(flashback_chapter)

	flashback_flash = ColorRect.new()
	flashback_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flashback_flash.color = Color(1, 1, 1, 0)
	flashback_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flashback_root.add_child(flashback_flash)

func _load_lore_data() -> void:
	if not FileAccess.file_exists(dialogue_json_path):
		return
	var text := FileAccess.get_file_as_string(dialogue_json_path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed

func start_dialogue(dialogue_id: String) -> void:
	if not data.has("dialogues") or not data["dialogues"].has(dialogue_id):
		return
	var entry = data["dialogues"][dialogue_id]
	var dlg_lines: Array = []
	if typeof(entry) == TYPE_ARRAY:
		dlg_lines = entry
	elif typeof(entry) == TYPE_DICTIONARY and entry.has("lines"):
		dlg_lines = entry["lines"]
	else:
		return
	is_flashback = false
	if flashback_root:
		flashback_root.visible = false
	current_id = dialogue_id
	lines = dlg_lines
	line_index = 0
	is_active = true
	visible = true
	_show_current_line()

func start_custom_lines(custom_id: String, custom_lines: Array) -> void:
	if custom_lines.is_empty():
		return
	is_flashback = false
	if flashback_root:
		flashback_root.visible = false
	current_id = custom_id
	lines = custom_lines
	line_index = 0
	is_active = true
	visible = true
	_show_current_line()

func start_memory_flashback(cutscene_key: String) -> void:
	if not data.has("cutscenes") or not data["cutscenes"].has(cutscene_key):
		return
	var beats: Array = data["cutscenes"][cutscene_key]
	if beats.is_empty():
		return
	is_flashback = true
	current_id = cutscene_key
	lines = beats
	line_index = 0
	is_active = true
	visible = true
	if flashback_root:
		flashback_root.visible = true
		flashback_root.modulate.a = 0.0
		create_tween().tween_property(flashback_root, "modulate:a", 1.0, 0.4)
	_show_current_line()

func _show_current_line() -> void:
	if line_index >= lines.size():
		close_dialogue()
		return
	var entry: Dictionary = lines[line_index]
	_clear_choices()
	speaker_label.text = entry.get("speaker", "???")
	var raw_text: String = String(entry.get("text", ""))
	raw_text = raw_text.replace("{potions_drunk}", str(StoryState.potions_drunk))
	body_label.text = raw_text
	body_label.visible_characters = 0
	char_progress = 0.0
	last_visible_chars = 0

	var p_key: String = String(entry.get("portrait", ""))
	if p_key != "" and portrait_sprite and data.has("portraits") and data["portraits"].has(p_key):
		var coords: Array = data["portraits"][p_key]
		portrait_sprite.frame_coords = Vector2i(int(coords[0]), int(coords[1]))
		if portrait_holder:
			portrait_holder.visible = true
	else:
		if portrait_holder:
			portrait_holder.visible = false

	if is_flashback and flashback_root:
		flashback_chapter.text = String(entry.get("chapter", ""))
		var cg_path: String = String(entry.get("cg", ""))
		if cg_path != "" and ResourceLoader.exists(cg_path):
			flashback_cg.texture = load(cg_path) as Texture2D
			flashback_cg.visible = true
		else:
			flashback_cg.visible = false
		if entry.has("flash") and typeof(entry["flash"]) == TYPE_ARRAY and entry["flash"].size() >= 4:
			var f: Array = entry["flash"]
			flashback_flash.color = Color(float(f[0]), float(f[1]), float(f[2]), float(f[3]))
			create_tween().tween_property(flashback_flash, "color:a", 0.0, 0.7)

func _clear_choices() -> void:
	choosing = false
	if choice_box:
		for c in choice_box.get_children():
			c.queue_free()
		choice_box.visible = false

func _show_choices(choices: Array) -> void:
	choosing = true
	choice_box.visible = true
	var first: Button = null
	for ch in choices:
		var b := Button.new()
		b.text = String(ch.get("label", "..."))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 9)
		b.pressed.connect(func(): _pick_choice(ch))
		choice_box.add_child(b)
		if first == null:
			first = b
	if first:
		first.call_deferred("grab_focus")

func _pick_choice(ch: Dictionary) -> void:
	var player := get_tree().get_first_node_in_group("player")
	StoryState.apply_choice(ch, player)
	_clear_choices()
	var resp: Array = ch.get("response", [])
	if resp.is_empty():
		close_dialogue()
	else:
		lines = resp
		line_index = 0
		_show_current_line()

func _process(delta: float) -> void:
	if not is_active:
		return
	if choosing:
		return
	if body_label.visible_characters < body_label.text.length():
		char_progress += delta * typing_speed
		var new_chars := int(char_progress)
		body_label.visible_characters = new_chars
		if new_chars > last_visible_chars and (new_chars % 3 == 0):
			if blip_player and blip_player.stream:
				blip_player.pitch_scale = randf_range(0.92, 1.08)
				blip_player.play()
		last_visible_chars = new_chars

	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump"):
		if body_label.visible_characters < body_label.text.length():
			body_label.visible_characters = body_label.text.length()
		else:
			var cur: Dictionary = lines[line_index]
			if cur.has("choices"):
				_show_choices(cur["choices"])
				return
			if confirm_player and confirm_player.stream:
				confirm_player.play()
			line_index += 1
			_show_current_line()

func close_dialogue() -> void:
	is_active = false
	is_flashback = false
	if flashback_root:
		flashback_root.visible = false
	visible = false
	emit_signal("dialogue_finished", current_id)
