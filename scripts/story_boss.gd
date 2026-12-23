extends CharacterBody2D
class_name StorySubBoss

## Dynamic Multi-Move Boss Engine (Castlevania / Soul of Darkness style):
## - Each boss has 4-5 distinct choreographed moves (Leaps, Teleports, Floor Shockwaves,
##   Guillotine Warning Beams, Acid Pools, High/Low Scythes, Dash Cleaves) — never repeats same move twice!
## - Phase 2 Enrage at 50% HP: visual burst, speed boost, and 2-move combo chains!
## - Fluid breathing, leap squash/stretch, landing impact, hover glide, and ghost afterimages.

enum VillainId {
	INQUISITOR_MORVANE = 0,
	LADY_VESPERA = 1,
	WARDEN_BRAMBLE = 2,
	BRIDGE_KEEPER = 3,
	HUNTER_CAPTAIN = 4,
	ROOT_GARDENER = 5
}

enum State { IDLE, CHASE, WINDUP, ACTIVE, LEAPING, TELEPORT_OUT, RECOVER, ENRAGE, KNEELING }

signal boss_engaged(boss_name: String, cur_hp: int, max_hp: int)
signal boss_hp_changed(cur_hp: int, max_hp: int)
signal boss_defeated(boss_id: VillainId)

@export var villain_id: VillainId = VillainId.WARDEN_BRAMBLE
@export var boss_title: String = "WARDEN BRAMBLE-HUSK"
@export var intro_dialogue_id: String = "boss_warden_intro"
@export var max_hp: int = 180
@export var move_speed: float = 95.0
@export var attack_damage: int = 18

var root_spike_scene: PackedScene = preload("res://scenes/root_spike.tscn")
var sprite: Sprite2D
var base_scale: Vector2 = Vector2(0.25, 0.25)
var base_sprite_y: float = -34.0
var hp: int
var is_engaged: bool = false
var phase2: bool = false
var combo_chain_left: int = 0
var anim_t: float = 0.0
var state: State = State.IDLE
var state_timer: float = 0.55
var stun_timer: float = 0.0
var hurt_flash: float = 0.0
var flash_color: Color = Color(1, 1, 1, 0)
var current_move: String = ""
var last_move: String = ""
var facing_dir: int = -1
var target_player: HeroPlayer = null
var ghost_cd: float = 0.0
var base_ground_y: float = 240.0
var arena_min_x: float = 72.0
var arena_max_x: float = 408.0
var was_on_floor: bool = true
var melee_hit_done: bool = false
var finish_label: Label = null
var status_comp: StatusEffectComponent
var debt_pause_timer: float = 0.0
var morvane_mask_spawned: bool = false
var bima_label: Label = null

# Boss-specific mechanic state
var vats: Array = []
var vat_drink_cd: float = 5.5
var debt_marks: int = 0
var last_player_hp: int = -1
var arena_barriers: Array = []

func _ready() -> void:
	hp = max_hp
	base_ground_y = global_position.y + (12.0 if _is_hovering() else 0.0)
	arena_min_x = maxf(64.0, global_position.x - 240.0)
	arena_max_x = global_position.x + 160.0
	status_comp = StatusEffectComponent.new()
	status_comp.is_kin = villain_id in [VillainId.WARDEN_BRAMBLE, VillainId.ROOT_GARDENER]
	status_comp.stagger_threshold = 110.0
	add_child(status_comp)
	if StoryState.has_perk("Bima"):
		bima_label = Label.new()
		bima_label.position = Vector2(-28, -76)
		bima_label.add_theme_font_size_override("font_size", 7)
		bima_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		bima_label.visible = false
		add_child(bima_label)
	if has_node("Sprite2D"):
		sprite = $Sprite2D
		base_scale = sprite.scale
		base_sprite_y = sprite.position.y
	else:
		sprite = Sprite2D.new()
		_configure_sprite_sheet()
		add_child(sprite)

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(36, 58)
		col.position = Vector2(0, -29)
		col.shape = shape
		add_child(col)

func _configure_sprite_sheet() -> void:
	match villain_id:
		VillainId.INQUISITOR_MORVANE, VillainId.LADY_VESPERA, VillainId.WARDEN_BRAMBLE:
			sprite.texture = preload("res://assets/sprites/villains_lieutenants_spritesheet.png")
			sprite.hframes = 4
			sprite.vframes = 3
			base_scale = Vector2(0.25, 0.25)
			base_sprite_y = -34.0
		VillainId.BRIDGE_KEEPER:
			sprite.texture = preload("res://assets/sprites/plague_knights_spritesheet.png")
			sprite.hframes = 4
			sprite.vframes = 4
			base_scale = Vector2(0.27, 0.27)
			base_sprite_y = -30.0
		VillainId.HUNTER_CAPTAIN:
			sprite.texture = preload("res://assets/sprites/plague_knights_spritesheet.png")
			sprite.hframes = 4
			sprite.vframes = 4
			base_scale = Vector2(0.26, 0.26)
			base_sprite_y = -29.0
		VillainId.ROOT_GARDENER:
			sprite.texture = preload("res://assets/sprites/new_enemies_spritesheet.png")
			sprite.hframes = 4
			sprite.vframes = 4
			base_scale = Vector2(0.28, 0.28)
			base_sprite_y = -30.0
	sprite.scale = base_scale
	sprite.position = Vector2(0, base_sprite_y)

func _is_hovering() -> bool:
	return villain_id == VillainId.LADY_VESPERA or villain_id == VillainId.INQUISITOR_MORVANE

func _sheet_row() -> int:
	match villain_id:
		VillainId.INQUISITOR_MORVANE: return 0
		VillainId.LADY_VESPERA: return 1
		VillainId.WARDEN_BRAMBLE: return 2
		VillainId.BRIDGE_KEEPER: return 2
		VillainId.HUNTER_CAPTAIN: return 3
		VillainId.ROOT_GARDENER: return 1
	return 0

func _physics_process(delta: float) -> void:
	anim_t += delta
	if not _is_hovering() and not is_on_floor():
		velocity.y += 940.0 * delta
	elif _is_hovering() and state != State.ACTIVE:
		var hover_height := 56.0 if current_move == "VIAL_RAIN" else 16.0
		var target_y := (base_ground_y - hover_height) + sin(anim_t * 3.4) * 9.0
		velocity.y = (target_y - global_position.y) * 5.5

	if hurt_flash > 0.0:
		hurt_flash -= delta
	if debt_pause_timer > 0.0:
		debt_pause_timer -= delta
	if status_comp:
		status_comp.tick(delta)

	if target_player == null:
		target_player = get_tree().get_first_node_in_group("player") as HeroPlayer

	if not target_player or target_player.is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 320.0 * delta)
		move_and_slide()
		_animate_fluid(delta)
		return

	var dist := absf(target_player.global_position.x - global_position.x)
	if not is_engaged:
		if dist < 235.0:
			_engage()
		move_and_slide()
		_animate_fluid(delta)
		return

	if target_player.controls_locked:
		velocity.x = move_toward(velocity.x, 0.0, 360.0 * delta)
		move_and_slide()
		_animate_fluid(delta)
		return

	# Morvane & Hunter Captain track player wounds as Ledger Debt
	if villain_id == VillainId.INQUISITOR_MORVANE or villain_id == VillainId.HUNTER_CAPTAIN:
		if last_player_hp >= 0 and target_player.hp < last_player_hp:
			if debt_pause_timer <= 0.0:
				debt_marks += 1
				if debt_marks >= 3:
					debt_marks = 0
					target_player.emit_signal("status_toast", boss_title + ": 'DEBT COLLECTED!' GUILLOTINE!")
					_cast_guillotine_beams(3)
				else:
					target_player.emit_signal("status_toast", "Ledger Debt: %d/3 (Riposte to clear!)" % debt_marks)
			if villain_id == VillainId.LADY_VESPERA:
				pass
		last_player_hp = target_player.hp
	if villain_id == VillainId.LADY_VESPERA:
		if last_player_hp >= 0 and target_player.hp < last_player_hp and StoryState.potions_drunk >= 5 and StoryState.red_hp > 0:
			var leech := maxi(4, int(StoryState.red_hp / 2.5))
			hp = mini(max_hp, hp + leech)
			emit_signal("boss_hp_changed", hp, max_hp)
			target_player.emit_signal("status_toast", "Vespera's vials recognize your Sap (+%d HP)!" % leech)
		last_player_hp = target_player.hp

	# Vespera drinks from surviving vats periodically
	if villain_id == VillainId.LADY_VESPERA and not vats.is_empty():
		vat_drink_cd -= delta
		if vat_drink_cd <= 0.0:
			vat_drink_cd = 6.0
			hp = mini(max_hp, hp + 18)
			emit_signal("boss_hp_changed", hp, max_hp)
			target_player.emit_signal("status_toast", "Vespera drains an intact vat (+18 HP)! Smash her vats!")

	if stun_timer > 0.0 or (status_comp and status_comp.is_stunned()):
		if stun_timer > 0.0:
			stun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 320.0 * delta)
		move_and_slide()
		_animate_fluid(delta)
		return

	var chill_mult := 0.58 if (status_comp and status_comp.is_frozen()) else 1.0
	state_timer -= delta * chill_mult
	_process_ai(delta * chill_mult, dist)
	if bima_label:
		if state == State.WINDUP and flash_color.a > 0.5:
			var is_w := flash_color.b > 1.5
			bima_label.visible = true
			bima_label.text = "[PARRY]" if is_w else "[DODGE]"
			bima_label.add_theme_color_override("font_color", Color(1, 1, 1) if is_w else Color(1, 0.35, 0.35))
		else:
			bima_label.visible = false
	move_and_slide()
	_animate_fluid(delta)

func _process_ai(delta: float, dist: float) -> void:
	var spd_mult := 1.25 if phase2 else 1.0
	match state:
		State.KNEELING:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if finish_label:
				finish_label.modulate.a = 0.6 + 0.4 * sin(anim_t * 10.0)
			return
		State.ENRAGE:
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
			if state_timer <= 0.0:
				state = State.IDLE
				state_timer = 0.22

		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 380.0 * delta)
			facing_dir = -1 if target_player.global_position.x < global_position.x else 1
			if state_timer <= 0.0:
				_pick_next_move(dist)

		State.CHASE:
			facing_dir = -1 if target_player.global_position.x < global_position.x else 1
			velocity.x = move_toward(velocity.x, facing_dir * move_speed * spd_mult, 520.0 * delta)
			if dist <= 78.0 or state_timer <= 0.0:
				_start_move(_select_move_from_kit(dist))

		State.TELEPORT_OUT:
			velocity = Vector2.ZERO
			if sprite:
				sprite.modulate.a = clampf(state_timer / 0.28, 0.0, 1.0)
			if state_timer <= 0.0:
				_finish_teleport()

		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if state_timer <= 0.0:
				_execute_move()

		State.LEAPING:
			_emit_ghost_trail(delta)
			if is_on_floor() and state_timer < 0.45:
				# Impact slam!
				velocity.x = 0.0
				_on_leap_impact()
				_end_active_move()

		State.ACTIVE:
			_emit_ghost_trail(delta)
			if not melee_hit_done and current_move in ["CHARGE_CLEAVE", "BLINK_STRIKE", "SWOOP_DASH", "JUDGMENT_DASH"]:
				if global_position.distance_to(target_player.global_position) <= 52.0:
					melee_hit_done = true
					target_player.take_damage(attack_damage + (4 if phase2 else 0), facing_dir)
			velocity.x = move_toward(velocity.x, 0.0, 220.0 * delta)
			if state_timer <= 0.0:
				_end_active_move()

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 380.0 * delta)
			if state_timer <= 0.0:
				if combo_chain_left > 0:
					combo_chain_left -= 1
					facing_dir = -1 if target_player.global_position.x < global_position.x else 1
					_start_move(_select_move_from_kit(dist))
				else:
					state = State.IDLE
					state_timer = 0.28 if phase2 else 0.44

func _pick_next_move(dist: float) -> void:
	combo_chain_left = 1 if phase2 else 0
	if dist > 155.0 and not _is_hovering() and randf() < 0.35:
		state = State.CHASE
		state_timer = 0.65
		return
	_start_move(_select_move_from_kit(dist))

func _select_move_from_kit(dist: float) -> String:
	var kit: Array = []
	match villain_id:
		VillainId.WARDEN_BRAMBLE:
			kit = ["LEAP_SLAM", "CHARGE_CLEAVE", "ROOT_WAVE", "BARRIER_TRAP"]
		VillainId.BRIDGE_KEEPER:
			kit = ["LEAP_SLAM", "CHARGE_CLEAVE", "COIN_FAN", "ROOT_WAVE"]
		VillainId.LADY_VESPERA:
			kit = ["TELEPORT_AMBUSH", "VIAL_RAIN", "BLOOD_SPIRAL", "SWOOP_DASH"]
		VillainId.INQUISITOR_MORVANE:
			kit = ["BLINK_STRIKE", "GUILLOTINE_BEAMS", "SCYTHE_PAIR", "JUDGMENT_DASH"]
		VillainId.HUNTER_CAPTAIN:
			kit = ["BLINK_STRIKE", "CHARGE_CLEAVE", "SCYTHE_PAIR", "GUILLOTINE_BEAMS"]
		VillainId.ROOT_GARDENER:
			kit = ["LEAP_SLAM", "ROOT_WAVE", "BLOOD_SPIRAL", "GARDEN_BLOOM"]
	# Never repeat the exact same move twice in a row!
	var filtered := kit.filter(func(m): return m != last_move)
	if filtered.is_empty():
		filtered = kit
	var chosen: String = filtered[randi() % filtered.size()]
	last_move = chosen
	return chosen

func _start_move(move_id: String) -> void:
	current_move = move_id
	melee_hit_done = false
	facing_dir = -1 if target_player.global_position.x < global_position.x else 1

	if move_id == "TELEPORT_AMBUSH" or move_id == "BLINK_STRIKE":
		state = State.TELEPORT_OUT
		state_timer = 0.28
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(0.85, 0.3, 0.95))
		return

	state = State.WINDUP
	state_timer = 0.34 if phase2 else 0.42
	# White flash = parry/riposte-able, Red flash = unblockable (jump or backdash!)
	var is_white := move_id in ["CHARGE_CLEAVE", "COIN_FAN", "SCYTHE_PAIR"]
	flash_color = Color(1.85, 1.85, 2.0, 1.0) if is_white else Color(1.95, 0.38, 0.38, 1.0)

func _finish_teleport() -> void:
	if sprite:
		sprite.modulate.a = 1.0
	if current_move == "BLINK_STRIKE":
		# Appear right behind Kael for a thrilling White-flash strike!
		var behind_x := clampf(target_player.global_position.x - target_player.facing_dir * 68.0, arena_min_x, arena_max_x)
		global_position.x = behind_x
		facing_dir = -1 if target_player.global_position.x < global_position.x else 1
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(1.0, 1.0, 1.0))
		state = State.WINDUP
		state_timer = 0.32
		flash_color = Color(1.85, 1.85, 2.0, 1.0)
	else:
		# Vespera teleports to opposite side of arena and immediately fires a Blood Spiral!
		var far_x := arena_min_x + 40.0 if target_player.global_position.x > (arena_min_x + arena_max_x) * 0.5 else arena_max_x - 40.0
		global_position.x = far_x
		facing_dir = -1 if target_player.global_position.x < global_position.x else 1
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(0.95, 0.28, 0.55))
		current_move = "BLOOD_SPIRAL"
		state = State.WINDUP
		state_timer = 0.30
		flash_color = Color(1.9, 0.38, 0.58, 1.0)

func _execute_move() -> void:
	flash_color = Color(1, 1, 1, 0)
	match current_move:
		"LEAP_SLAM":
			state = State.LEAPING
			state_timer = 0.90
			var dx := clampf(target_player.global_position.x - global_position.x, -200.0, 200.0)
			velocity.x = dx * 1.45
			velocity.y = -360.0
		"CHARGE_CLEAVE", "BLINK_STRIKE", "JUDGMENT_DASH":
			state = State.ACTIVE
			state_timer = 0.38
			velocity.x = facing_dir * (310.0 if phase2 else 255.0)
		"SWOOP_DASH":
			state = State.ACTIVE
			state_timer = 0.48
			velocity.x = facing_dir * 270.0
			velocity.y = 140.0
		"ROOT_WAVE":
			state = State.ACTIVE
			state_timer = 0.42
			for i in range(1, 5):
				var root := root_spike_scene.instantiate()
				root.global_position = Vector2(clampf(global_position.x + facing_dir * i * 48.0, arena_min_x, arena_max_x), base_ground_y)
				if root.has_method("set_delay"):
					root.set_delay(i * 0.11)
				get_parent().add_child(root)
			target_player.emit_signal("camera_shake_requested", 5.0)
		"BARRIER_TRAP":
			state = State.ACTIVE
			state_timer = 0.35
			arena_barriers = arena_barriers.filter(func(b): return is_instance_valid(b))
			if arena_barriers.size() < 2:
				var bar := BossDestructible.new()
				bar.kind = "ROOT_BARRIER"
				bar.hp = 24
				bar.lifetime = 8.0
				bar.tint = Color(0.75, 1.0, 0.72)
				bar.global_position = Vector2(clampf(target_player.global_position.x - facing_dir * 72.0, arena_min_x, arena_max_x), base_ground_y)
				get_parent().add_child(bar)
				arena_barriers.append(bar)
			BossAttackVFX.spawn_shockwave(get_parent(), Vector2(global_position.x, base_ground_y), facing_dir, attack_damage, 210.0)
		"COIN_FAN", "BLOOD_SPIRAL":
			state = State.ACTIVE
			state_timer = 0.38
			var angles := [-0.32, -0.14, 0.04, 0.22] if phase2 else [-0.24, 0.0, 0.22]
			var col := 5 if villain_id == VillainId.ROOT_GARDENER else 3
			for a in angles:
				_fire_proj(col, 175.0 if phase2 else 150.0, Vector2(facing_dir, a))
		"VIAL_RAIN":
			state = State.ACTIVE
			state_timer = 0.50
			var cnt := 4 if phase2 else 3
			for i in range(cnt):
				var px := clampf(target_player.global_position.x + (i - 1) * 76.0, arena_min_x + 20.0, arena_max_x - 20.0)
				BossAttackVFX.spawn_acid_pool(get_parent(), Vector2(px, base_ground_y), 12, 4.5, Color(0.88, 0.18, 0.48))
			target_player.emit_signal("status_toast", "Acid Pools! Jump onto the platforms!")
		"GUILLOTINE_BEAMS":
			state = State.ACTIVE
			state_timer = 0.45
			_cast_guillotine_beams(4 if phase2 else 3)
		"SCYTHE_PAIR":
			state = State.ACTIVE
			state_timer = 0.42
			# Staggered heights: jump the low scythe, crouch/dash the high scythe!
			_fire_proj(4, 210.0, Vector2(facing_dir, 0.0), 14.0, -14.0)
			_fire_proj(4, 185.0, Vector2(facing_dir, 0.0), -14.0, -44.0)
		"GARDEN_BLOOM":
			state = State.ACTIVE
			state_timer = 0.40
			arena_barriers = arena_barriers.filter(func(b): return is_instance_valid(b))
			if arena_barriers.size() < 2:
				var fn := BossDestructible.new()
				fn.kind = "FEED_NODE"
				fn.hp = 30
				fn.lifetime = 5.5
				fn.tint = Color(0.5, 1.2, 0.6)
				fn.global_position = Vector2(clampf(global_position.x - facing_dir * 85.0, arena_min_x, arena_max_x), base_ground_y)
				fn.expired.connect(func(_n):
					if hp > 0:
						hp = mini(max_hp, hp + 35)
						emit_signal("boss_hp_changed", hp, max_hp)
				)
				get_parent().add_child(fn)
				arena_barriers.append(fn)
			BossAttackVFX.spawn_shockwave(get_parent(), Vector2(global_position.x, base_ground_y), facing_dir, attack_damage, 200.0)

func _on_leap_impact() -> void:
	if target_player:
		target_player.emit_signal("camera_shake_requested", 7.5)
		if global_position.distance_to(target_player.global_position) <= 68.0:
			target_player.take_damage(attack_damage + 4, facing_dir)
	# Twin floor shockwaves rolling BOTH directions — forces Kael to jump!
	BossAttackVFX.spawn_shockwave(get_parent(), Vector2(global_position.x, base_ground_y), -1, attack_damage, 215.0)
	BossAttackVFX.spawn_shockwave(get_parent(), Vector2(global_position.x, base_ground_y), 1, attack_damage, 215.0)

func _cast_guillotine_beams(count: int) -> void:
	for i in range(count):
		var bx := clampf(target_player.global_position.x + (i - 1) * 68.0, arena_min_x + 16.0, arena_max_x - 16.0)
		BossAttackVFX.spawn_guillotine_beam(get_parent(), Vector2(bx, base_ground_y), attack_damage + 4, 0.60)

func _end_active_move() -> void:
	state = State.RECOVER
	state_timer = 0.28 if phase2 else 0.40
	flash_color = Color(1, 1, 1, 0)

func _emit_ghost_trail(delta: float) -> void:
	if absf(velocity.x) < 110.0 and absf(velocity.y) < 110.0:
		return
	ghost_cd -= delta
	if ghost_cd <= 0.0:
		ghost_cd = 0.055
		_spawn_afterimage()

func _animate_fluid(delta: float) -> void:
	if not sprite:
		return
	var default_faces_right := villain_id in [VillainId.BRIDGE_KEEPER, VillainId.HUNTER_CAPTAIN, VillainId.ROOT_GARDENER]
	sprite.flip_h = (facing_dir < 0) if default_faces_right else (facing_dir > 0)

	var col := 0
	if state == State.KNEELING or stun_timer > 0.0:
		col = 0
	elif state == State.WINDUP:
		col = 2
	elif state == State.ACTIVE or state == State.LEAPING:
		col = 3
	elif absf(velocity.x) > 14.0:
		col = 1 + (int(anim_t * 8.0) % 2) if default_faces_right else (int(anim_t * 6.5) % 2)
	sprite.frame_coords = Vector2i(col, _sheet_row())

	var target_sx := base_scale.x
	var target_sy := base_scale.y
	var target_rot := 0.0
	var y_off := 0.0

	if state == State.KNEELING:
		target_sx = base_scale.x * 1.14
		target_sy = base_scale.y * 0.76
		target_rot = sin(anim_t * 14.0) * 5.0
	elif stun_timer > 0.0:
		target_rot = sin(anim_t * 20.0) * 9.0
		target_sx = base_scale.x * 1.08
		target_sy = base_scale.y * 0.92
	elif state == State.ENRAGE:
		var p := 0.5 + 0.5 * sin(anim_t * 28.0)
		target_sx = base_scale.x * (1.12 + p * 0.12)
		target_sy = base_scale.y * (1.12 + p * 0.12)
	elif state == State.LEAPING:
		target_sx = base_scale.x * 0.85
		target_sy = base_scale.y * 1.18
		target_rot = facing_dir * 12.0
	elif not _is_hovering() and is_on_floor() and not was_on_floor:
		sprite.scale = Vector2(base_scale.x * 1.32, base_scale.y * 0.72)
	elif state == State.WINDUP:
		target_sx = base_scale.x * 1.18
		target_sy = base_scale.y * 0.82
		target_rot = -facing_dir * 10.0
	elif state == State.ACTIVE:
		target_sx = base_scale.x * 0.86
		target_sy = base_scale.y * 1.16
		target_rot = facing_dir * 13.0
	elif absf(velocity.x) > 15.0:
		target_rot = clampf(velocity.x * 0.05, -12.0, 12.0)
		if not _is_hovering():
			var stride := absf(sin(anim_t * 12.0))
			y_off = -stride * 4.0
			target_sy = base_scale.y * (0.95 + stride * 0.08)
	else:
		var breath := sin(anim_t * (5.0 if phase2 else 3.5))
		target_sx = base_scale.x * (1.0 + breath * 0.04)
		target_sy = base_scale.y * (1.0 - breath * 0.04)

	sprite.scale = sprite.scale.lerp(Vector2(target_sx, target_sy), delta * 16.0)
	sprite.rotation_degrees = lerpf(sprite.rotation_degrees, target_rot, delta * 16.0)
	sprite.position.y = lerpf(sprite.position.y, base_sprite_y + y_off, delta * 18.0)
	was_on_floor = is_on_floor()

	if state == State.TELEPORT_OUT:
		return
	if hurt_flash > 0.0:
		sprite.modulate = Color(2.1, 0.45, 0.45, 1.0)
	elif state == State.WINDUP and flash_color.a > 0.5:
		var pulse := 0.5 + 0.5 * sin(anim_t * 36.0)
		sprite.modulate = Color(1, 1, 1, 1).lerp(flash_color, 0.45 + 0.55 * pulse)
	elif stun_timer > 0.0 or (status_comp and status_comp.is_stunned()):
		sprite.modulate = Color(0.75, 0.88, 1.35, 1.0)
	elif status_comp and status_comp.is_frozen():
		sprite.modulate = Color(0.55, 0.92, 1.35, 1.0)
	elif phase2:
		var glow := 0.5 + 0.5 * sin(anim_t * 10.0)
		sprite.modulate = Color(1.18 + glow * 0.15, 0.88, 0.88, 1.0)
	elif villain_id == VillainId.LADY_VESPERA and not vats.is_empty():
		sprite.modulate = Color(1.22, 0.88, 1.25, 1.0)
	else:
		sprite.modulate = Color(1, 1, 1, 1)

func _spawn_afterimage() -> void:
	if not sprite:
		return
	var ghost := VfxOneShot.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.frame_coords = sprite.frame_coords
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.scale
	ghost.rotation = sprite.rotation
	ghost.global_position = sprite.global_position
	ghost.modulate = Color(0.75, 0.35, 0.98, 0.48) if _is_hovering() else Color(0.98, 0.32, 0.32, 0.45)
	ghost.lifetime = 0.22
	ghost.grow_rate = 0.0
	get_parent().add_child(ghost)

func _engage() -> void:
	is_engaged = true
	if target_player:
		last_player_hp = target_player.hp
	emit_signal("boss_engaged", boss_title, hp, max_hp)
	if villain_id == VillainId.LADY_VESPERA:
		_spawn_vespera_vats()
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg and dlg.has_method("start_dialogue") and intro_dialogue_id != "":
		dlg.start_dialogue(intro_dialogue_id)

func _spawn_vespera_vats() -> void:
	var colors := [Color(1.0, 0.35, 0.35), Color(0.4, 1.0, 0.55), Color(0.75, 0.45, 1.0)]
	var offsets := [-190.0, -95.0, 95.0]
	for i in range(3):
		var v := BossDestructible.new()
		v.kind = "VAT"
		v.hp = 34
		v.tint = colors[i]
		v.global_position = Vector2(clampf(global_position.x + offsets[i], 80.0, 860.0), base_ground_y)
		v.destroyed.connect(_on_vat_destroyed)
		get_parent().add_child(v)
		vats.append(v)

func _on_vat_destroyed(v: BossDestructible) -> void:
	vats.erase(v)
	if target_player:
		target_player.emit_signal("camera_shake_requested", 4.5)
	if vats.is_empty():
		stun_timer = 2.4
		if target_player:
			target_player.emit_signal("status_toast", "All vats shattered! Vespera's shield breaks — STUNNED!")
	elif target_player:
		target_player.emit_signal("status_toast", "Alchemy vat shattered! (%d remaining)" % vats.size())

func _fire_proj(col_idx: int, spd: float, dir_vec: Vector2, spin: float = 0.0, y_off: float = -32.0) -> void:
	var p := EnemyProjectile.new()
	p.vfx_col = col_idx
	p.speed = spd
	p.damage = attack_damage
	p.direction = dir_vec
	p.spin_speed = spin
	p.global_position = global_position + Vector2(facing_dir * 20.0, y_off)
	get_parent().add_child(p)

func apply_freeze(duration: float) -> void:
	if status_comp:
		status_comp.apply_freeze(duration * 0.75)

func apply_sear_impact() -> void:
	for b in arena_barriers:
		if is_instance_valid(b):
			b.take_damage(999, 0)
	if status_comp and status_comp.is_kin:
		status_comp.add_stagger(55.0)

func force_whistle_stagger(duration: float = 2.2) -> void:
	if status_comp:
		status_comp.force_stagger(duration)

func take_damage(amount: int, knockback_dir: int = 0) -> void:
	if state == State.TELEPORT_OUT or state == State.ENRAGE:
		return
	# Interactive Cinematic Final Blow while Boss is KNEELING!
	if state == State.KNEELING:
		hp = 0
		emit_signal("boss_hp_changed", 0, max_hp)
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(1.0, 0.88, 0.35))
		if target_player:
			target_player.emit_signal("camera_shake_requested", 10.0)
			target_player.emit_signal("status_toast", boss_title + " VANQUISHED!")
			if target_player.has_method("_trigger_hitstop"):
				target_player._trigger_hitstop(0.14)
		for v in vats:
			if is_instance_valid(v):
				v.queue_free()
		for b in arena_barriers:
			if is_instance_valid(b):
				b.queue_free()
		_drop_boss_reward()
		emit_signal("boss_defeated", villain_id)
		queue_free()
		return
	if not is_engaged:
		_engage()
	var dmg := amount
	if villain_id == VillainId.LADY_VESPERA and not vats.is_empty():
		dmg = maxi(1, int(amount * 0.5))
	if stun_timer > 0.0 or (status_comp and status_comp.is_stunned()):
		dmg = int(dmg * (1.5 if StoryState.has_perk("Hesti") else 1.4))
	if status_comp:
		status_comp.add_stagger(16.0 if (target_player and target_player.riposte_active) else 8.0)
	if (villain_id == VillainId.INQUISITOR_MORVANE or villain_id == VillainId.HUNTER_CAPTAIN) and target_player and target_player.riposte_active:
		if StoryState.has_perk("Orin"):
			debt_pause_timer = 2.0
		if debt_marks > 0:
			var interest := debt_marks * 10
			debt_marks = 0
			dmg += interest
			stun_timer = 1.8
			StoryState.add_pendant_charge(4)
			target_player.emit_signal("status_toast", "Riposte paid your Debt (+%d interest)! Boss staggered!" % interest)
	hp = maxi(0, hp - dmg)
	hurt_flash = 0.14
	if sprite:
		sprite.scale = Vector2(base_scale.x * 1.20, base_scale.y * 0.82)
		sprite.rotation_degrees = knockback_dir * 9.0
	emit_signal("boss_hp_changed", hp, max_hp)

	# Trigger Phase 2 Enrage at 50% HP!
	if not phase2 and hp > 0 and hp <= int(max_hp * 0.5):
		phase2 = true
		state = State.ENRAGE
		state_timer = 0.65
		velocity = Vector2.ZERO
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(1.0, 0.35, 0.25))
		if villain_id == VillainId.INQUISITOR_MORVANE and not morvane_mask_spawned:
			morvane_mask_spawned = true
			var clone := NewEnemy.new()
			clone.kind = NewEnemy.Kind.MIRROR_PENITENT
			clone.max_hp = 52
			clone.position = Vector2(clampf(global_position.x - facing_dir * 90.0, arena_min_x, arena_max_x), base_ground_y)
			clone.collision_layer = 4
			clone.collision_mask = 3
			get_parent().add_child(clone)
		if target_player:
			target_player.emit_signal("camera_shake_requested", 8.0)
			target_player.emit_signal("status_toast", boss_title + " — PHASE 2 ENRAGED! Combo chains unlocked!")

	var finish_threshold := int(max_hp * 0.12) if villain_id == VillainId.WARDEN_BRAMBLE else 0
	if hp <= finish_threshold and state != State.KNEELING:
		# Enter Interactive KNEELING state so player delivers the cinematic Final Blow!
		hp = maxi(1, hp)
		state = State.KNEELING
		velocity = Vector2.ZERO
		emit_signal("boss_hp_changed", hp, max_hp)
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(1.0, 0.92, 0.45))
		finish_label = Label.new()
		finish_label.text = "[J] MERCY / STRIKE" if villain_id == VillainId.WARDEN_BRAMBLE else "[J] FINISH!"
		finish_label.position = Vector2(-38, -78)
		finish_label.add_theme_font_size_override("font_size", 10)
		finish_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
		finish_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		add_child(finish_label)
		if target_player:
			target_player.emit_signal("status_toast", boss_title + " STAGGERED! Strike [J] for the FINAL BLOW!")

func _drop_boss_reward() -> void:
	var chest := PickupItem.new()
	chest.item_kind = PickupItem.ItemKind.TREASURE_CHEST
	chest.global_position = global_position + Vector2(0, -18)
	get_parent().add_child(chest)
