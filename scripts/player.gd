extends CharacterBody2D
class_name HeroPlayer

## Karakter Utama Kael — Castlevania: Rise from Rags
## Mendukung 3 Tier Armor, Crouch, Backdash (+Afterimage), Double Jump (Tier 3),
## Slash VFX, Potion Healing, Ekonomi Koin, dan Interaksi NPC!

enum GearTier {
	POOR_PEASANT = 0,
	ADVENTURER = 1,
	GOTHIC_PALADIN = 2
}

const TIER_STATS := {
	GearTier.POOR_PEASANT: {
		"name": "Tier 1: Ragged Peasant",
		"weapon": "Ranting Kayu",
		"max_hp": 70,
		"damage": 12,
		"defense": 0,
		"speed": 130.0,
		"jump_velocity": -315.0,
		"attack_range": 28.0,
		"upgrade_cost": 45
	},
	GearTier.ADVENTURER: {
		"name": "Tier 2: Iron Adventurer",
		"weapon": "Pedang Baja",
		"max_hp": 135,
		"damage": 26,
		"defense": 5,
		"speed": 150.0,
		"jump_velocity": -335.0,
		"attack_range": 38.0,
		"upgrade_cost": 120
	},
	GearTier.GOTHIC_PALADIN: {
		"name": "Tier 3: Gothic Paladin",
		"weapon": "Greatsword Suci",
		"max_hp": 240,
		"damage": 52,
		"defense": 14,
		"speed": 172.0,
		"jump_velocity": -355.0,
		"attack_range": 52.0,
		"upgrade_cost": 0
	}
}

signal tier_changed(new_tier: GearTier, tier_name: String)
signal hp_changed(current_hp: int, max_hp: int)
signal gold_changed(total_gold: int)
signal potions_changed(total_potions: int)
signal status_toast(message: String)
signal player_died
signal camera_shake_requested(intensity: float)

@export var current_tier: GearTier = GearTier.POOR_PEASANT
@export var gravity: float = 940.0

@onready var sprite_main: Sprite2D = $Sprite2D
@onready var sprite_extra: Sprite2D = $SpriteExtra
@onready var attack_area: Area2D = $AttackArea
@onready var interact_area: Area2D = $InteractArea

var vfx_tex: Texture2D
var sfx_slash: AudioStream
var sfx_hit: AudioStream
var sfx_jump: AudioStream
var sfx_dash: AudioStream
var sfx_coin: AudioStream
var sfx_upgrade: AudioStream
var sfx_hurt: AudioStream

var sfx_player: AudioStreamPlayer

var hp: int = 70
var gold: int = 0
var potions: int = 1
var facing_dir: int = 1
var is_attacking: bool = false
var is_crouching: bool = false
var is_backdashing: bool = false
var is_dead: bool = false
var controls_locked: bool = false
var cheat_god_mode: bool = false
var cheat_buffer: String = ""
var cheat_reset_timer: float = 0.0

var attack_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var hurt_timer: float = 0.0
var invuln_timer: float = 0.0
var slow_timer: float = 0.0
var drop_through_timer: float = 0.0
var anim_timer: float = 0.0
var was_on_floor: bool = true
var dust_timer: float = 0.0
var base_sprite_scale: Vector2 = Vector2.ONE
var jumps_remaining: int = 1
var hit_targets_this_swing: Array = []
var checkpoint_position: Vector2 = Vector2(88, 224)
var riposte_timer: float = 0.0
var riposte_active: bool = false
var is_plunging: bool = false
var leaf_pool: int = 0
var leaf_tick: float = 0.0

func _ready() -> void:
	floor_snap_length = 8.0
	floor_max_angle = deg_to_rad(52.0)
	checkpoint_position = global_position
	vfx_tex = load("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
	sfx_slash = load("res://assets/audio/sfx_sword_slash.wav")
	sfx_hit = load("res://assets/audio/sfx_hit_impact.wav")
	sfx_jump = load("res://assets/audio/sfx_jump.wav")
	sfx_dash = load("res://assets/audio/sfx_backdash.wav")
	sfx_coin = load("res://assets/audio/sfx_coin_pickup.wav")
	sfx_upgrade = load("res://assets/audio/sfx_upgrade_fanfare.wav")
	sfx_hurt = load("res://assets/audio/sfx_player_hurt.wav")
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -5.0
	add_child(sfx_player)
	if sprite_main:
		base_sprite_scale = sprite_main.scale
	apply_tier(current_tier, true)
	emit_signal("gold_changed", gold)
	emit_signal("potions_changed", potions)

func _play_sfx(stream: AudioStream, pitch_var: float = 0.06) -> void:
	if sfx_player and stream:
		sfx_player.stream = stream
		sfx_player.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
		sfx_player.play()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ch := ""
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
			ch = str(event.keycode - KEY_0)
		elif event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9:
			ch = str(event.keycode - KEY_KP_0)
		if ch != "":
			cheat_buffer = (cheat_buffer + ch).right(4)
			cheat_reset_timer = 2.5
			if cheat_buffer == "1945":
				cheat_buffer = ""
				_toggle_cheat_1945()

func _toggle_cheat_1945() -> void:
	cheat_god_mode = not cheat_god_mode
	if cheat_god_mode:
		StoryState.cheat_1945_used = true
		is_dead = false
		slow_timer = 0.0
		gold += 1945
		potions += 19
		emit_signal("gold_changed", gold)
		emit_signal("potions_changed", potions)
		apply_tier(GearTier.GOTHIC_PALADIN, true)
		_play_sfx(sfx_upgrade, 0.0)
		emit_signal("camera_shake_requested", 6.0)
		emit_signal("tier_changed", current_tier, "Tier 3: Gothic Paladin [1945]")
		emit_signal("status_toast", "CHEAT 1945 AKTIF! Mode Kebal, Paladin Max, 3x Damage, +1945 Gold & +19 Potion!")
	else:
		emit_signal("tier_changed", current_tier, TIER_STATS[current_tier]["name"])
		emit_signal("status_toast", "CHEAT 1945 NONAKTIF! Kembali ke mode normal.")

func _physics_process(delta: float) -> void:
	var stats: Dictionary = TIER_STATS[current_tier]
	if cheat_reset_timer > 0.0:
		cheat_reset_timer -= delta
		if cheat_reset_timer <= 0.0:
			cheat_buffer = ""

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		jumps_remaining = 2 if current_tier == GearTier.GOTHIC_PALADIN else 1

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 20.0)
		move_and_slide()
		_update_visuals(delta)
		return

	if slow_timer > 0.0:
		slow_timer -= delta
	if dash_cooldown > 0.0:
		dash_cooldown -= delta
	if hurt_timer > 0.0:
		hurt_timer -= delta
	if invuln_timer > 0.0:
		invuln_timer -= delta
	if drop_through_timer > 0.0:
		drop_through_timer -= delta
		if drop_through_timer <= 0.0:
			set_collision_mask_value(2, true)

	if controls_locked:
		velocity.x = move_toward(velocity.x, 0.0, 25.0)
		move_and_slide()
		_update_visuals(delta)
		return

	# Tombol U untuk uji coba upgrade tier instan
	if Input.is_action_just_pressed("upgrade_tier"):
		cycle_tier()

	# Tombol H/Q untuk minum Potion penyembuh
	if Input.is_action_just_pressed("heal"):
		use_potion()

	# Tombol E/F untuk bicara dengan NPC Pembantu terdekat
	if Input.is_action_just_pressed("interact"):
		_try_interact()

	if InputMap.has_action("leaf") and Input.is_action_just_pressed("leaf"):
		use_leaf()
	if riposte_timer > 0.0:
		riposte_timer -= delta
	if leaf_pool > 0:
		leaf_tick -= delta
		if leaf_tick <= 0.0:
			leaf_tick = 0.4
			var step := mini(leaf_pool, 6)
			leaf_pool -= step
			var mh: int = TIER_STATS[current_tier]["max_hp"]
			hp = mini(mh, hp + step)
			emit_signal("hp_changed", hp, mh)

	# Plunge strike skill (airborne + crouch)
	if StoryState.has_skill("plunge") and not is_on_floor() and not is_plunging and Input.is_action_just_pressed("crouch"):
		is_plunging = true
	if is_plunging:
		velocity.x = 0.0
		velocity.y = 520.0
		if is_on_floor():
			_plunge_impact()
		move_and_slide()
		_update_visuals(delta)
		return

	if is_backdashing:
		dash_timer -= delta
		velocity.x = -facing_dir * 265.0
		velocity.y = 0.0
		if int(dash_timer * 60.0) % 4 == 0:
			_spawn_afterimage()
		if dash_timer <= 0.0:
			is_backdashing = false
			if StoryState.has_skill("riposte"):
				riposte_timer = 0.7
	elif is_attacking:
		attack_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 18.0)
		_check_attack_hits()
		if attack_timer <= 0.0:
			is_attacking = false
			riposte_active = false
			if attack_area:
				attack_area.monitoring = false
	elif hurt_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 8.0)
	else:
		var dir := Input.get_axis("move_left", "move_right")
		is_crouching = Input.is_action_pressed("crouch") and is_on_floor() and absf(dir) < 0.1

		if is_crouching:
			velocity.x = 0.0
		else:
			var speed_mult := 0.45 if slow_timer > 0.0 else 1.0
			velocity.x = dir * stats["speed"] * speed_mult
			if dir != 0:
				facing_dir = signi(int(dir))

		if Input.is_action_just_pressed("backdash") and dash_cooldown <= 0.0:
			_start_backdash()
		elif Input.is_action_just_pressed("jump") and is_crouching and is_on_floor():
			# Turun menembus platform one-way (S + Space khas Castlevania SotN!)
			set_collision_mask_value(2, false)
			drop_through_timer = 0.20
			position.y += 2.0
			is_crouching = false
		elif Input.is_action_just_pressed("jump") and jumps_remaining > 0:
			velocity.y = stats["jump_velocity"]
			jumps_remaining -= 1
			is_crouching = false
			_play_sfx(sfx_jump)
		elif Input.is_action_just_pressed("attack"):
			_start_attack()

	move_and_slide()
	_update_visuals(delta)

func _start_backdash() -> void:
	is_backdashing = true
	is_crouching = false
	var longer := StoryState.has_skill("long_backdash")
	dash_timer = 0.32 if longer else 0.20
	dash_cooldown = 0.50
	invuln_timer = maxf(invuln_timer, 0.5 if longer else 0.24)
	_play_sfx(sfx_dash)
	_spawn_afterimage()

func _start_attack() -> void:
	is_attacking = true
	is_crouching = false
	attack_timer = 0.26
	hit_targets_this_swing.clear()
	_play_sfx(sfx_slash)
	if riposte_timer > 0.0 and StoryState.has_skill("riposte"):
		riposte_active = true
		riposte_timer = 0.0
		velocity.x = facing_dir * 220.0
		emit_signal("status_toast", "RIPOSTE!")
	else:
		riposte_active = false

	if attack_area:
		attack_area.position.x = facing_dir * (TIER_STATS[current_tier]["attack_range"] * 0.55)
		attack_area.monitoring = true

	# Spawn Slash Crescent VFX (perak untuk Tier 1-2, emas suci untuk Tier 3!)
	var slash := VfxOneShot.new()
	slash.texture = vfx_tex
	slash.hframes = 6
	slash.vframes = 3
	slash.frame_coords = Vector2i(1 if current_tier == GearTier.GOTHIC_PALADIN else 0, 1)
	slash.flip_h = facing_dir < 0
	slash.scale = Vector2(0.24, 0.24) if current_tier == GearTier.GOTHIC_PALADIN else Vector2(0.18, 0.18)
	slash.global_position = global_position + Vector2(facing_dir * 26.0, -24.0)
	slash.lifetime = 0.18
	get_parent().add_child(slash)

func _check_attack_hits() -> void:
	if not attack_area:
		return
	var dmg: int = TIER_STATS[current_tier]["damage"] * (3 if cheat_god_mode else 1) * (2 if riposte_active else 1)
	for body in attack_area.get_overlapping_bodies():
		if body != self and body not in hit_targets_this_swing and body.has_method("take_damage"):
			hit_targets_this_swing.append(body)
			body.take_damage(dmg, facing_dir)
			_spawn_hit_spark(body.global_position + Vector2(0, -24))
			_play_sfx(sfx_hit)
			emit_signal("camera_shake_requested", 3.5)
	for area in attack_area.get_overlapping_areas():
		if area != attack_area and area not in hit_targets_this_swing and area.has_method("take_damage"):
			hit_targets_this_swing.append(area)
			area.take_damage(dmg, facing_dir)
			_spawn_hit_spark(area.global_position + Vector2(0, -16))
			_play_sfx(sfx_hit)

func use_leaf() -> void:
	var mh: int = TIER_STATS[current_tier]["max_hp"]
	if hp >= mh and slow_timer <= 0.0:
		return
	if not StoryState.use_leaf():
		emit_signal("status_toast", "No Antidote Leaves. Find them in the castle.")
		return
	leaf_pool += int(mh * 0.35)
	slow_timer = 0.0
	emit_signal("status_toast", "Antidote Leaf: slow healing, clears roots. No sap drunk.")

func _plunge_impact() -> void:
	is_plunging = false
	var q := PhysicsShapeQueryParameters2D.new()
	var s := CircleShape2D.new()
	s.radius = 46.0
	q.shape = s
	q.transform = Transform2D(0.0, global_position + Vector2(0, -12))
	q.collision_mask = 4
	q.collide_with_bodies = true
	var dmg: int = int(TIER_STATS[current_tier]["damage"] * 1.6)
	for r in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var b = r.collider
		if b != self and b.has_method("take_damage"):
			b.take_damage(dmg, facing_dir)
	emit_signal("camera_shake_requested", 6.0)
	_play_sfx(sfx_hit)

func _spawn_hit_spark(pos: Vector2) -> void:
	var spark := VfxOneShot.new()
	spark.texture = vfx_tex
	spark.hframes = 6
	spark.vframes = 3
	spark.frame_coords = Vector2i(2, 1)
	spark.scale = Vector2(0.18, 0.18)
	spark.global_position = pos
	spark.lifetime = 0.16
	get_parent().add_child(spark)

func _spawn_afterimage() -> void:
	if not sprite_extra:
		return
	var ghost := VfxOneShot.new()
	ghost.texture = sprite_extra.texture
	ghost.hframes = sprite_extra.hframes
	ghost.vframes = sprite_extra.vframes
	ghost.frame_coords = Vector2i(1, int(current_tier))
	ghost.flip_h = facing_dir < 0
	ghost.scale = sprite_extra.scale
	ghost.global_position = sprite_extra.global_position
	ghost.modulate = Color(0.5, 0.75, 1.0, 0.65) if current_tier < GearTier.GOTHIC_PALADIN else Color(1.0, 0.35, 0.45, 0.7)
	ghost.lifetime = 0.22
	ghost.grow_rate = 0.0
	get_parent().add_child(ghost)

func _try_interact() -> void:
	if not interact_area:
		return
	var dlg_box := get_tree().get_first_node_in_group("dialogue_box")
	for area in interact_area.get_overlapping_areas():
		if area.has_method("interact"):
			area.interact(self, dlg_box)
			return

func _update_visuals(delta: float) -> void:
	anim_timer += delta
	var use_extra := is_dead or hurt_timer > 0.0 or is_backdashing or is_crouching
	if sprite_main:
		sprite_main.visible = not use_extra
		sprite_main.flip_h = facing_dir < 0
	if sprite_extra:
		sprite_extra.visible = use_extra
		sprite_extra.flip_h = facing_dir < 0

	# Blink saat kebal setelah terkena damage (atau aura emas saat Cheat 1945 aktif!)
	var vis_alpha := 0.45 if (invuln_timer > 0.0 and not is_backdashing and int(anim_timer * 24.0) % 2 == 0) else 1.0
	if cheat_god_mode:
		var pulse := 1.05 + sin(anim_timer * 8.0) * 0.15
		modulate = Color(1.15 * pulse, 1.08 * pulse, 0.78, 1.0)
	elif slow_timer > 0.0:
		modulate = Color(0.65, 1.0, 0.7, vis_alpha)
	else:
		modulate = Color(1, 1, 1, vis_alpha)

	var row := int(current_tier)
	if use_extra and sprite_extra:
		var extra_col := 0
		if is_dead:
			extra_col = 3
		elif hurt_timer > 0.0:
			extra_col = 2
		elif is_backdashing:
			extra_col = 1
		else:
			extra_col = 0
		sprite_extra.frame_coords = Vector2i(extra_col, row)
	elif sprite_main:
		var col := 0
		if is_attacking:
			col = 5
		elif not is_on_floor():
			col = 4
		elif absf(velocity.x) > 10.0:
			col = 2 + (int(anim_timer * 10.0) % 2)
		else:
			col = int(anim_timer * 3.0) % 2
		sprite_main.frame_coords = Vector2i(col, row)

		# Smooth running lean, stride bounce, and jump/land squash-and-stretch
		var running := is_on_floor() and absf(velocity.x) > 15.0 and not is_attacking and not is_crouching
		var target_rot := (facing_dir * 4.5) if running else 0.0
		sprite_main.rotation_degrees = lerpf(sprite_main.rotation_degrees, target_rot, delta * 16.0)
		var target_sx := base_sprite_scale.x
		var target_sy := base_sprite_scale.y
		if running:
			var stride := absf(sin(anim_timer * 15.0))
			target_sy = base_sprite_scale.y * (0.96 + stride * 0.06)
			target_sx = base_sprite_scale.x * (1.03 - stride * 0.05)
			dust_timer -= delta
			if dust_timer <= 0.0:
				dust_timer = 0.16
				_spawn_foot_dust()
		elif not is_on_floor():
			target_sx = base_sprite_scale.x * 0.92
			target_sy = base_sprite_scale.y * 1.08
		elif not was_on_floor:
			sprite_main.scale = Vector2(base_sprite_scale.x * 1.15, base_sprite_scale.y * 0.85)
			_spawn_foot_dust()
		sprite_main.scale = sprite_main.scale.lerp(Vector2(target_sx, target_sy), delta * 18.0)
	was_on_floor = is_on_floor()

func _spawn_foot_dust() -> void:
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(-facing_dir * 4.0, -2.0)
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 4
	p.lifetime = 0.28
	p.direction = Vector2(-facing_dir, -0.4)
	p.spread = 35.0
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 32.0
	p.gravity = Vector2(0, -10.0)
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.4
	p.color = Color(0.85, 0.78, 0.72, 0.55)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.35).timeout.connect(p.queue_free)

func apply_tier(new_tier: GearTier, heal_full: bool = false) -> void:
	var upgraded := int(new_tier) > int(current_tier)
	current_tier = new_tier
	var stats: Dictionary = TIER_STATS[current_tier]
	if heal_full or hp > stats["max_hp"]:
		hp = stats["max_hp"]
	if upgraded:
		_play_sfx(sfx_upgrade, 0.0)
		emit_signal("status_toast", "UPGRADE! " + stats["name"] + " (" + stats["weapon"] + ")")
	emit_signal("tier_changed", current_tier, stats["name"])
	emit_signal("hp_changed", hp, stats["max_hp"])

func cycle_tier() -> void:
	var next_val := (int(current_tier) + 1) % 3
	apply_tier(next_val as GearTier, true)

func try_forge_upgrade() -> bool:
	if current_tier == GearTier.GOTHIC_PALADIN:
		emit_signal("status_toast", "Zirah sudah tingkat maksimal (Gothic Paladin)!")
		return false
	var cost: int = TIER_STATS[current_tier]["upgrade_cost"]
	if gold >= cost:
		gold -= cost
		emit_signal("gold_changed", gold)
		apply_tier((int(current_tier) + 1) as GearTier, true)
		return true
	else:
		emit_signal("status_toast", "Butuh " + str(cost) + " Gold untuk menempa armor (milikmu: " + str(gold) + "g)")
		return false

func add_gold(amount: int) -> void:
	gold += amount
	_play_sfx(sfx_coin)
	emit_signal("gold_changed", gold)

func add_potion(amount: int = 1) -> void:
	potions += amount
	_play_sfx(sfx_coin)
	emit_signal("potions_changed", potions)

func heal_hp(amount: int) -> void:
	var max_hp: int = TIER_STATS[current_tier]["max_hp"]
	hp = mini(max_hp, hp + amount)
	_play_sfx(sfx_coin)
	emit_signal("hp_changed", hp, max_hp)

func use_potion() -> void:
	var max_hp: int = TIER_STATS[current_tier]["max_hp"]
	if potions <= 0:
		emit_signal("status_toast", StoryState.get_potion_display_name() + " habis! Kunjungi Elara atau Vex.")
		return
	if hp >= max_hp:
		return
	potions -= 1
	var drunk_name := StoryState.record_potion_drunk()
	emit_signal("potions_changed", potions)
	heal_hp(int(max_hp * 0.55))
	if StoryState.potion_revealed:
		emit_signal("status_toast", "Meminum " + drunk_name + "... HP pulih.")
	else:
		emit_signal("status_toast", "Minum " + drunk_name + "! HP pulih.")

func apply_root_snare(duration: float) -> void:
	if cheat_god_mode:
		return
	slow_timer = maxf(slow_timer, duration)
	emit_signal("status_toast", "Terjerat Akar! Gunakan Backdash [K/Shift]!")

func take_damage(raw_damage: int, knockback_dir: int = 0) -> void:
	if is_dead or invuln_timer > 0.0 or cheat_god_mode:
		return
	var def: int = TIER_STATS[current_tier]["defense"]
	var final_dmg := maxi(1, raw_damage - def)
	hp = maxi(0, hp - final_dmg)
	hurt_timer = 0.25
	invuln_timer = 0.90
	is_attacking = false
	velocity.x = (knockback_dir if knockback_dir != 0 else -facing_dir) * 145.0
	velocity.y = -140.0
	_play_sfx(sfx_hurt)
	emit_signal("camera_shake_requested", 6.0)
	emit_signal("hp_changed", hp, TIER_STATS[current_tier]["max_hp"])
	if hp <= 0:
		is_dead = true
		emit_signal("player_died")

func respawn_at_checkpoint() -> void:
	is_dead = false
	slow_timer = 0.0
	hurt_timer = 0.0
	invuln_timer = 1.0
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	apply_tier(current_tier, true)
	emit_signal("status_toast", "Bangkit kembali di Checkpoint terakhir!")
