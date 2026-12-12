extends CharacterBody2D
class_name StorySubBoss

## Rebuilt Story Bosses with distinct signature mechanics:
## - WARDEN BRAMBLE-HUSK: Gate-Root Barriers (trap arena until slashed) + ground-slam & root lash
## - LADY VESPERA: 3 Alchemical Vats (50% shield while any vat stands; drinks to heal; break all to stun!)
## - ARCH-INQUISITOR MORVANE: Ledger Debt counter (at 3 Debt -> Guillotine Wave! Riposte clears Debt & staggers!)

enum VillainId {
	INQUISITOR_MORVANE = 0,
	LADY_VESPERA = 1,
	WARDEN_BRAMBLE = 2
}

signal boss_engaged(boss_name: String, cur_hp: int, max_hp: int)
signal boss_hp_changed(cur_hp: int, max_hp: int)
signal boss_defeated(boss_id: VillainId)

@export var villain_id: VillainId = VillainId.WARDEN_BRAMBLE
@export var boss_title: String = "WARDEN BRAMBLE-HUSK"
@export var intro_dialogue_id: String = "boss_warden_intro"
@export var max_hp: int = 180
@export var move_speed: float = 78.0
@export var attack_damage: int = 18

var root_spike_scene: PackedScene = preload("res://scenes/root_spike.tscn")
var sprite: Sprite2D
var hp: int
var is_engaged: bool = false
var state_timer: float = 0.8
var stun_timer: float = 0.0
var action_col: int = 0
var hurt_flash: float = 0.0
var facing_dir: int = -1
var target_player: HeroPlayer = null

# Boss-specific mechanic state
var vats: Array = []
var vat_drink_cd: float = 4.5
var morvane_debt: int = 0
var last_player_hp: int = -1
var warden_barriers: Array = []

func _ready() -> void:
	hp = max_hp
	if has_node("Sprite2D"):
		sprite = $Sprite2D
	else:
		sprite = Sprite2D.new()
		sprite.texture = preload("res://assets/sprites/villains_lieutenants_spritesheet.png")
		sprite.hframes = 4
		sprite.vframes = 3
		sprite.position = Vector2(0, -34)
		sprite.scale = Vector2(0.25, 0.25)
		add_child(sprite)

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(36, 58)
		col.position = Vector2(0, -29)
		col.shape = shape
		add_child(col)

func _physics_process(delta: float) -> void:
	if villain_id == VillainId.WARDEN_BRAMBLE and not is_on_floor():
		velocity.y += 920.0 * delta

	if hurt_flash > 0.0:
		hurt_flash -= delta
	_update_tint()

	if target_player == null:
		target_player = get_tree().get_first_node_in_group("player") as HeroPlayer

	if not target_player or target_player.is_dead:
		return

	var dist := absf(target_player.global_position.x - global_position.x)
	if not is_engaged:
		if dist < 215.0:
			_engage()
		return

	if target_player.controls_locked:
		velocity.x = 0.0
		return

	# Morvane tracks player wounds as "Ledger Debt"
	if villain_id == VillainId.INQUISITOR_MORVANE:
		if last_player_hp >= 0 and target_player.hp < last_player_hp:
			morvane_debt += 1
			if morvane_debt >= 3:
				morvane_debt = 0
				target_player.emit_signal("status_toast", "MORVANE: 'DEBT COLLECTED!' GUILLOTINE WAVE!")
				_morvane_guillotine()
			else:
				target_player.emit_signal("status_toast", "Morvane's Ledger Debt: %d/3 (Riposte to clear!)" % morvane_debt)
		last_player_hp = target_player.hp

	# Vespera drinks from surviving vats periodically
	if villain_id == VillainId.LADY_VESPERA and not vats.is_empty():
		vat_drink_cd -= delta
		if vat_drink_cd <= 0.0:
			vat_drink_cd = 5.5
			hp = mini(max_hp, hp + 18)
			emit_signal("boss_hp_changed", hp, max_hp)
			target_player.emit_signal("status_toast", "Vespera drinks from an intact vat (+18 HP)! Smash her vats!")

	if stun_timer > 0.0:
		stun_timer -= delta
		velocity.x = 0.0
		action_col = 0
		move_and_slide()
		if sprite:
			sprite.frame_coords = Vector2i(action_col, int(villain_id))
		return

	state_timer -= delta
	if state_timer <= 0.0:
		facing_dir = -1 if target_player.global_position.x < global_position.x else 1
		if sprite:
			sprite.flip_h = facing_dir > 0

		if dist > 92.0 and randf() < 0.45:
			action_col = 1
			velocity.x = facing_dir * move_speed
			state_timer = 0.85
		elif randf() < 0.52:
			action_col = 2
			velocity.x = 0.0
			state_timer = 0.72
			_do_signature_attack(dist)
		else:
			action_col = 3
			velocity.x = 0.0
			state_timer = 0.95
			_do_ultimate_attack()

	move_and_slide()
	if sprite and sprite.hframes >= 4 and sprite.vframes >= 3:
		sprite.frame_coords = Vector2i(action_col, int(villain_id))

func _update_tint() -> void:
	if not sprite:
		return
	if hurt_flash > 0.0:
		sprite.modulate = Color(2.0, 0.5, 0.5, 1.0)
	elif stun_timer > 0.0:
		sprite.modulate = Color(0.75, 0.85, 1.35, 1.0)
	elif villain_id == VillainId.LADY_VESPERA and not vats.is_empty():
		sprite.modulate = Color(1.25, 0.85, 1.25, 1.0)
	else:
		sprite.modulate = Color(1, 1, 1, 1)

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
		v.global_position = Vector2(clampf(global_position.x + offsets[i], 80.0, 860.0), global_position.y + 12.0)
		v.destroyed.connect(_on_vat_destroyed)
		get_parent().add_child(v)
		vats.append(v)

func _on_vat_destroyed(v: BossDestructible) -> void:
	vats.erase(v)
	if target_player:
		target_player.emit_signal("camera_shake_requested", 4.5)
	if vats.is_empty():
		stun_timer = 2.2
		if target_player:
			target_player.emit_signal("status_toast", "All vats shattered! Vespera's shield breaks — she's stunned!")
	elif target_player:
		target_player.emit_signal("status_toast", "Alchemy vat shattered! (%d remaining)" % vats.size())

func _morvane_guillotine() -> void:
	action_col = 3
	for off_y in [-46.0, -24.0, -6.0]:
		var p := EnemyProjectile.new()
		p.vfx_col = 4
		p.speed = 235.0
		p.damage = attack_damage + 6
		p.direction = Vector2(facing_dir, 0.0)
		p.spin_speed = 16.0
		p.global_position = global_position + Vector2(facing_dir * 20.0, off_y)
		get_parent().add_child(p)
	if target_player:
		target_player.emit_signal("camera_shake_requested", 6.5)

func _do_signature_attack(dist: float) -> void:
	match villain_id:
		VillainId.WARDEN_BRAMBLE:
			if dist <= 68.0 and target_player:
				target_player.take_damage(attack_damage, facing_dir)
			# Ground shockwave projectile after slam
			_fire_proj(5, 145.0, Vector2(facing_dir, 0.0))
		VillainId.LADY_VESPERA:
			_fire_proj(3, 160.0, Vector2(facing_dir, 0.05))
		VillainId.INQUISITOR_MORVANE:
			_fire_proj(5, 180.0, Vector2(facing_dir, 0.0))

func _do_ultimate_attack() -> void:
	match villain_id:
		VillainId.WARDEN_BRAMBLE:
			if target_player:
				var root := root_spike_scene.instantiate()
				root.global_position = Vector2(target_player.global_position.x, global_position.y)
				get_parent().add_child(root)
				# Spawn a breakable Gate-Root Barrier behind Kael if fewer than 2 active
				warden_barriers = warden_barriers.filter(func(b): return is_instance_valid(b))
				if warden_barriers.size() < 2:
					var bar := BossDestructible.new()
					bar.kind = "ROOT_BARRIER"
					bar.hp = 24
					bar.lifetime = 8.0
					bar.tint = Color(0.75, 1.0, 0.72)
					bar.global_position = Vector2(clampf(target_player.global_position.x - facing_dir * 72.0, 72.0, 408.0), global_position.y)
					get_parent().add_child(bar)
					warden_barriers.append(bar)
		VillainId.LADY_VESPERA:
			_fire_proj(3, 155.0, Vector2(facing_dir, -0.18))
			_fire_proj(3, 155.0, Vector2(facing_dir, 0.0))
			_fire_proj(3, 155.0, Vector2(facing_dir, 0.18))
		VillainId.INQUISITOR_MORVANE:
			_fire_proj(4, 190.0, Vector2(facing_dir, -0.12), 10.0)
			_fire_proj(5, 170.0, Vector2(facing_dir, 0.08))

func _fire_proj(col_idx: int, spd: float, dir_vec: Vector2, spin: float = 0.0) -> void:
	var p := EnemyProjectile.new()
	p.vfx_col = col_idx
	p.speed = spd
	p.damage = attack_damage
	p.direction = dir_vec
	p.spin_speed = spin
	p.global_position = global_position + Vector2(facing_dir * 20.0, -32.0)
	get_parent().add_child(p)

func take_damage(amount: int, _knockback_dir: int = 0) -> void:
	if not is_engaged:
		_engage()
	var dmg := amount
	if villain_id == VillainId.LADY_VESPERA and not vats.is_empty():
		dmg = maxi(1, int(amount * 0.5))
	if villain_id == VillainId.INQUISITOR_MORVANE and target_player and target_player.riposte_active:
		if morvane_debt > 0:
			morvane_debt = 0
			stun_timer = 1.6
			target_player.emit_signal("status_toast", "Riposte paid your Debt! Morvane staggered!")
	hp = maxi(0, hp - dmg)
	hurt_flash = 0.14
	emit_signal("boss_hp_changed", hp, max_hp)
	if hp <= 0:
		for v in vats:
			if is_instance_valid(v):
				v.queue_free()
		for b in warden_barriers:
			if is_instance_valid(b):
				b.queue_free()
		_drop_boss_reward()
		emit_signal("boss_defeated", villain_id)
		queue_free()

func _drop_boss_reward() -> void:
	var chest := PickupItem.new()
	chest.item_kind = PickupItem.ItemKind.TREASURE_CHEST
	chest.global_position = global_position + Vector2(0, -18)
	get_parent().add_child(chest)
