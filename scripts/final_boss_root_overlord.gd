extends CharacterBody2D
class_name FinalBossRootOverlord

## Final Villain: Lord Malgoth, The Root-Gorged Overlord (Bos Gendut Akar Pohon)
## ============================================================================
## FASE 1 (500 HP) — 6 Skill Variatif:
##   1. Basic Club Slam (hantaman gada akar jarak dekat)
##   2. Leaping Belly Crush (lompat banting badan + 2 akar samping)
##   3. Targeted Root Eruption (erupsi akar di bawah posisi Kael)
##   4. Toxic Spore Volley (semburan kipas 3-4 spora beracun)
##   5. Dark Orb Barrage (rentetan bola kutukan ungu horizontal)
##   6. Spinning Bone Scythe (sabit tulang berputar cepat melintasi arena)
##
## KETIKA DARAH FASE 1 HABIS -> TRANSISI DRAMATIS -> FASE BRUTAL (450 HP BARU!):
##   "LORD MALGOTH UNBOUND — MURKA AKAR ABADI [FASE BRUTAL]"
##   Tubuh membesar 1.22x, aura kutukan menyala, tempo brutal, + 3 Skill Eksklusif:
##   7. Brutal Root Sweep (gelombang 7 pilar akar menyapu seluruh lantai)
##   8. Sky Spore Meteor Rain (hujan 6 bola api ungu & spora dari langit-langit)
##   9. Double Earthquake Belly-Crush (2x lompatan banting beruntun + ledakan akar & kipas orb)

enum BossState {
	DORMANT,
	IDLE,
	WALK,
	BASIC_SLAM,
	BELLY_CRUSH,
	ROOT_WINDUP,
	ROOT_CAST,
	SPORE_VOLLEY,
	DARK_ORB_BARRAGE,
	SCYTHE_THROW,
	PHASE_TRANSITION,
	BRUTAL_ROOT_SWEEP,
	BRUTAL_METEOR_RAIN,
	BRUTAL_DOUBLE_CRUSH,
	HURT,
	DEAD
}

signal boss_engaged(boss_name: String, current_hp: int, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
signal brutal_phase_started
signal boss_defeated

@export var phase1_max_hp: int = 500
@export var brutal_max_hp: int = 450
@export var move_speed: float = 62.0
@export var gravity: float = 950.0
@export var melee_range: float = 74.0
@export var auto_engage_distance: float = 250.0
@export var root_spike_scene: PackedScene

@onready var sprite: Sprite2D = $Sprite2D

var sfx_erupt: AudioStream
var sfx_hurt: AudioStream
var sfx_player: AudioStreamPlayer

var max_hp: int = 500
var hp: int = 500
var state: BossState = BossState.DORMANT
var state_timer: float = 1.0
var sub_timer: float = 0.0
var sub_count: int = 0
var hurt_flash: float = 0.0
var aura_time: float = 0.0
var target_player: HeroPlayer = null
var facing_dir: int = -1
var is_brutal_phase: bool = false
var base_sprite_scale: Vector2 = Vector2(0.32, 0.32)
var feed_node_cd: float = 6.5
var active_feed_node: BossDestructible = null

func _ready() -> void:
	max_hp = phase1_max_hp
	hp = max_hp
	root_spike_scene = load("res://scenes/root_spike.tscn")
	sfx_erupt = load("res://assets/audio/sfx_root_erupt.wav")
	sfx_hurt = load("res://assets/audio/sfx_player_hurt.wav")
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -4.0
	add_child(sfx_player)
	if sprite:
		base_sprite_scale = sprite.scale

func _play_sfx(stream: AudioStream, pitch: float = 1.0) -> void:
	if sfx_player and stream:
		sfx_player.stream = stream
		sfx_player.pitch_scale = pitch
		sfx_player.play()

func _physics_process(delta: float) -> void:
	aura_time += delta
	if state == BossState.DEAD:
		return

	if not is_on_floor():
		velocity.y += gravity * delta

	_update_tint(delta)

	if target_player == null:
		target_player = get_tree().get_first_node_in_group("player") as HeroPlayer

	if not target_player or target_player.is_dead:
		move_and_slide()
		return

	var dist := absf(target_player.global_position.x - global_position.x)
	if state == BossState.DORMANT:
		move_and_slide()
		if dist <= auto_engage_distance:
			_engage_boss()
		return

	if target_player.controls_locked:
		velocity.x = 0.0
		move_and_slide()
		return

	state_timer -= delta
	if not is_brutal_phase and state != BossState.DORMANT and state != BossState.PHASE_TRANSITION:
		feed_node_cd -= delta
		if feed_node_cd <= 0.0 and not is_instance_valid(active_feed_node):
			feed_node_cd = 9.0
			_spawn_feed_node()
	_process_state(delta, dist)
	move_and_slide()
	_update_boss_frame()

func _update_tint(delta: float) -> void:
	if hurt_flash > 0.0:
		hurt_flash -= delta
	if not sprite:
		return
	if hurt_flash > 0.0:
		sprite.modulate = Color(2.1, 0.45, 0.45, 1.0)
	elif state == BossState.PHASE_TRANSITION:
		var pulse := 0.5 + 0.5 * sin(aura_time * 24.0)
		sprite.modulate = Color(0.9 + pulse * 0.9, 1.4 + pulse * 0.5, 0.65, 1.0)
	elif is_brutal_phase:
		var glow := 0.5 + 0.5 * sin(aura_time * 8.0)
		sprite.modulate = Color(1.25 + glow * 0.2, 0.88 + glow * 0.35, 0.82, 1.0)
	else:
		sprite.modulate = Color(1, 1, 1, 1)

func _engage_boss() -> void:
	state = BossState.IDLE
	state_timer = 0.9
	emit_signal("boss_engaged", "LORD MALGOTH, THE ROOT-GORGED OVERLORD", hp, max_hp)
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg and dlg.has_method("start_dialogue"):
		dlg.start_dialogue("boss_malgoth_intro")

func _process_state(delta: float, dist: float) -> void:
	if state in [BossState.IDLE, BossState.WALK]:
		facing_dir = -1 if target_player.global_position.x < global_position.x else 1
		if sprite:
			sprite.flip_h = facing_dir > 0

	match state:
		BossState.IDLE:
			velocity.x = 0.0
			if state_timer <= 0.0:
				_choose_next_action(dist)

		BossState.WALK:
			var spd := move_speed * (1.55 if is_brutal_phase else 1.0)
			velocity.x = facing_dir * spd
			if dist <= melee_range or state_timer <= 0.0:
				_choose_next_action(dist)

		BossState.BASIC_SLAM:
			velocity.x = 0.0
			if state_timer <= 0.0:
				_deal_melee_damage(32 if is_brutal_phase else 24, melee_range + 20.0)
				target_player.emit_signal("camera_shake_requested", 5.5)
				if is_brutal_phase:
					_fire_proj(3, 195.0, Vector2(facing_dir, 0.0), 22)
				_enter_state(BossState.IDLE, 0.42 if is_brutal_phase else 0.78)

		BossState.BELLY_CRUSH:
			if is_on_floor() and state_timer < 0.42:
				velocity.x = 0.0
				_deal_melee_damage(36 if is_brutal_phase else 28, melee_range + 32.0)
				target_player.emit_signal("camera_shake_requested", 8.0)
				_spawn_root_at(global_position.x - 44.0, 0.05)
				_spawn_root_at(global_position.x + 44.0, 0.05)
				_enter_state(BossState.IDLE, 0.5 if is_brutal_phase else 0.9)

		BossState.ROOT_WINDUP:
			velocity.x = 0.0
			if state_timer <= 0.0:
				_enter_state(BossState.ROOT_CAST, 0.65)
				_spawn_targeted_roots(3 if is_brutal_phase else 2)

		BossState.ROOT_CAST:
			velocity.x = 0.0
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, 0.48 if is_brutal_phase else 0.95)

		BossState.SPORE_VOLLEY:
			velocity.x = 0.0
			if state_timer <= 0.0:
				var angles := [-0.36, -0.14, 0.08, 0.28] if is_brutal_phase else [-0.26, 0.0, 0.24]
				for a in angles:
					_fire_proj(5, 165.0 if is_brutal_phase else 140.0, Vector2(facing_dir, a), 20 if is_brutal_phase else 16)
				_play_sfx(sfx_erupt, 1.25)
				_enter_state(BossState.IDLE, 0.48 if is_brutal_phase else 0.85)

		BossState.DARK_ORB_BARRAGE:
			velocity.x = 0.0
			sub_timer -= delta
			if sub_timer <= 0.0 and sub_count > 0:
				sub_count -= 1
				sub_timer = 0.18 if is_brutal_phase else 0.26
				var y_off := -18.0 if (sub_count % 2 == 0) else -44.0
				_fire_proj(3, 200.0 if is_brutal_phase else 165.0, Vector2(facing_dir, 0.0), 22 if is_brutal_phase else 17, y_off)
				_play_sfx(sfx_hurt, 1.4)
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, 0.45 if is_brutal_phase else 0.85)

		BossState.SCYTHE_THROW:
			velocity.x = 0.0
			if state_timer <= 0.0:
				_fire_proj(4, 215.0 if is_brutal_phase else 175.0, Vector2(facing_dir, -0.04), 24 if is_brutal_phase else 18, -28.0, 14.0)
				if is_brutal_phase:
					_fire_proj(4, 190.0, Vector2(facing_dir, -0.22), 22, -46.0, -14.0)
				_enter_state(BossState.IDLE, 0.45 if is_brutal_phase else 0.85)

		# --- TRANSISI DRAMATIS SAAT HP FASE 1 HABIS -> MASUK FASE BRUTAL! ---
		BossState.PHASE_TRANSITION:
			velocity.x = 0.0
			sub_timer -= delta
			if sub_timer <= 0.0:
				sub_timer = 0.35
				target_player.emit_signal("camera_shake_requested", 7.5)
				_play_sfx(sfx_erupt, 0.72)
			# Isi ulang HP bar secara dramatis selama transisi
			var progress := clampf(1.0 - (state_timer / 2.4), 0.0, 1.0)
			hp = maxi(1, int(brutal_max_hp * progress))
			emit_signal("boss_hp_changed", hp, brutal_max_hp)
			if state_timer <= 0.0:
				_finish_brutal_transformation()

		# --- 3 SKILL EKSKLUSIF FASE BRUTAL ---
		BossState.BRUTAL_ROOT_SWEEP:
			velocity.x = 0.0
			if state_timer <= 0.0:
				_spawn_root_wave(7, 46.0, 0.10)
				target_player.emit_signal("camera_shake_requested", 8.0)
				_enter_state(BossState.IDLE, 0.55)

		BossState.BRUTAL_METEOR_RAIN:
			velocity.x = 0.0
			sub_timer -= delta
			if sub_timer <= 0.0 and sub_count > 0:
				sub_count -= 1
				sub_timer = 0.20
				var drop_x := target_player.global_position.x + randf_range(-110.0, 110.0)
				var p := EnemyProjectile.new()
				p.vfx_col = 3 if (sub_count % 2 == 0) else 5
				p.speed = 190.0
				p.damage = 24
				p.direction = Vector2(randf_range(-0.18, 0.18), 1.0)
				p.global_position = Vector2(drop_x, 34.0)
				get_parent().add_child(p)
				_play_sfx(sfx_erupt, 1.45)
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, 0.5)

		BossState.BRUTAL_DOUBLE_CRUSH:
			if is_on_floor() and state_timer < 0.45:
				velocity.x = 0.0
				_deal_melee_damage(36, melee_range + 34.0)
				target_player.emit_signal("camera_shake_requested", 9.0)
				_spawn_root_at(global_position.x - 52.0, 0.0)
				_spawn_root_at(global_position.x, 0.05)
				_spawn_root_at(global_position.x + 52.0, 0.0)
				for dir_x in [-1.0, 1.0]:
					_fire_proj(3, 180.0, Vector2(dir_x, -0.12), 20, -24.0)
				if sub_count > 0:
					sub_count -= 1
					facing_dir = -1 if target_player.global_position.x < global_position.x else 1
					if sprite:
						sprite.flip_h = facing_dir > 0
					velocity.y = -360.0
					velocity.x = facing_dir * 185.0
					state_timer = 0.85
				else:
					_enter_state(BossState.IDLE, 0.55)

		BossState.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 22.0)
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, 0.25 if is_brutal_phase else 0.4)

func _choose_next_action(dist: float) -> void:
	facing_dir = -1 if target_player.global_position.x < global_position.x else 1
	if sprite:
		sprite.flip_h = facing_dir > 0
	var roll := randf()

	if is_brutal_phase:
		# Pola serangan cepat & brutal di Fase 2!
		if roll < 0.22:
			_enter_state(BossState.BRUTAL_ROOT_SWEEP, 0.50)
		elif roll < 0.42:
			sub_count = 6
			sub_timer = 0.05
			_enter_state(BossState.BRUTAL_METEOR_RAIN, 1.35)
		elif roll < 0.62:
			sub_count = 1 # 2x lompatan banting berturut-turut!
			velocity.y = -360.0
			velocity.x = facing_dir * 175.0
			_enter_state(BossState.BRUTAL_DOUBLE_CRUSH, 0.85)
		elif roll < 0.78:
			sub_count = 4
			sub_timer = 0.05
			_enter_state(BossState.DARK_ORB_BARRAGE, 0.85)
		elif roll < 0.90:
			_enter_state(BossState.SPORE_VOLLEY, 0.42)
		else:
			_enter_state(BossState.SCYTHE_THROW, 0.42)
		return

	# Pola Fase 1 (6 skill variatif sesuai jarak)
	if dist <= melee_range:
		if roll < 0.30:
			_enter_state(BossState.BASIC_SLAM, 0.52)
		elif roll < 0.55:
			velocity.y = -330.0
			velocity.x = facing_dir * 135.0
			_enter_state(BossState.BELLY_CRUSH, 0.78)
		elif roll < 0.78:
			_enter_state(BossState.ROOT_WINDUP, 0.55)
		else:
			_enter_state(BossState.SPORE_VOLLEY, 0.52)
	else:
		if roll < 0.24:
			_enter_state(BossState.ROOT_WINDUP, 0.55)
		elif roll < 0.44:
			_enter_state(BossState.SPORE_VOLLEY, 0.55)
		elif roll < 0.64:
			sub_count = 3
			sub_timer = 0.08
			_enter_state(BossState.DARK_ORB_BARRAGE, 0.95)
		elif roll < 0.80:
			_enter_state(BossState.SCYTHE_THROW, 0.52)
		elif roll < 0.92:
			velocity.y = -345.0
			velocity.x = facing_dir * 168.0
			_enter_state(BossState.BELLY_CRUSH, 0.85)
		else:
			_enter_state(BossState.WALK, 1.0)

func _start_brutal_phase_transition() -> void:
	if StoryState.pendant_seal and target_player:
		target_player.heal_hp(int(target_player.TIER_STATS[target_player.current_tier]["max_hp"] * 0.4))
		target_player.invuln_timer = 4.0
		target_player.emit_signal("status_toast", "The Pendant Seal pulses! You are healed and shielded.")
	is_brutal_phase = true
	max_hp = brutal_max_hp
	hp = 1
	velocity = Vector2.ZERO
	sub_timer = 0.0
	_enter_state(BossState.PHASE_TRANSITION, 2.4)
	_play_sfx(sfx_erupt, 0.65)
	if target_player:
		target_player.emit_signal("camera_shake_requested", 10.0)
		target_player.emit_signal("status_toast", "AKAR KUTUKAN MENGAMUK! LORD MALGOTH BANGKIT KE FASE BRUTAL!!")
	emit_signal("boss_engaged", "LORD MALGOTH UNBOUND — MURKA AKAR ABADI [FASE BRUTAL]", hp, brutal_max_hp)
	emit_signal("brutal_phase_started")
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg and dlg.has_method("start_dialogue"):
		if target_player:
			target_player.controls_locked = true
		dlg.start_dialogue("boss_malgoth_phase2")

func _finish_brutal_transformation() -> void:
	hp = brutal_max_hp
	emit_signal("boss_hp_changed", hp, brutal_max_hp)
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "scale", base_sprite_scale * 1.22, 0.35)
	# Ledakan pembuka: 4 akar di sekitar arena + langsung masuk mode agresif
	_spawn_root_wave(5, 58.0, 0.08)
	_enter_state(BossState.IDLE, 0.45)

func _enter_state(new_state: BossState, duration: float) -> void:
	state = new_state
	state_timer = duration

func _spawn_feed_node() -> void:
	var fn := BossDestructible.new()
	fn.kind = "FEED_NODE"
	fn.hp = 36
	fn.lifetime = 4.8
	fn.tint = Color(0.5, 1.25, 0.6)
	var offset_x := -120.0 if global_position.x > 460.0 else 120.0
	fn.global_position = Vector2(clampf(global_position.x + offset_x, 90.0, 840.0), global_position.y)
	fn.destroyed.connect(func(_n):
		if state != BossState.DEAD:
			hp = maxi(1, hp - 30)
			emit_signal("boss_hp_changed", hp, max_hp)
			if target_player:
				target_player.emit_signal("status_toast", "Feeding Root severed! Malgoth starves (-30 HP)!")
	)
	fn.expired.connect(func(_n):
		if state != BossState.DEAD and not is_brutal_phase:
			hp = mini(max_hp, hp + 55)
			emit_signal("boss_hp_changed", hp, max_hp)
			if target_player:
				target_player.emit_signal("status_toast", "Malgoth devoured a Feeding Root (+55 HP)! Cut them first!")
	)
	get_parent().add_child(fn)
	active_feed_node = fn

func _spawn_root_at(x_pos: float, delay_sec: float = 0.0) -> void:
	if root_spike_scene == null:
		return
	var root := root_spike_scene.instantiate()
	root.global_position = Vector2(x_pos, global_position.y)
	if delay_sec > 0.0 and root.has_method("set_delay"):
		root.set_delay(delay_sec)
	get_parent().add_child(root)

func _spawn_targeted_roots(count: int) -> void:
	if target_player == null:
		return
	for i in range(count):
		var offset_x := (i - (count - 1) * 0.5) * 44.0
		_spawn_root_at(target_player.global_position.x + offset_x, i * 0.06)

func _spawn_root_wave(count: int, spacing: float, step_delay: float = 0.12) -> void:
	for i in range(1, count + 1):
		_spawn_root_at(global_position.x + facing_dir * i * spacing, i * step_delay)

func _fire_proj(vfx_col: int, spd: float, dir_vec: Vector2, dmg: int, y_off: float = -34.0, spin: float = 0.0) -> void:
	var p := EnemyProjectile.new()
	p.vfx_col = vfx_col
	p.speed = spd
	p.damage = dmg
	p.direction = dir_vec
	p.spin_speed = spin
	p.global_position = global_position + Vector2(facing_dir * 22.0, y_off)
	get_parent().add_child(p)

func _deal_melee_damage(amount: int, hit_radius: float) -> void:
	if target_player and target_player.global_position.distance_to(global_position) <= hit_radius:
		target_player.take_damage(amount, facing_dir)

func take_damage(amount: int, _knockback_dir: int = 0) -> void:
	if state == BossState.DEAD or state == BossState.PHASE_TRANSITION:
		return
	if state == BossState.DORMANT:
		_engage_boss()
	hp = maxi(0, hp - amount)
	hurt_flash = 0.14
	emit_signal("boss_hp_changed", hp, max_hp)

	if hp <= 0:
		if not is_brutal_phase:
			# Darah Fase 1 habis -> BANGKIT KE FASE BRUTAL!
			_start_brutal_phase_transition()
			return
		# Darah Fase Brutal habis -> benar-benar kalah!
		state = BossState.DEAD
		_update_boss_frame()
		emit_signal("boss_defeated")
	elif state == BossState.IDLE or state == BossState.WALK:
		_enter_state(BossState.HURT, 0.18 if is_brutal_phase else 0.22)

func _update_boss_frame() -> void:
	if not sprite or sprite.hframes < 4 or sprite.vframes < 2:
		return
	match state:
		BossState.DORMANT, BossState.IDLE: sprite.frame_coords = Vector2i(0, 0)
		BossState.WALK: sprite.frame_coords = Vector2i(1, 0)
		BossState.BASIC_SLAM, BossState.SCYTHE_THROW: sprite.frame_coords = Vector2i(2, 0)
		BossState.BELLY_CRUSH, BossState.BRUTAL_DOUBLE_CRUSH: sprite.frame_coords = Vector2i(3, 0)
		BossState.ROOT_WINDUP, BossState.PHASE_TRANSITION, BossState.BRUTAL_METEOR_RAIN: sprite.frame_coords = Vector2i(0, 1)
		BossState.ROOT_CAST, BossState.BRUTAL_ROOT_SWEEP: sprite.frame_coords = Vector2i(1, 1)
		BossState.SPORE_VOLLEY, BossState.DARK_ORB_BARRAGE: sprite.frame_coords = Vector2i(2, 1)
		BossState.HURT, BossState.DEAD: sprite.frame_coords = Vector2i(3, 1)
