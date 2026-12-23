extends CharacterBody2D
class_name NewEnemy

## Second & v2 Enemy Roster with unique AI behaviors per v2_variant + StatusEffectComponent!
## Supports:
## - Base archetypes: TITHE_COLLECTOR, SPORE_GARDENER, BLOOD_SIPHON, MIRROR_PENITENT, PLAGUE_KNIGHT, HALBERD_KNIGHT
## - 15 v2 Variants: BARK_SENTRY, ROOT_LASHER, HUNTER_BEAK, ORDER_CROSSBOW, VAT_LEECH,
##   BOTTLE_WRAITH, DISTILLER_ADEPT, PULSE_WORM, PLATELET_SWARM, CLOT_BRUTE,
##   STONE_HANDMAIDEN, CHOIR_WRAITH, GRAFT_KNIGHT, SEED_EATER, BLOOM_TURRET

enum Kind { TITHE_COLLECTOR = 0, SPORE_GARDENER = 1, BLOOD_SIPHON = 2, MIRROR_PENITENT = 3, PLAGUE_KNIGHT = 4, HALBERD_KNIGHT = 5 }

@export var kind: Kind = Kind.TITHE_COLLECTOR
@export var v2_variant: String = ""
@export var max_hp: int = 50
@export var gold_reward: int = 22
@export var patrol_distance: float = 60.0
@export var attack_damage: int = 14

var sprite: Sprite2D
var status_comp: StatusEffectComponent
var bima_label: Label = null
var laser_line: ColorRect = null
var hp: int
var start_pos: Vector2
var dir: int = -1
var t: float = 0.0
var cd: float = 1.0
var attack_anim: float = 0.0
var hurt_flash: float = 0.0
var counter_timer: float = -1.0
var telegraph_timer: float = 0.0
var telegraph_white: bool = false
var dormant: bool = false
var shield_broken: bool = false
var vat_spawned: int = 0
var player_ref: HeroPlayer = null

func _ready() -> void:
	start_pos = global_position
	if max_hp <= 0:
		match kind:
			Kind.TITHE_COLLECTOR: max_hp = 60
			Kind.SPORE_GARDENER: max_hp = 44
			Kind.BLOOD_SIPHON: max_hp = 36
			Kind.MIRROR_PENITENT: max_hp = 56
			Kind.PLAGUE_KNIGHT: max_hp = 40
			Kind.HALBERD_KNIGHT: max_hp = 44
	hp = max_hp

	status_comp = StatusEffectComponent.new()
	status_comp.is_kin = v2_variant in ["BARK_SENTRY", "ROOT_LASHER", "GRAFT_KNIGHT", "SEED_EATER", "BLOOM_TURRET"]
	status_comp.stagger_threshold = 95.0 if v2_variant in ["CLOT_BRUTE", "GRAFT_KNIGHT"] else 75.0
	add_child(status_comp)

	if v2_variant == "STONE_HANDMAIDEN":
		dormant = true
		add_to_group("lantern_reactive")

	sprite = Sprite2D.new()
	if int(kind) >= 4:
		sprite.texture = preload("res://assets/sprites/plague_knights_spritesheet.png")
		sprite.position = Vector2(0, -24)
		sprite.scale = Vector2(0.21, 0.21)
	else:
		sprite.texture = preload("res://assets/sprites/new_enemies_spritesheet.png")
		sprite.position = Vector2(0, -22) if not _flying() else Vector2(0, -26)
		sprite.scale = Vector2(0.2, 0.2)
	sprite.hframes = 4
	sprite.vframes = 4
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 38)
	col.position = Vector2(0, -19)
	col.shape = shape
	add_child(col)

	if StoryState.has_perk("Bima"):
		bima_label = Label.new()
		bima_label.position = Vector2(-24, -56)
		bima_label.add_theme_font_size_override("font_size", 7)
		bima_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		bima_label.visible = false
		add_child(bima_label)

func _flying() -> bool:
	return kind == Kind.BLOOD_SIPHON or v2_variant in ["VAT_LEECH", "BOTTLE_WRAITH", "PLATELET_SWARM", "CHOIR_WRAITH"]

func _stationary() -> bool:
	return v2_variant in ["ROOT_LASHER", "BLOOM_TURRET"]

func _physics_process(delta: float) -> void:
	t += delta
	cd -= delta
	attack_anim = maxf(0.0, attack_anim - delta)

	if status_comp:
		status_comp.tick(delta)
		if status_comp.is_frozen() or status_comp.is_stunned():
			velocity = Vector2.ZERO
			if sprite:
				sprite.modulate = Color(0.45, 0.92, 1.45, 1.0) if status_comp.is_frozen() else Color(0.82, 0.90, 1.38, 1.0)
			move_and_slide()
			return

	if hurt_flash > 0.0:
		hurt_flash -= delta
		sprite.modulate = Color(2, 0.5, 0.5) if hurt_flash > 0.0 else Color(1, 1, 1)
	elif telegraph_timer > 0.0:
		var pulse := 0.5 + 0.5 * sin(t * 36.0)
		var tc := Color(1.9, 1.9, 2.0) if telegraph_white else Color(1.95, 0.35, 0.35)
		sprite.modulate = Color(1, 1, 1).lerp(tc, 0.5 + 0.5 * pulse)
	elif dormant:
		sprite.modulate = Color(0.65, 0.72, 0.68)
	else:
		sprite.modulate = Color(1, 1, 1)

	if player_ref == null:
		player_ref = get_tree().get_first_node_in_group("player") as HeroPlayer
	if not _flying() and not is_on_floor():
		velocity.y += 900.0 * delta

	var p := player_ref
	var dist := 9999.0
	var dx := 0.0
	if p and not p.is_dead:
		dist = global_position.distance_to(p.global_position)
		dx = p.global_position.x - global_position.x

	var aggro_range := 210.0
	if status_comp and status_comp.is_kin:
		if StoryState.pendant_charge >= 50:
			aggro_range *= 0.8
		elif StoryState.red_hp >= 18:
			aggro_range *= 1.2

	if bima_label:
		if telegraph_timer > 0.0:
			bima_label.visible = true
			bima_label.text = "[PARRY]" if telegraph_white else "[DODGE]"
			bima_label.add_theme_color_override("font_color", Color(1, 1, 1) if telegraph_white else Color(1, 0.35, 0.35))
		else:
			bima_label.visible = false

	if telegraph_timer > 0.0:
		telegraph_timer -= delta
		velocity.x = 0.0
		if telegraph_timer <= 0.0:
			_execute_telegraphed_attack(p, dist)
		sprite.flip_h = dir < 0
		move_and_slide()
		_frame()
		return

	if _process_v2_variant(delta, p, dist, dx, aggro_range):
		sprite.flip_h = dir < 0
		move_and_slide()
		if not _flying() and not _stationary() and is_on_wall():
			dir *= -1
		_frame()
		return

	match kind:
		Kind.TITHE_COLLECTOR:
			if dist < aggro_range and p:
				dir = -1 if dx < 0 else 1
				velocity.x = dir * 52.0
				if dist < 30.0 and cd <= 0.0:
					cd = 1.4
					attack_anim = 0.35
					p.take_damage(attack_damage, dir)
			else:
				_patrol(46.0)
		Kind.SPORE_GARDENER:
			velocity.x = 0.0
			if dist < 240.0 and p:
				dir = -1 if dx < 0 else 1
				if dist < 90.0:
					velocity.x = -dir * 40.0
				if cd <= 0.0:
					cd = 2.4
					attack_anim = 0.4
					_spore(p)
			else:
				_patrol(24.0)
		Kind.BLOOD_SIPHON:
			if dist < aggro_range and p:
				var tgt := p.global_position + Vector2(0, -24)
				var v := (tgt - global_position).normalized()
				velocity = v * 62.0 + Vector2(0, sin(t * 5.0) * 24.0)
				dir = -1 if dx < 0 else 1
				if dist < 24.0 and cd <= 0.0:
					cd = 1.6
					attack_anim = 0.4
					_siphon(p)
			else:
				velocity = Vector2(dir * 40.0, sin(t * 3.0) * 30.0)
				if absf(global_position.x - start_pos.x) > patrol_distance:
					dir *= -1
		Kind.MIRROR_PENITENT:
			if dist < 190.0 and p:
				dir = -1 if dx < 0 else 1
				velocity.x = dir * 38.0 if dist > 44.0 else 0.0
				if p.is_attacking and dist < 70.0 and counter_timer < 0.0:
					counter_timer = 0.45
				if counter_timer >= 0.0:
					counter_timer -= delta
					if counter_timer < 0.0:
						attack_anim = 0.3
						if global_position.distance_to(p.global_position) < 62.0:
							p.take_damage(attack_damage + 4, dir)
						counter_timer = -1.0
						cd = 0.6
			else:
				_patrol(30.0)
		Kind.PLAGUE_KNIGHT, Kind.HALBERD_KNIGHT:
			var reach := 36.0 if kind == Kind.HALBERD_KNIGHT else 28.0
			var spd := 66.0 if kind == Kind.PLAGUE_KNIGHT else 58.0
			if dist < aggro_range and p:
				dir = -1 if dx < 0 else 1
				velocity.x = dir * spd if dist > reach - 4.0 else 0.0
				if dist <= reach and cd <= 0.0:
					cd = 1.25
					attack_anim = 0.35
					p.take_damage(attack_damage, dir)
			else:
				_patrol(44.0)

	sprite.flip_h = dir < 0
	move_and_slide()
	if not _flying() and is_on_wall():
		dir *= -1
	_frame()

func _process_v2_variant(_delta: float, p: HeroPlayer, dist: float, dx: float, aggro_range: float) -> bool:
	match v2_variant:
		"STONE_HANDMAIDEN":
			velocity = Vector2.ZERO
			if dormant:
				if p and dist < 68.0:
					dormant = false
				return true
			if p and dist < 170.0:
				dir = -1 if dx < 0 else 1
				if cd <= 0.0:
					cd = 2.6
					attack_anim = 0.4
					var pr := EnemyProjectile.new()
					pr.vfx_col = 5
					pr.damage = maxi(6, attack_damage - 4)
					pr.speed = 90.0
					pr.direction = (p.global_position + Vector2(0, -20) - global_position).normalized()
					pr.global_position = global_position + Vector2(0, -26)
					get_parent().add_child(pr)
			return true
		"ROOT_LASHER":
			velocity.x = 0.0
			if p and dist < 190.0:
				dir = -1 if dx < 0 else 1
				if cd <= 0.0:
					cd = 2.3
					telegraph_white = false
					telegraph_timer = 0.32
			return true
		"BLOOM_TURRET":
			velocity.x = 0.0
			if p and dist < 240.0 and cd <= 0.0:
				dir = -1 if dx < 0 else 1
				cd = 2.5
				attack_anim = 0.4
				for a in [-0.25, 0.0, 0.25]:
					var pr := EnemyProjectile.new()
					pr.vfx_col = 5
					pr.damage = attack_damage
					pr.speed = 110.0
					pr.direction = Vector2(dir, a)
					pr.global_position = global_position + Vector2(dir * 14.0, -26.0)
					get_parent().add_child(pr)
			return true
		"ORDER_CROSSBOW":
			velocity.x = 0.0
			if p and dist < 260.0:
				dir = -1 if dx < 0 else 1
				if cd <= 0.0:
					cd = 2.4
					telegraph_white = true
					telegraph_timer = 0.36
					_show_laser(dir)
			else:
				_patrol(22.0)
			return true
		"HUNTER_BEAK":
			if p and dist < aggro_range:
				dir = -1 if dx < 0 else 1
				velocity.x = dir * 74.0 if dist > 48.0 else 0.0
				if dist <= 64.0 and cd <= 0.0:
					cd = 1.6
					telegraph_white = true
					telegraph_timer = 0.30
			else:
				_patrol(48.0)
			return true
		"PULSE_WORM":
			var beat_on := fmod(t, 0.8) < 0.35
			if p and dist < aggro_range:
				dir = -1 if dx < 0 else 1
				velocity.x = (dir * 96.0) if beat_on else 0.0
				if dist < 26.0 and cd <= 0.0:
					cd = 1.1
					p.take_damage(attack_damage, dir)
			else:
				velocity.x = (dir * 62.0) if beat_on else 0.0
				if absf(global_position.x - start_pos.x) >= patrol_distance:
					dir *= -1
			return true
		"PLATELET_SWARM":
			if p and dist < 220.0:
				dir = -1 if dx < 0 else 1
				var tgt := p.global_position + Vector2(0, -24)
				velocity = (tgt - global_position).normalized() * 84.0 + Vector2(0, sin(t * 9.0) * 32.0)
				if dist < 22.0 and cd <= 0.0:
					cd = 1.1
					p.take_damage(maxi(6, attack_damage - 4), dir)
			else:
				velocity = Vector2(dir * 54.0, sin(t * 6.0) * 34.0)
				if absf(global_position.x - start_pos.x) > patrol_distance:
					dir *= -1
			return true
		"VAT_LEECH":
			if p and dist < 210.0:
				dir = -1 if dx < 0 else 1
				var tgt := p.global_position + Vector2(0, -22)
				velocity = (tgt - global_position).normalized() * 72.0
				if dist < 22.0 and cd <= 0.0:
					cd = 1.8
					p.take_damage(maxi(6, attack_damage - 4), dir)
					StoryState.add_red_hp(2)
					p.emit_signal("status_toast", "Vat Leech latched! (+2 Sap Hunger)")
			else:
				velocity = Vector2(dir * 42.0, sin(t * 4.0) * 26.0)
				if absf(global_position.x - start_pos.x) > patrol_distance:
					dir *= -1
			return true
		"BOTTLE_WRAITH":
			if p and dist < 240.0:
				dir = -1 if dx < 0 else 1
				velocity = Vector2(-dir * 38.0 if dist < 85.0 else 0.0, sin(t * 3.5) * 22.0)
				if cd <= 0.0:
					cd = 2.2
					attack_anim = 0.35
					var pr := EnemyProjectile.new()
					pr.vfx_col = 3
					pr.damage = attack_damage
					pr.speed = 135.0
					pr.direction = (p.global_position + Vector2(0, -22) - global_position).normalized()
					pr.global_position = global_position + Vector2(dir * 16.0, -22.0)
					get_parent().add_child(pr)
			else:
				velocity = Vector2(dir * 34.0, sin(t * 3.0) * 24.0)
				if absf(global_position.x - start_pos.x) > patrol_distance:
					dir *= -1
			return true
		"DISTILLER_ADEPT":
			velocity.x = 0.0
			if p and dist < 240.0:
				dir = -1 if dx < 0 else 1
				if vat_spawned < 1 and hp < max_hp:
					vat_spawned += 1
					var v := BossDestructible.new()
					v.kind = "VAT"
					v.hp = 20
					v.tint = Color(0.85, 0.35, 1.0)
					v.global_position = global_position + Vector2(-dir * 36.0, 0.0)
					get_parent().add_child(v)
				if cd <= 0.0:
					cd = 2.2
					attack_anim = 0.4
					_spore(p)
			else:
				_patrol(24.0)
			return true
		"CHOIR_WRAITH":
			if p and dist < 220.0:
				dir = -1 if dx < 0 else 1
				velocity = Vector2(dir * 36.0 if dist > 75.0 else 0.0, sin(t * 3.2) * 18.0)
				if cd <= 0.0:
					cd = 3.0
					attack_anim = 0.45
					var pr := EnemyProjectile.new()
					pr.vfx_col = 3
					pr.damage = attack_damage
					pr.speed = 115.0
					pr.direction = Vector2(dir, 0.0)
					pr.global_position = global_position + Vector2(dir * 16.0, -24.0)
					get_parent().add_child(pr)
			else:
				velocity = Vector2(dir * 32.0, sin(t * 2.5) * 20.0)
				if absf(global_position.x - start_pos.x) > patrol_distance:
					dir *= -1
			return true
		"SEED_EATER":
			if p and dist < aggro_range:
				dir = -1 if dx < 0 else 1
				velocity.x = dir * 64.0
				if dist < 28.0 and cd <= 0.0:
					cd = 1.4
					attack_anim = 0.35
					p.take_damage(attack_damage, dir)
					StoryState.add_pendant_charge(-10)
					p.emit_signal("status_toast", "Seed Eater drained -10% Pendant Charge!")
			else:
				_patrol(42.0)
			return true
		"CLOT_BRUTE":
			if p and dist < aggro_range:
				dir = -1 if dx < 0 else 1
				velocity.x = dir * 34.0
				if dist < 34.0 and cd <= 0.0:
					cd = 1.8
					telegraph_white = false
					telegraph_timer = 0.36
			else:
				_patrol(22.0)
			return true
	return false

func _show_laser(look_dir: int) -> void:
	if is_instance_valid(laser_line):
		laser_line.queue_free()
	laser_line = ColorRect.new()
	laser_line.size = Vector2(220.0, 2.0)
	laser_line.position = Vector2(0.0 if look_dir > 0 else -220.0, -24.0)
	laser_line.color = Color(1.0, 0.25, 0.25, 0.72)
	add_child(laser_line)

func _execute_telegraphed_attack(p: HeroPlayer, dist: float) -> void:
	attack_anim = 0.35
	if is_instance_valid(laser_line):
		laser_line.queue_free()
		laser_line = null
	match v2_variant:
		"ROOT_LASHER":
			BossAttackVFX.spawn_shockwave(get_parent(), global_position, dir, attack_damage, 175.0, Color(0.55, 1.0, 0.55))
		"ORDER_CROSSBOW":
			var pr := EnemyProjectile.new()
			pr.vfx_col = 4
			pr.damage = attack_damage
			pr.speed = 230.0
			pr.direction = Vector2(dir, 0.0)
			pr.global_position = global_position + Vector2(dir * 16.0, -24.0)
			get_parent().add_child(pr)
		"HUNTER_BEAK":
			velocity.x = dir * 210.0
			if p and dist < 62.0:
				p.take_damage(attack_damage + 3, dir)
		"CLOT_BRUTE":
			if p and dist < 52.0:
				p.take_damage(attack_damage + 6, dir)

func _patrol(spd: float) -> void:
	velocity.x = dir * spd
	if absf(global_position.x - start_pos.x) >= patrol_distance:
		dir *= -1

func _spore(_p: HeroPlayer) -> void:
	var pr := EnemyProjectile.new()
	pr.vfx_col = 5
	pr.damage = attack_damage
	pr.speed = 95.0
	pr.direction = Vector2(dir, -0.12)
	pr.global_position = global_position + Vector2(dir * 16.0, -26.0)
	get_parent().add_child(pr)

func _siphon(p: HeroPlayer) -> void:
	if p.potions > 0:
		p.potions -= 1
		p.emit_signal("potions_changed", p.potions)
		p.emit_signal("status_toast", "The Blood Siphon drained a %s!" % StoryState.get_potion_display_name())
		p.take_damage(attack_damage - 6, dir)
	else:
		p.take_damage(attack_damage + 4, dir)

func _frame() -> void:
	var row := int(kind) % 4
	if int(kind) >= 4:
		var moving := absf(velocity.x) > 5.0
		var col := 3 if attack_anim > 0.0 else ((1 + int(t * 8.0) % 2) if moving else 0)
		sprite.frame_coords = Vector2i(col, row)
		sprite.rotation_degrees = (dir * 3.5) if moving else 0.0
		return
	var col := 2 if (attack_anim > 0.0 or counter_timer >= 0.0) else (1 if absf(velocity.x) > 5.0 or _flying() else 0)
	if hurt_flash > 0.0:
		col = 3
	sprite.frame_coords = Vector2i(col, row)

func apply_freeze(duration: float) -> void:
	if status_comp:
		status_comp.apply_freeze(duration)

func apply_sear_impact() -> void:
	shield_broken = true
	if status_comp and status_comp.is_kin:
		status_comp.force_stagger(2.0)

func force_whistle_stagger(duration: float = 2.0) -> void:
	if status_comp:
		status_comp.force_stagger(duration)

func on_lantern_revealed() -> void:
	if v2_variant == "STONE_HANDMAIDEN":
		dormant = false
		if status_comp:
			status_comp.force_stagger(2.2)

func take_damage(amount: int, knock: int = 0) -> void:
	var dmg := amount
	var from_front := (knock != 0 and knock == -dir)
	var mult_gold := 1.0
	if kind == Kind.TITHE_COLLECTOR and not shield_broken:
		if from_front:
			dmg = maxi(1, int(amount * 0.25))
		else:
			mult_gold = 2.0
	elif v2_variant == "GRAFT_KNIGHT" and not shield_broken:
		dmg = maxi(1, int(amount * 0.55))
	elif kind == Kind.SPORE_GARDENER and amount >= 20:
		cd = maxf(cd, 1.2)
	if status_comp:
		dmg = int(dmg * status_comp.get_damage_taken_mult())
		status_comp.add_stagger(30.0)
	hp -= dmg
	hurt_flash = 0.16
	if not _flying() and not _stationary() and v2_variant != "CLOT_BRUTE":
		velocity.x = knock * 90.0
		velocity.y = -70.0
	if hp <= 0:
		_loot(mult_gold)
		queue_free()

func _loot(mult: float) -> void:
	var d := PickupItem.new()
	var leaf_chance := 0.35 if StoryState.has_flag("potions_purged") else 0.20
	if randf() < leaf_chance:
		d.item_kind = PickupItem.ItemKind.ANTIDOTE_LEAF
	elif randf() < 0.25:
		d.item_kind = PickupItem.ItemKind.CRIMSON_HEART
	else:
		d.item_kind = PickupItem.ItemKind.GOLD_COINS
		d.gold_value = int(gold_reward * mult)
	d.global_position = global_position + Vector2(0, -14)
	get_parent().add_child(d)
