extends Area2D
class_name StoryProp

## Prop cerita, Kepompong Akar (cocoon_act1..4), Patung Dayang Membatu, & Penduduk Desa Lokal
## Menggunakan spritesheet 4x4: res://assets/sprites/villagers_and_cocoons_spritesheet.png

var prop_kind: String = "COCOON" # COCOON, STATUE, PENDANT_SHRINE, VILLAGER
var villager_kind: String = "PANICKED" # DORIN, SENNA, PANICKED, LIRA, CHILD_LANTERN, WOUNDED
var cocoon_stage: int = 0
var dialogue_id: String = ""
var custom_speaker: String = ""
var custom_line: String = ""
var prompt_text: String = ""

var sprite: Sprite2D
var prompt_label: Label
var anim_timer: float = 0.0
var base_pos: Vector2 = Vector2.ZERO
var fleeing: bool = false
var flee_speed: float = 95.0
var flee_row: int = 0
var tex_fleeing: Texture2D = preload("res://assets/sprites/fleeing_villagers_spritesheet.png")

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1

	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/sprites/villagers_and_cocoons_spritesheet.png")
	sprite.hframes = 4
	sprite.vframes = 4

	var interactive := (dialogue_id != "" or custom_line != "")
	match prop_kind:
		"COCOON":
			sprite.frame_coords = Vector2i(clampi(cocoon_stage, 0, 3), 2)
			sprite.position = Vector2(0, -26)
			sprite.scale = Vector2(0.24, 0.24)
		"STATUE":
			sprite.frame_coords = Vector2i(2, 3)
			sprite.position = Vector2(0, -26)
			sprite.scale = Vector2(0.22, 0.22)
			z_index = -1
		"PENDANT_SHRINE":
			sprite.frame_coords = Vector2i(1, 3)
			sprite.position = Vector2(0, -20)
			sprite.scale = Vector2(0.18, 0.18)
		"SIGN", "LABEL_SHELF", "DEBRIS":
			sprite.frame_coords = Vector2i(0, 3)
			sprite.position = Vector2(0, -18)
			sprite.scale = Vector2(0.18, 0.18)
			if prop_kind == "DEBRIS":
				sprite.modulate = Color(0.5, 0.45, 0.4)
		"VAT_RED", "VAT_GREEN", "VAT_BLUE":
			sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
			sprite.hframes = 6
			sprite.vframes = 3
			sprite.frame_coords = Vector2i(4, 2)
			sprite.position = Vector2(0, -20)
			sprite.scale = Vector2(0.24, 0.24)
			sprite.modulate = Color(1.0, 0.35, 0.35) if prop_kind == "VAT_RED" else (Color(0.4, 1.0, 0.5) if prop_kind == "VAT_GREEN" else Color(0.45, 0.65, 1.0))
		"VILLAGER":
			if villager_kind == "PANICKED" and dialogue_id == "":
				flee_row = 1 if (int(position.x / 24.0) % 2 == 1) else 0
				flee_speed = randf_range(96.0, 118.0)
				sprite.texture = tex_fleeing
				sprite.hframes = 4
				sprite.vframes = 2
				sprite.frame_coords = Vector2i(0, flee_row)
				sprite.scale = Vector2(0.18, 0.18)
				sprite.position = Vector2(0, -21)
				fleeing = true
			else:
				sprite.position = Vector2(0, -24)
				sprite.scale = Vector2(0.21, 0.21)
				match villager_kind:
					"DORIN": sprite.frame_coords = Vector2i(0, 0)
					"SENNA": sprite.frame_coords = Vector2i(2, 0)
					"PANICKED": sprite.frame_coords = Vector2i(3, 0)
					"LIRA": sprite.frame_coords = Vector2i(0, 1)
					"CHILD_LANTERN": sprite.frame_coords = Vector2i(2, 1)
					"WOUNDED": sprite.frame_coords = Vector2i(3, 1)
					_: sprite.frame_coords = Vector2i(3, 0)
	base_pos = sprite.position
	add_child(sprite)

	if interactive:
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(36, 48)
		col.position = Vector2(0, -24)
		col.shape = shape
		add_child(col)

		prompt_label = Label.new()
		prompt_label.text = prompt_text if prompt_text != "" else "[E] Periksa"
		prompt_label.position = Vector2(-46, -64)
		prompt_label.add_theme_font_size_override("font_size", 8)
		prompt_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.65))
		prompt_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		prompt_label.visible = false
		add_child(prompt_label)

		body_entered.connect(func(b):
			if b is HeroPlayer and prompt_label:
				prompt_label.visible = true
		)
		body_exited.connect(func(b):
			if b is HeroPlayer and prompt_label:
				prompt_label.visible = false
		)

func _process(delta: float) -> void:
	anim_timer += delta
	if not sprite:
		return
	match prop_kind:
		"COCOON":
			var pulse := 1.0 + sin(anim_timer * (2.5 + cocoon_stage * 0.7)) * 0.04
			sprite.scale = Vector2(0.24 * pulse, 0.24 * pulse)
			var glow := 0.95 + sin(anim_timer * 3.0) * 0.12
			sprite.modulate = Color(glow, glow + 0.08, glow, 1.0)
		"PENDANT_SHRINE":
			sprite.position.y = base_pos.y + sin(anim_timer * 3.0) * 4.0
			var p_glow := 1.0 + sin(anim_timer * 4.5) * 0.18
			sprite.modulate = Color(p_glow, p_glow * 1.1, p_glow, 1.0)
		"VILLAGER":
			if villager_kind == "PANICKED":
				# Regular panicked villagers flee east as soon as Kael approaches; Mina flees once rescued!
				if not fleeing:
					var should_flee := false
					if dialogue_id == "choice_rescue":
						should_flee = StoryState.has_flag("rescued_neighbor")
					else:
						var pl := get_tree().get_first_node_in_group("player") as Node2D
						if pl and pl.global_position.distance_to(global_position) < 175.0:
							should_flee = true
					if should_flee:
						fleeing = true
						flee_row = 1 if (dialogue_id == "choice_rescue" or (int(position.x / 24.0) % 2 == 1)) else 0
						flee_speed = randf_range(92.0, 114.0)
						sprite.texture = tex_fleeing
						sprite.hframes = 4
						sprite.vframes = 2
						sprite.scale = Vector2(0.18, 0.18)
						sprite.position = Vector2(0, -21)
						base_pos = sprite.position
						if prompt_label:
							prompt_label.visible = false
				if fleeing:
					position.x += flee_speed * delta
					sprite.flip_h = false
					var f_col := int(anim_timer * 10.0) % 4
					sprite.frame_coords = Vector2i(f_col, flee_row)
					sprite.position.y = base_pos.y - absf(sin(anim_timer * 12.0)) * 2.0
					sprite.rotation_degrees = 3.0
					if position.x > 1640.0:
						queue_free()
				else:
					sprite.position.x = sin(anim_timer * 16.0) * 1.2
			elif villager_kind == "DORIN":
				sprite.frame_coords = Vector2i(int(anim_timer * 2.0) % 2, 0)
			else:
				sprite.position.y = base_pos.y + sin(anim_timer * 2.5) * 0.8

func interact(player: HeroPlayer, dialogue_box: Node) -> void:
	if prop_kind == "COCOON" and dialogue_id != "" and not StoryState.has_event("touched_" + dialogue_id):
		StoryState.mark_event("touched_" + dialogue_id)
		StoryState.add_pendant_charge(10)
	if dialogue_id == "distillery_labels":
		StoryState.reveal_potion_truth()
	if dialogue_box == null:
		return
	if dialogue_id != "" and dialogue_box.has_method("start_dialogue"):
		player.controls_locked = true
		dialogue_box.start_dialogue(dialogue_id)
	elif custom_line != "" and dialogue_box.has_method("start_custom_lines"):
		player.controls_locked = true
		dialogue_box.start_custom_lines("villager_talk", [
			{"speaker": custom_speaker if custom_speaker != "" else "Warga Desa", "portrait": "", "text": custom_line}
		])
