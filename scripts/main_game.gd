extends Node2D
class_name MainGameWorld

## ============================================================================
## VALDORIA: AKAR KUTUKAN — Room Engine ala Castlevania: Symphony of the Night
## ============================================================================
## Dunia terdiri dari 14 RUANGAN yang saling terhubung (data/castle_rooms.json):
## - Kamera terkunci per ruangan, transisi fade saat melewati pintu
## - Menara vertikal, tangga miring (slope), platform tembus-bawah, duri, dinding rahasia
## - Ruang boss dengan gerbang besi yang terbuka setelah boss kalah
## - Altar Save, Minimap SotN + Peta Besar [M], banner nama area per babak

const T := 24.0          # ukuran 1 tile dalam pixel
const TS := 0.19         # skala sprite tile 128px -> ~24px (sedikit overlap agar tanpa celah)

@onready var player: HeroPlayer = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var atmo_particles: CPUParticles2D = $Player/Camera2D/AtmosphereParticles
@onready var bg_sprite_a: Sprite2D = $ParallaxBg/FarLayer/BgSpriteA
@onready var bg_sprite_b: Sprite2D = $ParallaxBg/FarLayer/BgSpriteB
@onready var hud: GameHUD = $GameHUD
@onready var dialogue_box: GothicDialogueBox = $GothicDialogueBox

var bg_act1: Texture2D = preload("res://assets/backgrounds/bg_act1_moonlit_entrance.png")
var bg_act2: Texture2D = preload("res://assets/backgrounds/bg_act2_catacombs_cavern.png")
var bg_act3: Texture2D = preload("res://assets/backgrounds/bg_act3_royal_corridor.png")
var bg_act4: Texture2D = preload("res://assets/backgrounds/bg_act4_root_sanctum.png")

var tex_core: Texture2D = preload("res://assets/tilesets/gothic_castle_tileset.png")
var tex_arch: Texture2D = preload("res://assets/tilesets/tileset_01_castle_architecture.png")
var tex_cata: Texture2D = preload("res://assets/tilesets/tileset_03_catacombs_clocktower.png")
var tex_root: Texture2D = preload("res://assets/tilesets/tileset_04_overgrown_root_sanctum.png")
var tex_marble: Texture2D = preload("res://assets/tilesets/tileset_05_sotn_marble_trim.png")
var boss_scene: PackedScene = preload("res://scenes/final_boss.tscn")
var root_spike_scene: PackedScene = preload("res://scenes/root_spike.tscn")
var tex_villains: Texture2D = preload("res://assets/sprites/villains_lieutenants_spritesheet.png")
var tex_elite: Texture2D = preload("res://assets/sprites/elite_minions_root_infected_spritesheet.png")
var tex_vfx: Texture2D = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
var tex_knights: Texture2D = preload("res://assets/sprites/plague_knights_spritesheet.png")

var bgm_sanctuary: AudioStream = preload("res://assets/audio/bgm_dialogue_sanctuary.wav")
var bgm_prologue: AudioStream = preload("res://assets/audio/bgm_prologue_tragedy.wav")
var bgm_boss: AudioStream = preload("res://assets/audio/bgm_boss_root_overlord.wav")

var rooms: Dictionary = {}
var start_room_id: String = "camp"
var tile_themes: Dictionary = {}
var current_room_id: String = ""
var current_theme: String = ""
var current_act: int = -1
var room_node: Node2D = null
var current_gates: Array = []
var spinning_gears: Array = []

# State khusus Act 0: Chaos Escape (Malam Panen Akar — 3 ruangan)
var chaos_intro_played: bool = false
var chaos_escaped: bool = false
var chaos_pursuer_node: Node2D = null
var chaos_anim_sprites: Array = []
var chaos_anim_timer: float = 0.0
var chaos_pursuer_x: float = -40.0
var chaos_root_timer: float = 1.6
var chaos_hit_cooldown: float = 0.0

# Progres permanen antar ruangan
var visited: Dictionary = {}
var bosses_defeated: Dictionary = {}
var collected: Dictionary = {}
var broken_walls: Dictionary = {}
var checkpoint_room: String = "camp"
var last_checkpoint_pos: Vector2 = Vector2.ZERO
var transitioning: bool = false
var room_has_live_boss: bool = false
var story_queue: Array = []

var bgm_player: AudioStreamPlayer
var shake_strength: float = 0.0
var bg_using_a: bool = true
var fade_rect: ColorRect
var banner_label: Label
var minimap: MiniMap
var full_map: MiniMap

# ============================================================================
# SETUP
# ============================================================================

func _ready() -> void:
	_setup_bgm()
	_setup_overlay()
	_init_tile_themes()
	_load_rooms_json()

	# Layer fisika: 1 = dunia solid, 2 = platform tembus, 3 (nilai 4) = musuh
	player.collision_mask = 3
	if player.attack_area:
		player.attack_area.collision_mask = 5

	_wire_player_and_hud()
	_setup_minimaps()

	var start_room := start_room_id
	if not rooms.has(start_room) and not rooms.is_empty():
		start_room = String(rooms.keys()[0])
	_load_room(start_room, "start")
	checkpoint_room = start_room
	player.checkpoint_position = player.global_position
	last_checkpoint_pos = player.checkpoint_position

	fade_rect.color.a = 1.0
	create_tween().tween_property(fade_rect, "color:a", 0.0, 0.6)

func _setup_bgm() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -6.0
	add_child(bgm_player)
	bgm_combat = AudioStreamPlayer.new()
	bgm_combat.volume_db = -40.0
	add_child(bgm_combat)
	bgm_player.finished.connect(func():
		bgm_player.play()
		if bgm_combat.stream:
			bgm_combat.play()
	)

var bgm_combat: AudioStreamPlayer
var music_key: String = ""
var combat_db_target: float = -40.0
var combat_scan_t: float = 0.0
var entities_root: Node2D = null

func _load_track(base: String) -> AudioStream:
	var path := "res://assets/audio/%s.wav" % base
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null

func _set_music(key: String, fallback: AudioStream = null) -> void:
	if key == music_key:
		return
	music_key = key
	var s := _load_track("bgm_" + key)
	if s == null:
		s = fallback
	bgm_combat.stop()
	if s:
		bgm_player.stream = s
		bgm_player.play()
	var c := _load_track("bgm_" + key + "_combat")
	if c:
		bgm_combat.stream = c
		bgm_combat.volume_db = -40.0
		bgm_combat.play()
	else:
		bgm_combat.stream = null

func _music_key(room_id: String, theme: String) -> String:
	var bid := String(rooms[room_id].get("boss_id", ""))
	if bid != "" and not bosses_defeated.has(bid):
		return "boss_" + bid
	if room_id == "camp" or room_id == "sanctuary":
		return "camp"
	match theme:
		"chaos": return "village_fire"
		"outer": return "jaws"
		"catacomb": return "stomach"
		"royal", "clock": return "heart"
		"sanctum": return "belly"
	return "jaws"

func _refresh_music() -> void:
	_set_music(_music_key(current_room_id, current_theme), bgm_boss)

func _update_combat_layer(delta: float) -> void:
	combat_scan_t -= delta
	if combat_scan_t <= 0.0:
		combat_scan_t = 0.25
		var near := false
		if entities_root and is_instance_valid(entities_root):
			for c in entities_root.get_children():
				if (c is MinionEnemy or c is NewEnemy) and c.global_position.distance_to(player.global_position) < 200.0:
					near = true
					break
		combat_db_target = 0.0 if near else -40.0
	bgm_combat.volume_db = move_toward(bgm_combat.volume_db, combat_db_target, delta * 40.0)

func _play_bgm(stream: AudioStream) -> void:
	if bgm_player.stream == stream and bgm_player.playing:
		return
	bgm_player.stream = stream
	bgm_player.play()

func _setup_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)

	banner_label = Label.new()
	banner_label.position = Vector2(0, 104)
	banner_label.size = Vector2(480, 30)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_font_size_override("font_size", 16)
	banner_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52))
	banner_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	banner_label.add_theme_constant_override("shadow_offset_x", 2)
	banner_label.add_theme_constant_override("shadow_offset_y", 2)
	banner_label.modulate.a = 0.0
	layer.add_child(banner_label)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 1)
	fade_rect.position = Vector2.ZERO
	fade_rect.size = Vector2(480, 270)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade_rect)

func _load_rooms_json() -> void:
	var path := "res://data/castle_rooms.json"
	if not FileAccess.file_exists(path):
		push_error("castle_rooms.json tidak ditemukan!")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("rooms"):
		rooms = parsed["rooms"]
		start_room_id = String(parsed.get("start_room", "camp"))

func _wire_player_and_hud() -> void:
	hud.bind_player(player)
	player.camera_shake_requested.connect(func(amt: float): shake_strength = maxf(shake_strength, amt))
	if dialogue_box:
		dialogue_box.dialogue_finished.connect(_on_dialogue_finished)

func _queue_story_sequence(steps: Array) -> void:
	for s in steps:
		story_queue.append(s)
	if dialogue_box and not dialogue_box.is_active:
		_advance_story_queue()

func _advance_story_queue() -> void:
	while not story_queue.is_empty():
		var item: Dictionary = story_queue.pop_front()
		var kind: String = String(item.get("type", "dlg"))
		if kind == "reveal_potion":
			StoryState.reveal_potion_truth()
			hud.show_toast("Kebenaran terungkap... Potion merah kini menyandang nama warga desamu.")
			continue
		elif kind == "dlg" and dialogue_box:
			player.controls_locked = true
			dialogue_box.start_dialogue(String(item.get("id", "")))
			return
		elif kind == "memory" and dialogue_box and dialogue_box.has_method("start_memory_flashback"):
			player.controls_locked = true
			dialogue_box.start_memory_flashback(String(item.get("id", "")))
			return
	player.controls_locked = false

func _on_dialogue_finished(_finished_id: String) -> void:
	if not story_queue.is_empty():
		_advance_story_queue()
	else:
		player.controls_locked = false

func _setup_minimaps() -> void:
	var layout := {}
	for id in rooms:
		var rd: Dictionary = rooms[id]
		var mp: Array = rd["map_pos"]
		var ms: Array = rd["map_size"]
		layout[id] = Rect2i(int(mp[0]), int(mp[1]), int(ms[0]), int(ms[1]))

	minimap = MiniMap.new()
	minimap.position = Vector2(404, 40)
	minimap.size = Vector2(70, 44)
	minimap.rooms_layout = layout
	minimap.visited = visited
	hud.add_child(minimap)

	full_map = MiniMap.new()
	full_map.full_mode = true
	full_map.position = Vector2(30, 34)
	full_map.size = Vector2(420, 180)
	full_map.rooms_layout = layout
	full_map.visited = visited
	full_map.visible = false
	hud.add_child(full_map)

func _init_tile_themes() -> void:
	var white := Color(1, 1, 1)
	tile_themes = {
		"chaos": {
			"surface": [tex_marble, Vector2i(0, 0), Color(0.96, 0.72, 0.66)],
			"ceiling": [tex_core, Vector2i(3, 0), Color(0.75, 0.56, 0.56)],
			"fill": [tex_core, Vector2i(1, 0), Color(0.52, 0.36, 0.40)],
			"platform": [tex_core, Vector2i(1, 2), Color(1.0, 0.80, 0.70)],
			"slope_r": [tex_core, Vector2i(4, 2), Color(0.95, 0.74, 0.68)],
			"slope_l": [tex_core, Vector2i(5, 2), Color(0.95, 0.74, 0.68)],
			"spike": [tex_root, Vector2i(1, 2), white],
			"decor": [tex_core, Vector2i(0, 3), Color(1.0, 0.78, 0.60)],
			"hang": [tex_core, Vector2i(1, 3), Color(0.78, 0.64, 0.64)],
		},
		"outer": {
			"surface": [tex_marble, Vector2i(0, 0), white],
			"ceiling": [tex_core, Vector2i(3, 0), Color(0.75, 0.74, 0.82)],
			"fill": [tex_core, Vector2i(1, 0), Color(0.52, 0.5, 0.62)],
			"platform": [tex_core, Vector2i(1, 2), white],
			"slope_r": [tex_core, Vector2i(4, 2), Color(0.95, 0.93, 1.0)],
			"slope_l": [tex_core, Vector2i(5, 2), Color(0.95, 0.93, 1.0)],
			"spike": [tex_core, Vector2i(2, 3), white],
			"decor": [tex_core, Vector2i(0, 3), white],
		},
		"catacomb": {
			"surface": [tex_cata, Vector2i(4, 0), white],
			"ceiling": [tex_cata, Vector2i(3, 0), Color(0.7, 0.75, 0.8)],
			"fill": [tex_cata, Vector2i(0, 0), Color(0.45, 0.46, 0.52)],
			"platform": [tex_core, Vector2i(0, 2), Color(0.85, 0.85, 0.9)],
			"slope_r": [tex_core, Vector2i(4, 2), Color(0.7, 0.76, 0.8)],
			"slope_l": [tex_core, Vector2i(5, 2), Color(0.7, 0.76, 0.8)],
			"spike": [tex_core, Vector2i(2, 3), white],
			"decor": [tex_cata, Vector2i(3, 1), white],
			"hang": [tex_core, Vector2i(1, 3), Color(0.8, 0.8, 0.85)],
		},
		"royal": {
			"surface": [tex_marble, Vector2i(0, 0), white],
			"ceiling": [tex_marble, Vector2i(1, 0), white],
			"fill": [tex_core, Vector2i(7, 0), Color(0.55, 0.5, 0.7)],
			"platform": [tex_core, Vector2i(2, 2), white],
			"slope_r": [tex_core, Vector2i(4, 2), Color(1.1, 1.06, 1.0)],
			"slope_l": [tex_core, Vector2i(5, 2), Color(1.1, 1.06, 1.0)],
			"spike": [tex_core, Vector2i(2, 3), white],
			"decor": [tex_core, Vector2i(5, 3), white],
		},
		"clock": {
			"surface": [tex_cata, Vector2i(1, 2), white],
			"ceiling": [tex_cata, Vector2i(1, 2), Color(0.75, 0.75, 0.8)],
			"fill": [tex_cata, Vector2i(3, 2), Color(0.55, 0.5, 0.45)],
			"platform": [tex_cata, Vector2i(1, 3), white],
			"slope_r": [tex_core, Vector2i(4, 2), Color(0.9, 0.82, 0.7)],
			"slope_l": [tex_core, Vector2i(5, 2), Color(0.9, 0.82, 0.7)],
			"spike": [tex_core, Vector2i(2, 3), white],
			"decor": [tex_cata, Vector2i(3, 1), white],
		},
		"sanctum": {
			"surface": [tex_root, Vector2i(1, 0), white],
			"ceiling": [tex_root, Vector2i(3, 0), Color(0.75, 0.75, 0.75)],
			"fill": [tex_root, Vector2i(6, 0), Color(0.55, 0.6, 0.55)],
			"platform": [tex_root, Vector2i(1, 1), white],
			"slope_r": [tex_core, Vector2i(4, 2), Color(0.7, 0.95, 0.75)],
			"slope_l": [tex_core, Vector2i(5, 2), Color(0.7, 0.95, 0.75)],
			"spike": [tex_root, Vector2i(1, 2), white],
			"decor": [tex_root, Vector2i(0, 2), white],
			"hang": [tex_root, Vector2i(6, 1), Color(0.85, 0.9, 0.85)],
		},
	}

# ============================================================================
# LOOP
# ============================================================================

func _process(delta: float) -> void:
	if dialogue_box and dialogue_box.is_active:
		player.controls_locked = true

	if _is_chaos_room(current_room_id) and not transitioning and not player.is_dead:
		_update_chaos_escape(delta)

	for g in spinning_gears:
		if is_instance_valid(g):
			(g as Node2D).rotation += delta * 0.5

	if camera:
		if shake_strength > 0.1:
			camera.offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
			shake_strength = lerpf(shake_strength, 0.0, delta * 10.0)
		else:
			camera.offset = Vector2.ZERO

	if Input.is_action_just_pressed("map") and full_map:
		full_map.visible = not full_map.visible

	if player.checkpoint_position != last_checkpoint_pos:
		last_checkpoint_pos = player.checkpoint_position
		checkpoint_room = current_room_id

	if player.is_dead and Input.is_action_just_pressed("retry") and not transitioning:
		_respawn()

	if minimap:
		minimap.current_room = current_room_id
	_update_combat_layer(delta)
	if full_map:
		full_map.current_room = current_room_id

# ============================================================================
# TRANSISI RUANGAN
# ============================================================================

func _request_transition(to_room: String, entry: String) -> void:
	if transitioning or player.is_dead or not rooms.has(to_room):
		return
	transitioning = true
	player.controls_locked = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.16)
	tw.tween_callback(func(): _load_room(to_room, entry))
	tw.tween_property(fade_rect, "color:a", 0.0, 0.22)
	tw.tween_callback(func():
		transitioning = false
		player.controls_locked = dialogue_box != null and dialogue_box.is_active
	)

func _respawn() -> void:
	transitioning = true
	hud.hide_game_over()
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.25)
	tw.tween_callback(func():
		player.respawn_at_checkpoint()
		_load_room(checkpoint_room, "", true, player.checkpoint_position)
	)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.35)
	tw.tween_callback(func(): transitioning = false)

func _unload_room() -> void:
	if room_node and is_instance_valid(room_node):
		var old := room_node
		old.queue_free()
		remove_child(old)
	room_node = null

func _load_room(room_id: String, entry: String, use_pos: bool = false, pos_override: Vector2 = Vector2.ZERO) -> void:
	if not rooms.has(room_id):
		return
	_unload_room()
	current_room_id = room_id
	visited[room_id] = true
	current_gates.clear()
	spinning_gears.clear()
	chaos_pursuer_node = null
	chaos_anim_sprites.clear()
	room_has_live_boss = false
	hud.hide_boss_bar()

	var data: Dictionary = rooms[room_id]
	_build_room(room_id, data)

	var grid: Array = data["map"]
	var rw := _grid_width(grid) * T
	var rh := grid.size() * T

	var spawn := Vector2(3.0 * T, 10.0 * T)
	if use_pos:
		spawn = pos_override
	else:
		var entries: Dictionary = data["entries"]
		var key := entry
		if not entries.has(key) and not entries.is_empty():
			key = String(entries.keys()[0])
		if entries.has(key):
			var ep: Array = entries[key]
			spawn = Vector2(float(ep[0]) * T + T * 0.5, float(ep[1]) * T - 0.5)
	player.global_position = spawn
	player.velocity = Vector2.ZERO

	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(rw)
	camera.limit_bottom = int(rh)
	camera.force_update_scroll()
	camera.reset_smoothing()

	var theme: String = data["theme"]
	_apply_theme(theme)
	var room_name: String = StoryState.get_room_title(room_id, data.get("name", room_id))
	hud.set_zone_name(room_name)

	if _is_chaos_room(room_id):
		_setup_chaos_escape_room(room_id)
	elif room_id == "camp" and not chaos_escaped and (visited.has("chaos_slums") or visited.has("chaos_gate_run")):
		chaos_escaped = true
		checkpoint_room = "camp"
		player.checkpoint_position = player.global_position
		last_checkpoint_pos = player.checkpoint_position
		if dialogue_box:
			player.controls_locked = true
			dialogue_box.start_dialogue("chaos_escape_end")
	elif room_id == "bridge" and not StoryState.has_event("pendant_first_glow"):
		StoryState.mark_event("pendant_first_glow")
		_queue_story_sequence([{"type": "dlg", "id": "pendant_first_glow"}])
	elif room_id == "memory" and not StoryState.has_event("memory_queen_room"):
		StoryState.mark_event("memory_queen_room")
		_queue_story_sequence([{"type": "dlg", "id": "memory_queen_room"}])

func _apply_theme(theme: String) -> void:
	if theme != current_theme:
		current_theme = theme
		_crossfade_bg(_theme_bg(theme), _theme_bg_tint(theme))
		if atmo_particles:
			atmo_particles.color = _theme_particle(theme)
	var act := _theme_act(theme)
	if act != current_act:
		current_act = act
		_show_banner(_theme_banner(theme))
	_refresh_music()

func _crossfade_bg(tex: Texture2D, tint: Color) -> void:
	var incoming := bg_sprite_b if bg_using_a else bg_sprite_a
	var outgoing := bg_sprite_a if bg_using_a else bg_sprite_b
	bg_using_a = not bg_using_a
	incoming.texture = tex
	incoming.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(incoming, "modulate:a", 1.0, 0.5)
	tw.tween_property(outgoing, "modulate:a", 0.0, 0.5)

func _show_banner(text: String) -> void:
	banner_label.text = "~ " + text + " ~"
	banner_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(banner_label, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.6)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.7)

# --- Info tema per babak ---

func _theme_act(theme: String) -> int:
	match theme:
		"chaos": return 0
		"outer": return 1
		"catacomb": return 2
		"royal", "clock": return 3
		"sanctum": return 4
	return 1

func _theme_zone(theme: String) -> String:
	match theme:
		"chaos": return "Act 0"
		"outer": return "Act 1"
		"catacomb": return "Act 2"
		"royal", "clock": return "Act 3"
		"sanctum": return "Act 4"
	return "Act 1"

func _theme_banner(theme: String) -> String:
	match theme:
		"chaos": return "MALAM PANEN AKAR — LARI KE KANAN!"
		"outer": return "RAHANG — TEMBOK LUAR KASTIL VALDORIA"
		"catacomb": return "LAMBUNG — CATACOMBS & LABORATORIUM DARAH"
		"royal", "clock": return "JANTUNG — GALERI KERAJAAN & MENARA JAM"
		"sanctum": return "PERUT — OVERGROWN ROOT SANCTUM"
	return ""

func _theme_bg(theme: String) -> Texture2D:
	match theme:
		"chaos": return bg_act1
		"outer": return bg_act1
		"catacomb": return bg_act2
		"royal", "clock": return bg_act3
		"sanctum": return bg_act4
	return bg_act1

func _theme_bg_tint(theme: String) -> Color:
	if theme == "chaos":
		return Color(1.0, 0.38, 0.30)
	if theme == "clock":
		return Color(0.85, 0.72, 0.58)
	return Color(1, 1, 1)

func _theme_particle(theme: String) -> Color:
	match theme:
		"chaos": return Color(1.0, 0.42, 0.16, 0.72)
		"outer": return Color(0.86, 0.8, 1.0, 0.38)
		"catacomb": return Color(0.55, 0.72, 1.0, 0.42)
		"royal": return Color(1.0, 0.82, 0.58, 0.35)
		"clock": return Color(1.0, 0.75, 0.45, 0.35)
		"sanctum": return Color(0.45, 1.0, 0.62, 0.5)
	return Color(1, 1, 1, 0.3)

func _theme_bgm(theme: String) -> AudioStream:
	match theme:
		"chaos": return bgm_boss
		"outer": return bgm_sanctuary
		"sanctum": return bgm_boss
	return bgm_prologue

# ============================================================================
# PEMBANGUN RUANGAN (dari peta ASCII)
# ============================================================================

func _grid_width(grid: Array) -> int:
	var w := 0
	for r in grid:
		var rs: String = r
		w = maxi(w, rs.length())
	return w

func _cell(grid: Array, x: int, y: int) -> String:
	if y < 0:
		return "."
	if y >= grid.size() or x < 0:
		return "#"
	var rs: String = grid[y]
	if x >= rs.length():
		return "#"
	return rs[x]

func _is_solid(c: String) -> bool:
	return c == "#" or c == "/" or c == "\\" or c == "S" or c == "D"

func _build_room(room_id: String, data: Dictionary) -> void:
	room_node = Node2D.new()
	room_node.name = "Room_" + room_id
	add_child(room_node)

	var theme: String = data["theme"]
	var grid: Array = data["map"]
	var boss_id: String = data.get("boss_id", "")
	var gate_closed := boss_id != "" and not bosses_defeated.has(boss_id)
	var h := grid.size()
	var w := _grid_width(grid)

	var solid_body := StaticBody2D.new()
	solid_body.collision_layer = 1
	solid_body.collision_mask = 0
	room_node.add_child(solid_body)

	var plat_body := StaticBody2D.new()
	plat_body.collision_layer = 2
	plat_body.collision_mask = 0
	room_node.add_child(plat_body)

	var decor := Node2D.new()
	decor.z_index = -1
	room_node.add_child(decor)
	var tiles := Node2D.new()
	room_node.add_child(tiles)
	var entities := Node2D.new()
	room_node.add_child(entities)
	entities_root = entities

	for y in range(h):
		var run_start := -1
		var plat_start := -1
		var spike_start := -1
		for x in range(w + 1):
			var c: String = "." if x >= w else _cell(grid, x, y)

			if c == "#":
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				_add_rect_shape(solid_body, run_start, x - run_start, y)
				run_start = -1
			if c == "=":
				if plat_start < 0:
					plat_start = x
			elif plat_start >= 0:
				_add_platform_shape(plat_body, plat_start, x - plat_start, y)
				plat_start = -1
			if c == "^":
				if spike_start < 0:
					spike_start = x
			elif spike_start >= 0:
				_add_spike_area(entities, spike_start, x - spike_start, y)
				spike_start = -1

			if x >= w:
				continue
			match c:
				"#":
					var kind := "fill"
					if not _is_solid(_cell(grid, x, y - 1)):
						kind = "surface"
					elif not _is_solid(_cell(grid, x, y + 1)):
						kind = "ceiling"
					_place_tile(tiles, theme, kind, x, y)
				"/":
					_place_tile(tiles, theme, "slope_r", x, y)
					_add_slope_shape(solid_body, x, y, true)
				"\\":
					_place_tile(tiles, theme, "slope_l", x, y)
					_add_slope_shape(solid_body, x, y, false)
				"=":
					_place_tile(tiles, theme, "platform", x, y)
				"^":
					_place_tile(tiles, theme, "spike", x, y)
				"S":
					var wkey := room_id + ":S:" + str(x) + "," + str(y)
					if not broken_walls.has(wkey):
						_spawn_breakable(entities, x, y, wkey)
				"D":
					if gate_closed:
						_spawn_gate(entities, x, y)

	_add_decor(decor, theme, grid, w, h)
	_add_boundaries(solid_body, w * T, h * T)
	_add_exits(data)
	_spawn_entities(entities, room_id, data)

func _place_tile(parent: Node2D, theme: String, kind: String, x: int, y: int) -> void:
	var th: Dictionary = tile_themes.get(theme, tile_themes["outer"])
	if not th.has(kind):
		return
	var spec: Array = th[kind]
	var g: Vector2i = spec[1]
	var s := Sprite2D.new()
	s.texture = spec[0]
	s.region_enabled = true
	s.region_rect = Rect2(g.x * 128, g.y * 128, 128, 128)
	s.position = Vector2(x * T + T * 0.5, y * T + T * 0.5)
	s.scale = Vector2(TS, TS)
	s.modulate = spec[2]
	parent.add_child(s)

func _place_decor(parent: Node2D, theme: String, kind: String, pos: Vector2, sc: float) -> Sprite2D:
	var th: Dictionary = tile_themes.get(theme, tile_themes["outer"])
	if not th.has(kind):
		return null
	var spec: Array = th[kind]
	var g: Vector2i = spec[1]
	var s := Sprite2D.new()
	s.texture = spec[0]
	s.region_enabled = true
	s.region_rect = Rect2(g.x * 128, g.y * 128, 128, 128)
	s.position = pos
	s.scale = Vector2(sc, sc)
	s.modulate = spec[2]
	parent.add_child(s)
	return s

func _add_decor(parent: Node2D, theme: String, grid: Array, w: int, h: int) -> void:
	for y in range(h):
		for x in range(w):
			if _cell(grid, x, y) != "#":
				continue
			# Obor / lilin / tengkorak di dinding belakang, di atas lantai
			if _cell(grid, x, y - 1) == "." and _cell(grid, x, y - 2) == "." and _cell(grid, x, y - 3) == "." and (x + y) % 7 == 3:
				_place_decor(parent, theme, "decor", Vector2(x * T + T * 0.5, (y - 2) * T + 4.0), 0.24)
			# Rantai / akar menjuntai dari langit-langit
			if y + 1 < h and _cell(grid, x, y + 1) == "." and _is_solid(_cell(grid, x, y - 1)) and x % 4 == 1:
				_place_decor(parent, theme, "hang", Vector2(x * T + T * 0.5, (y + 1) * T + T * 0.5), TS)

	# Roda gigi raksasa berputar di Menara Jam
	if theme == "clock":
		var i := 0
		while i < h:
			var side := -130.0 if int(i / 10.0) % 2 == 0 else 130.0
			var gear := Sprite2D.new()
			gear.texture = tex_cata
			gear.region_enabled = true
			gear.region_rect = Rect2(6 * 128, 2 * 128, 128, 128)
			gear.position = Vector2(w * T * 0.5 + side, i * T + 120.0)
			gear.scale = Vector2(0.8, 0.8)
			gear.modulate = Color(0.8, 0.7, 0.55, 0.55)
			gear.z_index = -2
			parent.add_child(gear)
			spinning_gears.append(gear)
			i += 10

func _add_rect_shape(body: StaticBody2D, sx: int, length: int, y: int) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(length * T, T)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2((sx + length * 0.5) * T, y * T + T * 0.5)
	body.add_child(cs)

func _add_platform_shape(body: StaticBody2D, sx: int, length: int, y: int) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(length * T, 6.0)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2((sx + length * 0.5) * T, y * T + 3.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 6.0
	body.add_child(cs)

func _add_slope_shape(body: StaticBody2D, x: int, y: int, rising_right: bool) -> void:
	var o := Vector2(x * T, y * T)
	var pts := PackedVector2Array()
	if rising_right:
		pts = PackedVector2Array([o + Vector2(0, T), o + Vector2(T, 0), o + Vector2(T, T)])
	else:
		pts = PackedVector2Array([o + Vector2(0, 0), o + Vector2(T, T), o + Vector2(0, T)])
	var shape := ConvexPolygonShape2D.new()
	shape.points = pts
	var cs := CollisionShape2D.new()
	cs.shape = shape
	body.add_child(cs)

func _add_spike_area(parent: Node2D, sx: int, length: int, y: int) -> void:
	var area := SpikeHazard.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(length * T - 6.0, T * 0.45)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2((sx + length * 0.5) * T, y * T + T * 0.75)
	area.add_child(cs)
	parent.add_child(area)

func _add_boundaries(body: StaticBody2D, rw: float, rh: float) -> void:
	var walls := [
		Rect2(-32.0, -64.0, 32.0, rh + 128.0),
		Rect2(rw, -64.0, 32.0, rh + 128.0),
		Rect2(-32.0, -32.0, rw + 64.0, 32.0),
		Rect2(-32.0, rh, rw + 64.0, 32.0),
	]
	for wv in walls:
		var r: Rect2 = wv
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var cs := CollisionShape2D.new()
		cs.shape = shape
		cs.position = r.position + r.size * 0.5
		body.add_child(cs)

func _add_exits(data: Dictionary) -> void:
	for ex in data.get("exits", []):
		var e: Dictionary = ex
		var rect: Array = e["rect"]
		var to_room: String = e["to"]
		var entry: String = e["entry"]
		var area := Area2D.new()
		area.collision_layer = 0
		area.collision_mask = 1
		var shape := RectangleShape2D.new()
		shape.size = Vector2(float(rect[2]) * T, float(rect[3]) * T)
		var cs := CollisionShape2D.new()
		cs.shape = shape
		cs.position = Vector2((float(rect[0]) + float(rect[2]) * 0.5) * T, (float(rect[1]) + float(rect[3]) * 0.5) * T)
		area.add_child(cs)
		area.body_entered.connect(func(b: Node2D):
			if b == player:
				_request_transition(to_room, entry)
		)
		room_node.add_child(area)

func _spawn_breakable(parent: Node2D, x: int, y: int, key: String) -> void:
	var wall := BreakableSecretWall.new()
	wall.reward_kind = PickupItem.ItemKind.POTION_VIAL
	wall.hits_to_break = 2
	wall.position = Vector2(x * T + T * 0.5, y * T + T * 0.5)
	var s := Sprite2D.new()
	s.name = "Sprite2D"
	s.texture = tex_arch
	s.region_enabled = true
	s.region_rect = Rect2(3 * 128, 1 * 128, 128, 128)
	s.scale = Vector2(TS, TS)
	wall.add_child(s)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(T, T)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	wall.add_child(cs)
	var rn := room_node
	wall.tree_exiting.connect(func():
		if is_instance_valid(rn) and not rn.is_queued_for_deletion():
			broken_walls[key] = true
	)
	parent.add_child(wall)

func _spawn_gate(parent: Node2D, x: int, y: int) -> void:
	var gate := StaticBody2D.new()
	gate.collision_layer = 1
	gate.collision_mask = 0
	gate.position = Vector2(x * T + T * 0.5, y * T + T * 0.5)
	var s := Sprite2D.new()
	s.texture = tex_arch
	s.region_enabled = true
	s.region_rect = Rect2(4 * 128, 3 * 128, 128, 128)
	s.scale = Vector2(TS, TS)
	gate.add_child(s)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(T, T)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	gate.add_child(cs)
	parent.add_child(gate)
	current_gates.append(gate)

# ============================================================================
# ENTITAS (NPC, musuh, boss, item, altar save)
# ============================================================================

func _spawn_entities(parent: Node2D, room_id: String, data: Dictionary) -> void:
	var idx := 0
	for ent in data.get("entities", []):
		idx += 1
		var e: Dictionary = ent
		var etype: String = e["type"]
		var at: Array = e["at"]
		var pos := Vector2(float(at[0]) * T + T * 0.5, float(at[1]) * T)
		match etype:
			"npc":
				var hide_b := String(e.get("hide_after_boss", ""))
				if hide_b != "" and bosses_defeated.has(hide_b):
					continue
				if String(e["role"]) == "SIR_ALDRIC_MENTOR" and StoryState.has_flag("aldric_exposed"):
					continue
				var npc := NpcAlly.new()
				npc.ally_role = int(NpcAlly.AllyRole.get(String(e["role"]), 0)) as NpcAlly.AllyRole
				npc.default_dialogue_id = e.get("dlg", "")
				npc.paladin_dialogue_id = e.get("dlg_pal", "")
				npc.after_warden_dialogue_id = e.get("dlg_after_warden", "")
				npc.act3_free_herb = bool(e.get("act3_free_herb", false))
				npc.prompt_text = e.get("prompt", "[E] Talk")
				var mv: Dictionary = e.get("moves_after_boss", {})
				if not mv.is_empty() and bosses_defeated.has(String(mv.get("boss", ""))):
					var mat: Array = mv["at"]
					pos = Vector2(float(mat[0]) * T + T * 0.5, float(mat[1]) * T)
				npc.position = pos
				parent.add_child(npc)
			"story_prop":
				var sp_prop := StoryProp.new()
				sp_prop.prop_kind = String(e.get("kind", "COCOON"))
				sp_prop.cocoon_stage = int(e.get("stage", 0))
				sp_prop.dialogue_id = String(e.get("dlg", ""))
				sp_prop.prompt_text = String(e.get("prompt", ""))
				sp_prop.position = pos
				parent.add_child(sp_prop)
			"villager":
				var vil := StoryProp.new()
				vil.prop_kind = "VILLAGER"
				vil.villager_kind = String(e.get("kind", "PANICKED"))
				vil.custom_speaker = String(e.get("label", "Warga Desa"))
				vil.custom_line = String(e.get("line", ""))
				vil.dialogue_id = String(e.get("dlg", ""))
				vil.prompt_text = "[E] " + vil.custom_speaker
				vil.position = pos
				parent.add_child(vil)
			"dummy":
				var dm := TrainingDummy.new()
				dm.position = pos
				parent.add_child(dm)
			"puzzle_lever":
				var lv := PuzzleLever.new()
				lv.puzzle_id = String(e.get("id", "puzzle"))
				lv.lever_key = lv.puzzle_id + ":" + room_id + ":" + str(idx)
				lv.label_text = String(e.get("label", "Lever"))
				lv.position = pos
				lv.toggled.connect(func(pid: String):
					for g in get_tree().get_nodes_in_group("puzzle_gates"):
						if g is PuzzleGate and g.puzzle_id == pid:
							g.check_unlocked()
				)
				parent.add_child(lv)
			"puzzle_gate":
				var pg := PuzzleGate.new()
				pg.puzzle_id = String(e.get("id", "puzzle"))
				pg.req_count = int(e.get("req", 1))
				pg.position = pos
				parent.add_child(pg)
			"minion":
				if NewEnemy.Kind.has(String(e["kind"])):
					var ne := NewEnemy.new()
					ne.kind = int(NewEnemy.Kind[String(e["kind"])]) as NewEnemy.Kind
					ne.gold_reward = int(e.get("gold", 22))
					ne.patrol_distance = float(e.get("patrol", 60))
					ne.position = pos
					ne.collision_layer = 4
					ne.collision_mask = 3
					parent.add_child(ne)
					continue
				var m := MinionEnemy.new()
				m.minion_type = int(MinionEnemy.MinionType.get(String(e["kind"]), 0)) as MinionEnemy.MinionType
				m.max_hp = int(e.get("hp", 36))
				m.gold_reward = int(e.get("gold", 18))
				m.patrol_distance = float(e.get("patrol", 60))
				m.always_chase = bool(e.get("chase", false))
				m.position = pos
				m.collision_layer = 4
				m.collision_mask = 3
				parent.add_child(m)
			"pickup":
				var pkey := room_id + ":P:" + str(idx)
				if collected.has(pkey):
					continue
				var p := PickupItem.new()
				p.item_kind = int(PickupItem.ItemKind.get(String(e["kind"]), 0)) as PickupItem.ItemKind
				p.note_id = String(e.get("note_id", ""))
				p.position = pos + Vector2(0, -14)
				p.body_entered.connect(func(b: Node2D):
					if b is HeroPlayer:
						collected[pkey] = true
				)
				parent.add_child(p)
			"save":
				var sp := SavePoint.new()
				sp.position = pos
				parent.add_child(sp)
			"boss":
				var bid: String = e["id"]
				if bosses_defeated.has(bid):
					continue
				room_has_live_boss = true
				_spawn_boss(parent, bid, pos)

func _spawn_boss(parent: Node2D, bid: String, pos: Vector2) -> void:
	if bid == "malgoth":
		var fb := boss_scene.instantiate() as FinalBossRootOverlord
		fb.position = pos
		fb.collision_layer = 4
		fb.collision_mask = 3
		fb.boss_engaged.connect(func(b_name: String, cur: int, mx: int): hud.show_boss_bar(b_name, cur, mx))
		fb.boss_hp_changed.connect(func(cur: int, mx: int): hud.update_boss_hp(cur, mx))
		fb.brutal_phase_started.connect(func(): hud.set_boss_bar_brutal())
		fb.brutal_phase_started.connect(func(): _set_music("boss_malgoth2", bgm_boss))
		fb.boss_defeated.connect(func(): _on_boss_defeated("malgoth"))
		parent.add_child(fb)
		return

	var b := StorySubBoss.new()
	match bid:
		"warden":
			b.villain_id = StorySubBoss.VillainId.WARDEN_BRAMBLE
			b.boss_title = "WARDEN BRAMBLE-HUSK"
			b.intro_dialogue_id = "boss_warden_intro"
			b.max_hp = 170
			b.attack_damage = 16
		"vespera":
			b.villain_id = StorySubBoss.VillainId.LADY_VESPERA
			b.boss_title = "LADY VESPERA, BLOOD ALCHEMIST"
			b.intro_dialogue_id = "boss_vespera_intro"
			b.max_hp = 240
			b.attack_damage = 20
			pos.y -= 12.0
		"morvane":
			b.villain_id = StorySubBoss.VillainId.INQUISITOR_MORVANE
			b.boss_title = "ARCH-INQUISITOR MORVANE"
			b.intro_dialogue_id = "boss_morvane_intro"
			b.max_hp = 310
			b.attack_damage = 24
			pos.y -= 12.0
	b.position = pos
	b.collision_layer = 4
	b.collision_mask = 3
	b.boss_engaged.connect(func(bn: String, cur: int, mx: int): hud.show_boss_bar(bn, cur, mx))
	b.boss_hp_changed.connect(func(cur: int, mx: int): hud.update_boss_hp(cur, mx))
	b.boss_defeated.connect(func(_vid): _on_boss_defeated(bid))
	parent.add_child(b)

func _on_boss_defeated(bid: String) -> void:
	bosses_defeated[bid] = true
	StoryState.mark_event("boss_" + bid + "_defeated")
	if bid in ["warden", "vespera", "morvane"]:
		StoryState.add_material("wraith_bone")
		hud.show_toast("Wraith Bone dropped (Bram can forge with it).")
	room_has_live_boss = false
	for g in current_gates:
		if is_instance_valid(g):
			var gn := g as Node2D
			var tw := gn.create_tween()
			tw.tween_property(gn, "modulate:a", 0.0, 0.6)
			tw.tween_callback(gn.queue_free)
	current_gates.clear()

	if bid == "malgoth":
		hud.show_toast("LORD MALGOTH TUMBANG! Akar Kutukan Valdoria runtuh!")
		player.controls_locked = true
		var t := get_tree().create_timer(2.4)
		t.timeout.connect(func():
			get_tree().change_scene_to_file("res://scenes/ending_cutscene.tscn")
		)
	else:
		hud.show_toast("BOSS DIKALAHKAN! Gerbang besi terbuka -> lanjut ke kanan!")
		_refresh_music()
		match bid:
			"warden":
				StoryState.mark_event("boss_warden_defeated")
				_queue_story_sequence([
					{"type": "dlg", "id": "boss_warden_outro"},
					{"type": "dlg", "id": "choice_warden"},
					{"type": "memory", "id": "memory_after_warden"},
					{"type": "dlg", "id": "pendant_after_warden"}
				])
			"vespera":
				_queue_story_sequence([
					{"type": "dlg", "id": "boss_vespera_outro"},
					{"type": "reveal_potion"},
					{"type": "dlg", "id": "choice_hunger"},
					{"type": "memory", "id": "memory_after_vespera"},
					{"type": "dlg", "id": "pendant_after_vespera"}
				])
			"morvane":
				_queue_story_sequence([
					{"type": "dlg", "id": "boss_morvane_outro"},
					{"type": "dlg", "id": "choice_aldric"},
					{"type": "memory", "id": "memory_after_morvane"},
					{"type": "dlg", "id": "pendant_after_morvane"}
				])


# ============================================================================
# ACT 0: CHAOS ESCAPE — MALAM PANEN AKAR (3 RUANGAN PENUH)
# ============================================================================

func _is_chaos_room(room_id: String) -> bool:
	return room_id == "chaos_slums" or room_id == "chaos_square" or room_id == "chaos_gate_run"

func _setup_chaos_escape_room(room_id: String) -> void:
	if not room_node:
		return

	# Partikel kobaran api & bara yang naik di sepanjang reruntuhan terbakar
	var fire_layer := Node2D.new()
	fire_layer.name = "ChaosFireParticles"
	fire_layer.z_index = -1
	room_node.add_child(fire_layer)

	for fx in [220.0, 520.0, 840.0, 1180.0, 1480.0]:
		var flame := CPUParticles2D.new()
		flame.position = Vector2(fx, 10.0 * T - 6.0)
		flame.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		flame.emission_rect_extents = Vector2(22.0, 6.0)
		flame.amount = 18
		flame.lifetime = 1.6
		flame.preprocess = 1.0
		flame.gravity = Vector2(12.0, -52.0)
		flame.initial_velocity_min = 8.0
		flame.initial_velocity_max = 26.0
		flame.scale_amount_min = 1.8
		flame.scale_amount_max = 3.8
		flame.color = Color(1.0, 0.45, 0.14, 0.85)
		fire_layer.add_child(flame)

	# Pasukan Pengejar: Formasi Full-Armor Plague Knights (rapi di tanah, tidak menumpuk/melayang)
	chaos_pursuer_x = -60.0
	chaos_anim_timer = 0.0
	chaos_root_timer = 2.4
	chaos_hit_cooldown = 0.0
	chaos_anim_sprites.clear()

	chaos_pursuer_node = Node2D.new()
	chaos_pursuer_node.name = "ChaosPursuerPack"
	chaos_pursuer_node.z_index = 6
	chaos_pursuer_node.position = Vector2(chaos_pursuer_x, 10.0 * T)
	room_node.add_child(chaos_pursuer_node)

	# Partikel bara api di belakang pasukan knight
	var trail := CPUParticles2D.new()
	trail.position = Vector2(-46.0, -24.0)
	trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	trail.emission_rect_extents = Vector2(34.0, 20.0)
	trail.amount = 24
	trail.lifetime = 1.0
	trail.gravity = Vector2(-22.0, -28.0)
	trail.scale_amount_min = 2.0
	trail.scale_amount_max = 4.0
	trail.color = Color(0.95, 0.34, 0.14, 0.72)
	chaos_pursuer_node.add_child(trail)

	# 3 Full-Plate Armored Knights berbaris rapi: Commander (depan), Heavy Greatsword, Halberdier
	var knight_specs := [
		{"row": 3, "x": 0.0, "speed": 7.5, "offset": 0},
		{"row": 0, "x": -34.0, "speed": 7.5, "offset": 1},
		{"row": 1, "x": -68.0, "speed": 7.5, "offset": 0},
	]
	for ks in knight_specs:
		var kn := Sprite2D.new()
		kn.texture = tex_knights
		kn.hframes = 4
		kn.vframes = 4
		kn.frame_coords = Vector2i(1, int(ks["row"]))
		kn.position = Vector2(float(ks["x"]), -24.0)
		kn.scale = Vector2(0.22, 0.22)
		chaos_pursuer_node.add_child(kn)
		chaos_anim_sprites.append({"node": kn, "row": int(ks["row"]), "speed": float(ks["speed"]), "offset": int(ks["offset"])})

	if room_id == "chaos_slums":
		if not chaos_intro_played and dialogue_box:
			chaos_intro_played = true
			player.controls_locked = true
			dialogue_box.start_dialogue("chaos_escape_start")
		hud.show_toast("RUN EAST! Armored Plague Order Knights are closing in!")
	elif room_id == "chaos_square":
		hud.show_toast("THE SQUARE IS BURNING! Keep running to the Outer Gate!")
	elif room_id == "chaos_gate_run":
		hud.show_toast("OUTER GATE AHEAD! Break through their line!")

func _update_chaos_escape(delta: float) -> void:
	if dialogue_box and dialogue_box.is_active:
		return
	if chaos_pursuer_node == null or not is_instance_valid(chaos_pursuer_node):
		return

	chaos_anim_timer += delta
	if chaos_hit_cooldown > 0.0:
		chaos_hit_cooldown -= delta

	# Animasi langkah lari para Armored Knights (kolom 1 & 2 + lean & stride bounce halus)
	for item in chaos_anim_sprites:
		var sp: Sprite2D = item["node"]
		if is_instance_valid(sp):
			var spd: float = item["speed"]
			var off: int = item.get("offset", 0)
			var f := 1 + ((int(chaos_anim_timer * spd) + off) % 2)
			sp.frame_coords = Vector2i(f, int(item["row"]))
			sp.rotation_degrees = 4.5 + sin(chaos_anim_timer * spd * 2.0 + off) * 2.0
			sp.position.y = -24.0 - absf(sin(chaos_anim_timer * spd + off * 1.5)) * 2.5

	# Kecepatan pengejar dinamis (selalu terasa dekat & tegang tanpa mustahil)
	var dist_ahead := player.global_position.x - chaos_pursuer_x
	var chase_speed := 62.0 if dist_ahead < 220.0 else 90.0
	chaos_pursuer_x += chase_speed * delta
	chaos_pursuer_node.position = Vector2(chaos_pursuer_x, 10.0 * T)

	# Hujan meteor / bola api katapel dari langit merah selama pelarian Act 0
	chaos_root_timer -= delta
	if chaos_root_timer <= 0.0:
		chaos_root_timer = 2.4
		var meteor := FireMeteor.new()
		var sx := clampf(player.global_position.x + randf_range(24.0, 120.0), 120.0, 62.0 * T)
		meteor.target_pos = Vector2(sx, 10.0 * T)
		meteor.damage = 14
		room_node.add_child(meteor)

	# Jika terkejar pasukan Inkuisitor & gelombang akar
	if player.global_position.x < chaos_pursuer_x + 20.0 and chaos_hit_cooldown <= 0.0:
		chaos_hit_cooldown = 0.9
		player.take_damage(22, 1)
		player.velocity.x = 175.0
		player.velocity.y = -145.0
		shake_strength = maxf(shake_strength, 5.0)
