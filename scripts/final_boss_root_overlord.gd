extends CharacterBody2D
class_name FinalBossRootOverlord

## Final Villain: Lord Malgoth, The Root-Gorged Sovereign
## ============================================================================
## - White Flash Telegraph = Riposte-able; Red Flash Telegraph = Unblockable (Jump/Backdash!)
## - StatusEffectComponent: Stagger gauge, Kin vulnerability to Pendant Sear, Ice Spear Chill
## - Phase 1 (500 HP): 6 Moves + Feeding Root Nodes + Sap Hunger Leech
## - Phase 2 (450 HP): Brutal Unbound + Pendant Seal Pulse + Swallow/Meteor/Double Crush
## - Phase 3 (< 35% HP in Phase 2): Hollow Throne — faster arena roots + 14-Name Invocation Stagger!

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
	BRUTAL_SWALLOW,
	HURT,
	KNEELING,
	DEAD
}

signal boss_engaged(boss_name: String, current_hp: int, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
signal brutal_phase_started
signal boss_defeated

@export var phase1_max_hp: int = 500
@export var brutal_max_hp: int = 450
@export var move_speed: float = 68.0
@export var gravity: float = 950.0
@export var melee_range: float = 76.0
@export var auto_engage_distance: float = 260.0
@export var root_spike_scene: PackedScene

@onready var sprite: Sprite2D = $Sprite2D

var sfx_erupt: AudioStream
var sfx_hurt: AudioStream
var sfx_player: AudioStreamPlayer
var status_comp: StatusEffectComponent

var max_hp: int = 500
var hp: int = 500
var state: BossState = BossState.DORMANT
var state_timer: float = 1.0
var sub_timer: float = 0.0
var sub_count: int = 0
var hurt_flash: float = 0.0
var flash_color: Color = Color(1, 1, 1, 0)
var aura_time: float = 0.0
var target_player: HeroPlayer = null
var facing_dir: int = -1
var is_brutal_phase: bool = false
var is_hollow_phase: bool = false
var base_sprite_scale: Vector2 = Vector2(0.32, 0.32)
var base_sprite_y: float = -52.0
var was_on_floor: bool = true
var ghost_cd: float = 0.0
var hunger_heal_cd: float = 2.0
var feed_node_cd: float = 6.5
var active_feed_node: BossDestructible = null
var name_stagger_used: bool = false
var finish_label: Label = null

func _ready() -> void:
	max_hp = phase1_max_hp
	hp = max_hp
	root_spike_scene = load("res://scenes/root_spike.tscn")
	sfx_erupt = load("res://assets/audio/sfx_root_erupt.wav")
	sfx_hurt = load("res://assets/audio/sfx_player_hurt.wav")
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -4.0
	add_child(sfx_player)

	status_comp = StatusEffectComponent.new()
	status_comp.is_kin = true
	status_comp.stagger_threshold = 130.0
	status_comp.stun_duration_s = 1.8
	add_child(status_comp)
	status_comp.staggered.connect(func():
		if target_player:
			target_player.emit_signal("status_toast", "MALGOTH STAGGERED! (+50% Damage!)")
			target_player.emit_signal("camera_shake_requested", 6.0)
	)

	if sprite:
		base_sprite_scale = sprite.scale
		base_sprite_y = sprite.position.y

func _play_sfx(stream: AudioStream, pitch: float = 1.0) -> void:
	if sfx_player and stream:
		sfx_player.stream = stream
		sfx_player.pitch_scale = pitch
		sfx_player.play()

func _physics_process(delta: float) -> void:
	aura_time += delta
	if state == BossState.DEAD:
		return

	if status_comp:
		status_comp.tick(delta)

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

	if state == BossState.KNEELING:
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		if finish_label:
			finish_label.modulate.a = 0.55 + 0.45 * sin(aura_time * 10.0)
		move_and_slide()
		_update_boss_frame(delta)
		return

	if status_comp and status_comp.is_stunned():
		velocity.x = move_toward(velocity.x, 0.0, 320.0 * delta)
		move_and_slide()
		_update_boss_frame(delta)
		return

	var chill_mult := 0.58 if (status_comp and status_comp.is_frozen()) else 1.0
	var dt := delta * chill_mult
	state_timer -= dt

	if not is_brutal_phase and state != BossState.PHASE_TRANSITION:
		feed_node_cd -= dt
		if feed_node_cd <= 0.0 and not is_instance_valid(active_feed_node):
			feed_node_cd = 9.0
			_spawn_feed_node()
		if StoryState.red_hp >= 10:
			hunger_heal_cd -= dt
			if hunger_heal_cd <= 0.0:
				hunger_heal_cd = 2.5
				var heal_amt := int(StoryState.red_hp / 5.0)
				hp = mini(max_hp, hp + heal_amt)
				emit_signal("boss_hp_changed", hp, max_hp)

	_process_state(dt, dist, chill_mult)
	move_and_slide()
	_update_boss_frame(delta)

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
	elif flash_color.a > 0.5:
		var p := 0.5 + 0.5 * sin(aura_time * 36.0)
		sprite.modulate = Color(1, 1, 1, 1).lerp(flash_color, 0.45 + 0.55 * p)
	elif status_comp and status_comp.is_stunned():
		sprite.modulate = Color(0.75, 0.92, 1.4, 1.0)
	elif status_comp and status_comp.is_frozen():
		sprite.modulate = Color(0.55, 0.92, 1.35, 1.0)
	elif is_hollow_phase:
		var glow := 0.5 + 0.5 * sin(aura_time * 12.0)
		sprite.modulate = Color(1.32 + glow * 0.2, 0.72, 0.72, 1.0)
	elif is_brutal_phase:
		var glow := 0.5 + 0.5 * sin(aura_time * 8.0)
		sprite.modulate = Color(1.22 + glow * 0.16, 0.88 + glow * 0.30, 0.82, 1.0)
	else:
		sprite.modulate = Color(1, 1, 1, 1)

func _engage_boss() -> void:
	state = BossState.IDLE
	state_timer = 0.9
	emit_signal("boss_engaged", "LORD MALGOTH, THE ROOT-GORGED SOVEREIGN", hp, max_hp)
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg and dlg.has_method("start_dialogue"):
		dlg.start_dialogue("boss_malgoth_intro")

func _set_telegraph(white_parryable: bool) -> void:
	flash_color = Color(1.85, 1.85, 2.0, 1.0) if white_parryable else Color(1.95, 0.35, 0.35, 1.0)

func _clear_telegraph() -> void:
	flash_color = Color(1, 1, 1, 0)

func _process_state(delta: float, dist: float, chill_mult: float) -> void:
	if state in [BossState.IDLE, BossState.WALK]:
		facing_dir = -1 if target_player.global_position.x < global_position.x else 1
		if sprite:
			sprite.flip_h = facing_dir > 0

	var spd_phase := 1.85 if is_hollow_phase else (1.55 if is_brutal_phase else 1.0)
	var idle_gap := 0.28 if is_hollow_phase else (0.45 if is_brutal_phase else 0.82)

	match state:
		BossState.IDLE:
			_clear_telegraph()
			velocity.x = 0.0
			if state_timer <= 0.0:
				_choose_next_action(dist)

		BossState.WALK:
			_clear_telegraph()
			velocity.x = facing_dir * move_speed * spd_phase * chill_mult
			if dist <= melee_range or state_timer <= 0.0:
				_choose_next_action(dist)

		BossState.BASIC_SLAM:
			velocity.x = 0.0
			if state_timer > 0.14:
				_set_telegraph(true)
			else:
				_clear_telegraph()
			if state_timer <= 0.0:
				_deal_melee_damage(32 if is_brutal_phase else 24, melee_range + 20.0)
				target_player.emit_signal("camera_shake_requested", 5.5)
				if is_brutal_phase:
					_fire_proj(3, 195.0, Vector2(facing_dir, 0.0), 22)
				_enter_state(BossState.IDLE, idle_gap)

		BossState.BELLY_CRUSH:
			_set_telegraph(false)
			if is_on_floor() and state_timer < 0.42:
				_clear_telegraph()
				velocity.x = 0.0
				_deal_melee_damage(36 if is_brutal_phase else 28, melee_range + 34.0)
				target_player.emit_signal("camera_shake_requested", 8.0)
				_spawn_root_at(global_position.x - 46.0, 0.05)
				_spawn_root_at(global_position.x + 46.0, 0.05)
				_enter_state(BossState.IDLE, idle_gap)

		BossState.ROOT_WINDUP:
			_set_telegraph(false)
			velocity.x = 0.0
			if state_timer <= 0.0:
				_clear_telegraph()
				_enter_state(BossState.ROOT_CAST, 0.65)
				_spawn_targeted_roots(4 if is_hollow_phase else (3 if is_brutal_phase else 2))

		BossState.ROOT_CAST:
			_clear_telegraph()
			velocity.x = 0.0
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, idle_gap)

		BossState.SPORE_VOLLEY:
			velocity.x = 0.0
			if state_timer > 0.16:
				_set_telegraph(false)
			else:
				_clear_telegraph()
			if state_timer <= 0.0:
				var angles := [-0.36, -0.14, 0.08, 0.28] if is_brutal_phase else [-0.26, 0.0, 0.24]
				for a in angles:
					_fire_proj(5, 165.0 if is_brutal_phase else 140.0, Vector2(facing_dir, a), 20 if is_brutal_phase else 16)
				_play_sfx(sfx_erupt, 1.25)
				_enter_state(BossState.IDLE, idle_gap)

		BossState.DARK_ORB_BARRAGE:
			_clear_telegraph()
			velocity.x = 0.0
			sub_timer -= delta
			if sub_timer <= 0.0 and sub_count > 0:
				sub_count -= 1
				sub_timer = 0.16 if is_hollow_phase else (0.19 if is_brutal_phase else 0.26)
				var y_off := -18.0 if (sub_count % 2 == 0) else -44.0
				_fire_proj(3, 200.0 if is_brutal_phase else 165.0, Vector2(facing_dir, 0.0), 22 if is_brutal_phase else 17, y_off)
				_play_sfx(sfx_hurt, 1.4)
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, idle_gap)

		BossState.SCYTHE_THROW:
			velocity.x = 0.0
			if state_timer > 0.15:
				_set_telegraph(true)
			else:
				_clear_telegraph()
			if state_timer <= 0.0:
				_fire_proj(4, 215.0 if is_brutal_phase else 175.0, Vector2(facing_dir, -0.04), 24 if is_brutal_phase else 18, -28.0, 14.0)
				if is_brutal_phase:
					_fire_proj(4, 190.0, Vector2(facing_dir, -0.22), 22, -46.0, -14.0)
				_enter_state(BossState.IDLE, idle_gap)

		BossState.PHASE_TRANSITION:
			_clear_telegraph()
			velocity.x = 0.0
			sub_timer -= delta
			if sub_timer <= 0.0:
				sub_timer = 0.35
				target_player.emit_signal("camera_shake_requested", 7.5)
				_play_sfx(sfx_erupt, 0.72)
			var progress := clampf(1.0 - (state_timer / 2.4), 0.0, 1.0)
			hp = maxi(1, int(brutal_max_hp * progress))
			emit_signal("boss_hp_changed", hp, brutal_max_hp)
			if state_timer <= 0.0:
				_finish_brutal_transformation()

		BossState.BRUTAL_ROOT_SWEEP:
			if state_timer > 0.16:
				_set_telegraph(false)
			else:
				_clear_telegraph()
			velocity.x = 0.0
			if state_timer <= 0.0:
				_spawn_root_wave(8 if is_hollow_phase else 7, 46.0, 0.09)
				target_player.emit_signal("camera_shake_requested", 8.0)
				_enter_state(BossState.IDLE, idle_gap)

		BossState.BRUTAL_METEOR_RAIN:
			_clear_telegraph()
			velocity.x = 0.0
			sub_timer -= delta
			if sub_timer <= 0.0 and sub_count > 0:
				sub_count -= 1
				sub_timer = 0.18
				var drop_x := target_player.global_position.x + randf_range(-115.0, 115.0)
				var p := EnemyProjectile.new()
				p.vfx_col = 3 if (sub_count % 2 == 0) else 5
				p.speed = 195.0
				p.damage = 24
				p.direction = Vector2(randf_range(-0.18, 0.18), 1.0)
				p.global_position = Vector2(drop_x, 34.0)
				get_parent().add_child(p)
				_play_sfx(sfx_erupt, 1.45)
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, idle_gap)

		BossState.BRUTAL_DOUBLE_CRUSH:
			_set_telegraph(false)
			if is_on_floor() and state_timer < 0.45:
				_clear_telegraph()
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
					_enter_state(BossState.IDLE, idle_gap)

		BossState.BRUTAL_SWALLOW:
			velocity.x = 0.0
			if state_timer > 0.22:
				_set_telegraph(true)
			else:
				_clear_telegraph()
			if state_timer <= 0.0:
				var pull_dir := -1 if target_player.global_position.x > global_position.x else 1
				target_player.velocity.x = pull_dir * 180.0
				if global_position.distance_to(target_player.global_position) <= 135.0:
					target_player.take_damage(38, facing_dir)
				BossAttackVFX.spawn_shockwave(get_parent(), global_position, -1, 22, 230.0, Color(0.55, 1.0, 0.65))
				BossAttackVFX.spawn_shockwave(get_parent(), global_position, 1, 22, 230.0, Color(0.55, 1.0, 0.65))
				_enter_state(BossState.IDLE, idle_gap)

		BossState.HURT:
			_clear_telegraph()
			velocity.x = move_toward(velocity.x, 0.0, 22.0)
			if state_timer <= 0.0:
				_enter_state(BossState.IDLE, 0.25 if is_brutal_phase else 0.4)

func _choose_next_action(dist: float) -> void:
	facing_dir = -1 if target_player.global_position.x < global_position.x else 1
	if sprite:
		sprite.flip_h = facing_dir > 0
	var roll := randf()

	if is_brutal_phase:
		if roll < 0.18:
			_enter_state(BossState.BRUTAL_ROOT_SWEEP, 0.50)
		elif roll < 0.35:
			sub_count = 6
			sub_timer = 0.05
			_enter_state(BossState.BRUTAL_METEOR_RAIN, 1.35)
		elif roll < 0.52:
			sub_count = 1
			velocity.y = -360.0
			velocity.x = facing_dir * 175.0
			_enter_state(BossState.BRUTAL_DOUBLE_CRUSH, 0.85)
		elif roll < 0.68:
			_enter_state(BossState.BRUTAL_SWALLOW, 0.62)
		elif roll < 0.82:
			sub_count = 4
			sub_timer = 0.05
			_enter_state(BossState.DARK_ORB_BARRAGE, 0.85)
		elif roll < 0.91:
			_enter_state(BossState.SPORE_VOLLEY, 0.42)
		else:
			_enter_state(BossState.SCYTHE_THROW, 0.42)
		return

	if dist <= melee_range:
		if roll < 0.30:
			_enter_state(BossState.BASIC_SLAM, 0.54)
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
		var eff_max := StoryState.get_effective_max_hp(target_player.TIER_STATS[target_player.current_tier]["max_hp"])
		target_player.heal_hp(int(eff_max * 0.4))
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
		target_player.emit_signal("status_toast", "MALGOTH UNBOUND — PHASE 2: SOVEREIGN OF THORNS!")
	emit_signal("boss_engaged", "LORD MALGOTH UNBOUND — SOVEREIGN OF THORNS [PHASE 2]", hp, brutal_max_hp)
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
		tw.tween_property(sprite, "scale", base_sprite_scale * 1.18, 0.35)
	_spawn_root_wave(5, 58.0, 0.08)
	_enter_state(BossState.IDLE, 0.45)

func _enter_hollow_throne_phase() -> void:
	is_hollow_phase = true
	BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(0.55, 1.0, 0.65))
	emit_signal("boss_engaged", "LORD MALGOTH — PHASE 3: HOLLOW THRONE", hp, max_hp)
	if target_player:
		target_player.emit_signal("camera_shake_requested", 8.5)
		if StoryState.get_submitted_name_notes_count() >= StoryState.name_note_total and not name_stagger_used:
			name_stagger_used = true
			if status_comp:
				status_comp.force_stagger(2.6)
			target_player.emit_signal("status_toast", "HOLLOW THRONE! The 14 Names echo through the roots — Malgoth STAGGERED!")
		else:
			target_player.emit_signal("status_toast", "PHASE 3: HOLLOW THRONE — Watch the floor & Riposte!")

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

func apply_freeze(duration: float) -> void:
	if status_comp:
		status_comp.apply_freeze(duration * 0.75)

func apply_sear_impact() -> void:
	if is_instance_valid(active_feed_node):
		active_feed_node.take_damage(999, 0)
	if status_comp:
		status_comp.add_stagger(55.0)

func force_whistle_stagger(duration: float = 2.2) -> void:
	if status_comp:
		status_comp.force_stagger(duration)

func take_damage(amount: int, _knockback_dir: int = 0) -> void:
	if state == BossState.DEAD or state == BossState.PHASE_TRANSITION:
		return
	if state == BossState.KNEELING:
		hp = 0
		state = BossState.DEAD
		if finish_label:
			finish_label.queue_free()
		BossAttackVFX.spawn_warp_burst(get_parent(), global_position, Color(0.55, 1.0, 0.72))
		emit_signal("boss_hp_changed", 0, max_hp)
		_update_boss_frame(0.016)
		emit_signal("boss_defeated")
		return
	if state == BossState.DORMANT:
		_engage_boss()

	var mult := status_comp.get_damage_taken_mult() if status_comp else 1.0
	var final_dmg := int(amount * mult)
	if status_comp:
		status_comp.add_stagger(18.0 if (target_player and target_player.riposte_active) else 9.0)
	if target_player and target_player.riposte_active and flash_color.a > 0.5 and flash_color.b > 1.5:
		final_dmg = int(final_dmg * 1.45)
		if status_comp:
			status_comp.add_stagger(40.0)
		target_player.emit_signal("status_toast", "RIPOSTE COUNTER ON MALGOTH!")

	hp = maxi(0, hp - final_dmg)
	hurt_flash = 0.14
	emit_signal("boss_hp_changed", hp, max_hp)

	if is_brutal_phase and not is_hollow_phase and hp > 0 and hp <= int(brutal_max_hp * 0.35):
		_enter_hollow_throne_phase()

	if hp <= 0:
		if not is_brutal_phase:
			_start_brutal_phase_transition()
			return
		hp = 1
		state = BossState.KNEELING
		velocity = Vector2.ZERO
		_clear_telegraph()
		emit_signal("boss_hp_changed", 1, max_hp)
		finish_label = Label.new()
		finish_label.text = "[J] FORECLOSE!"
		finish_label.position = Vector2(-38, -94)
		finish_label.add_theme_font_size_override("font_size", 10)
		finish_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
		finish_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		add_child(finish_label)
		if target_player:
			target_player.emit_signal("status_toast", "MALGOTH BROKEN! Strike [J] to claim the Throne!")
	elif state == BossState.IDLE or state == BossState.WALK:
		_enter_state(BossState.HURT, 0.18 if is_brutal_phase else 0.22)

func _update_boss_frame(delta: float = 0.016) -> void:
	if not sprite or sprite.hframes < 4 or sprite.vframes < 2:
		return
	match state:
		BossState.DORMANT, BossState.IDLE: sprite.frame_coords = Vector2i(0, 0)
		BossState.WALK: sprite.frame_coords = Vector2i(int(aura_time * 5.0) % 2, 0)
		BossState.BASIC_SLAM, BossState.SCYTHE_THROW: sprite.frame_coords = Vector2i(2, 0)
		BossState.BELLY_CRUSH, BossState.BRUTAL_DOUBLE_CRUSH: sprite.frame_coords = Vector2i(3, 0)
		BossState.ROOT_WINDUP, BossState.PHASE_TRANSITION, BossState.BRUTAL_METEOR_RAIN, BossState.BRUTAL_SWALLOW: sprite.frame_coords = Vector2i(0, 1)
		BossState.ROOT_CAST, BossState.BRUTAL_ROOT_SWEEP: sprite.frame_coords = Vector2i(1, 1)
		BossState.SPORE_VOLLEY, BossState.DARK_ORB_BARRAGE: sprite.frame_coords = Vector2i(2, 1)
		BossState.HURT, BossState.KNEELING, BossState.DEAD: sprite.frame_coords = Vector2i(3, 1)

	var cur_base := base_sprite_scale * (1.22 if is_hollow_phase else (1.15 if is_brutal_phase else 1.0))
	var target_sx := cur_base.x
	var target_sy := cur_base.y
	var target_rot := 0.0
	var y_off := 0.0

	if state == BossState.DEAD:
		target_sy = cur_base.y * 0.72
		target_sx = cur_base.x * 1.18
	elif state == BossState.KNEELING:
		target_sx = cur_base.x * 1.12
		target_sy = cur_base.y * 0.78
		target_rot = sin(aura_time * 12.0) * 4.0
	elif not is_on_floor():
		target_sx = cur_base.x * 0.88
		target_sy = cur_base.y * 1.14
		target_rot = facing_dir * 8.0
		ghost_cd -= delta
		if ghost_cd <= 0.0:
			ghost_cd = 0.06
			var g := VfxOneShot.new()
			g.texture = sprite.texture
			g.hframes = sprite.hframes
			g.vframes = sprite.vframes
			g.frame_coords = sprite.frame_coords
			g.flip_h = sprite.flip_h
			g.scale = sprite.scale
			g.global_position = sprite.global_position
			g.modulate = Color(0.45, 0.95, 0.55, 0.4)
			g.lifetime = 0.22
			g.grow_rate = 0.0
			get_parent().add_child(g)
	elif not was_on_floor:
		sprite.scale = Vector2(cur_base.x * 1.28, cur_base.y * 0.74)
	elif state in [BossState.BASIC_SLAM, BossState.ROOT_WINDUP, BossState.SCYTHE_THROW, BossState.SPORE_VOLLEY, BossState.BRUTAL_SWALLOW]:
		target_sx = cur_base.x * 1.10
		target_sy = cur_base.y * 0.90
		target_rot = -facing_dir * 6.0
	elif state in [BossState.ROOT_CAST, BossState.BRUTAL_ROOT_SWEEP]:
		target_sx = cur_base.x * 0.90
		target_sy = cur_base.y * 1.12
		target_rot = facing_dir * 8.0
	elif state == BossState.WALK:
		var stomp := absf(sin(aura_time * 8.0))
		y_off = -stomp * 4.5
		target_rot = facing_dir * (3.0 + stomp * 3.0)
	else:
		var breath := sin(aura_time * (5.0 if is_brutal_phase else 3.0))
		target_sx = cur_base.x * (1.0 + breath * 0.03)
		target_sy = cur_base.y * (1.0 - breath * 0.03)

	sprite.scale = sprite.scale.lerp(Vector2(target_sx, target_sy), delta * 14.0)
	sprite.rotation_degrees = lerpf(sprite.rotation_degrees, target_rot, delta * 14.0)
	sprite.position.y = lerpf(sprite.position.y, base_sprite_y + y_off, delta * 16.0)
	was_on_floor = is_on_floor()
