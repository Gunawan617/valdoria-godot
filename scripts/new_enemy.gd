extends CharacterBody2D
class_name NewEnemy

## Second enemy roster. Each enemy teaches a rule that later bosses reuse.
## TITHE_COLLECTOR  - shield blocks frontal hits (75%); strike from behind for double gold.
## SPORE_GARDENER   - keeps distance and lobs slow spore bolts; heavy hit staggers him.
## BLOOD_SIPHON     - floats and homes in; on touch it steals a potion (punishes hoarding).
## MIRROR_PENITENT  - copies your swing: swing near him and he counter-slashes 0.4s later.
## Sheet: new_enemies_spritesheet.png, 4x4. Row = enemy; cols: idle, walk, attack, hurt.

enum Kind { TITHE_COLLECTOR = 0, SPORE_GARDENER = 1, BLOOD_SIPHON = 2, MIRROR_PENITENT = 3, PLAGUE_KNIGHT = 4, HALBERD_KNIGHT = 5 }

@export var kind: Kind = Kind.TITHE_COLLECTOR
@export var max_hp: int = 50
@export var gold_reward: int = 22
@export var patrol_distance: float = 60.0
@export var attack_damage: int = 14

var sprite: Sprite2D
var hp: int
var start_pos: Vector2
var dir: int = -1
var t: float = 0.0
var cd: float = 1.0
var attack_anim: float = 0.0
var hurt_flash: float = 0.0
var counter_timer: float = -1.0
var player_ref: HeroPlayer = null

func _ready() -> void:
	start_pos = global_position
	match kind:
		Kind.TITHE_COLLECTOR: max_hp = 60
		Kind.SPORE_GARDENER: max_hp = 44
		Kind.BLOOD_SIPHON: max_hp = 36
		Kind.MIRROR_PENITENT: max_hp = 56
		Kind.PLAGUE_KNIGHT: max_hp = 40
		Kind.HALBERD_KNIGHT: max_hp = 44
	hp = max_hp
	sprite = Sprite2D.new()
	if int(kind) >= 4:
		sprite.texture = preload("res://assets/sprites/plague_knights_spritesheet.png")
		sprite.position = Vector2(0, -24)
		sprite.scale = Vector2(0.21, 0.21)
	else:
		sprite.texture = preload("res://assets/sprites/new_enemies_spritesheet.png")
		sprite.position = Vector2(0, -22) if kind != Kind.BLOOD_SIPHON else Vector2(0, -26)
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

func _flying() -> bool:
	return kind == Kind.BLOOD_SIPHON

func _physics_process(delta: float) -> void:
	t += delta
	cd -= delta
	attack_anim = maxf(0.0, attack_anim - delta)
	if hurt_flash > 0.0:
		hurt_flash -= delta
		sprite.modulate = Color(2, 0.5, 0.5) if hurt_flash > 0.0 else Color(1, 1, 1)
	if player_ref == null:
		player_ref = get_tree().get_first_node_in_group("player") as HeroPlayer
	if not _flying() and not is_on_floor():
		velocity.y += 900.0 * delta
	var p := player_ref
	var dist := 9999.0
	if p and not p.is_dead:
		dist = global_position.distance_to(p.global_position)
	var dx := 0.0
	if p:
		dx = p.global_position.x - global_position.x
	match kind:
		Kind.TITHE_COLLECTOR:
			if dist < 170.0 and p:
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
			if dist < 200.0 and p:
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
					counter_timer = 0.4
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
			if dist < 185.0 and p:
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

func _patrol(spd: float) -> void:
	velocity.x = dir * spd
	if absf(global_position.x - start_pos.x) >= patrol_distance:
		dir *= -1

func _spore(p: HeroPlayer) -> void:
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

func take_damage(amount: int, knock: int = 0) -> void:
	var dmg := amount
	var from_front := (knock != 0 and knock == -dir)
	var mult_gold := 1.0
	match kind:
		Kind.TITHE_COLLECTOR:
			if from_front:
				dmg = maxi(1, int(amount * 0.25))
			else:
				mult_gold = 2.0
		Kind.SPORE_GARDENER:
			if amount >= 20:
				cd = maxf(cd, 1.2)
	hp -= dmg
	hurt_flash = 0.16
	if not _flying():
		velocity.x = knock * 90.0
		velocity.y = -70.0
	if hp <= 0:
		_loot(mult_gold)
		queue_free()

func _loot(mult: float) -> void:
	var d := PickupItem.new()
	if randf() < 0.2:
		d.item_kind = PickupItem.ItemKind.ANTIDOTE_LEAF
	elif randf() < 0.25:
		d.item_kind = PickupItem.ItemKind.CRIMSON_HEART
	else:
		d.item_kind = PickupItem.ItemKind.GOLD_COINS
		d.gold_value = int(gold_reward * mult)
	d.global_position = global_position + Vector2(0, -14)
	get_parent().add_child(d)
