extends CharacterBody2D
class_name MinionEnemy

## AI Musuh Keronco lengkap (8 jenis musuh dari 2 spritesheet + StatusEffectComponent)
## Mendukung Kin (root-bound), Stagger Gauge, Ice Spear Freeze, dan Teo's Whistle!

enum MinionType {
	SKELETON = 0,
	GHOUL = 1,
	VAMPIRE_BAT = 2,
	CURSED_IMP = 3,
	ROOT_PEASANT = 4,
	MEDUSA_HEAD = 5,
	CULTIST_ACOLYTE = 6,
	THORN_HOUND = 7
}

@export var minion_type: MinionType = MinionType.SKELETON
@export var max_hp: int = 36
@export var move_speed: float = 60.0
@export var attack_damage: int = 12
@export var patrol_distance: float = 75.0
@export var gold_reward: int = 18
@export var always_chase: bool = false

var sprite: Sprite2D
var status_comp: StatusEffectComponent
var hp: int
var start_pos: Vector2
var dir: int = -1
var anim_timer: float = 0.0
var attack_cooldown: float = 0.0
var attack_anim_timer: float = 0.0
var hurt_flash: float = 0.0
var target_player: HeroPlayer = null

func _ready() -> void:
	hp = max_hp
	start_pos = global_position
	var is_story_sheet := int(minion_type) >= 4
	var tex_path := "res://assets/sprites/elite_minions_root_infected_spritesheet.png" if is_story_sheet else "res://assets/sprites/minion_enemies_spritesheet.png"

	status_comp = StatusEffectComponent.new()
	status_comp.is_kin = minion_type in [MinionType.ROOT_PEASANT, MinionType.THORN_HOUND]
	status_comp.stagger_threshold = 70.0
	status_comp.stun_duration_s = 1.5
	add_child(status_comp)

	if has_node("Sprite2D"):
		sprite = $Sprite2D
		sprite.texture = load(tex_path)
	else:
		sprite = Sprite2D.new()
		sprite.texture = load(tex_path)
		sprite.hframes = 4
		sprite.vframes = 4
		sprite.position = Vector2(0, -26)
		sprite.scale = Vector2(0.22, 0.22)
		add_child(sprite)

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(20, 38)
		col.position = Vector2(0, -19)
		col.shape = shape
		add_child(col)

	if minion_type == MinionType.THORN_HOUND:
		move_speed = 92.0
		max_hp = maxi(max_hp, 48)
		hp = max_hp
	elif minion_type == MinionType.MEDUSA_HEAD:
		move_speed = 76.0
		max_hp = maxi(max_hp, 24)
		hp = max_hp

func _is_flying() -> bool:
	return minion_type == MinionType.VAMPIRE_BAT or minion_type == MinionType.MEDUSA_HEAD

func _physics_process(delta: float) -> void:
	anim_timer += delta
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if attack_anim_timer > 0.0:
		attack_anim_timer -= delta
	if status_comp:
		status_comp.tick(delta)
		if status_comp.is_frozen() or status_comp.is_stunned():
			velocity = Vector2.ZERO
			if sprite:
				sprite.modulate = Color(0.45, 0.92, 1.45, 1.0) if status_comp.is_frozen() else Color(0.85, 0.92, 1.35, 1.0)
			move_and_slide()
			return
	if hurt_flash > 0.0:
		hurt_flash -= delta
		if sprite:
			sprite.modulate = Color(2.0, 0.5, 0.5, 1.0) if hurt_flash > 0.0 else Color(1, 1, 1, 1)
	elif sprite:
		sprite.modulate = Color(1, 1, 1, 1)

	if target_player == null:
		target_player = get_tree().get_first_node_in_group("player") as HeroPlayer

	if not _is_flying() and not is_on_floor():
		velocity.y += 900.0 * delta

	var aggro_range := 175.0
	if status_comp and status_comp.is_kin:
		if StoryState.pendant_charge >= 50:
			aggro_range *= 0.8
		elif StoryState.red_hp >= 18:
			aggro_range *= 1.2

	var dist := 9999.0
	if target_player and not target_player.is_dead:
		dist = global_position.distance_to(target_player.global_position)

	if _is_flying():
		velocity.x = dir * move_speed
		velocity.y = sin(anim_timer * 5.0) * 58.0
		if absf(global_position.x - start_pos.x) >= patrol_distance + 45.0:
			dir *= -1
	elif (always_chase or dist < aggro_range) and target_player:
		dir = -1 if target_player.global_position.x < global_position.x else 1
		if minion_type == MinionType.CULTIST_ACOLYTE and dist > 65.0 and dist < 210.0:
			velocity.x = 0.0
			if attack_cooldown <= 0.0:
				_fire_cultist_bolt()
		else:
			var boost := 1.22 if always_chase else 1.15
			velocity.x = dir * (move_speed * boost)
	else:
		velocity.x = dir * move_speed
		if absf(global_position.x - start_pos.x) >= patrol_distance:
			dir *= -1

	if sprite:
		sprite.flip_h = dir > 0

	move_and_slide()
	if not _is_flying() and is_on_wall():
		dir *= -1

	if target_player and not target_player.is_dead and dist <= 28.0 and attack_cooldown <= 0.0:
		attack_cooldown = 1.1
		attack_anim_timer = 0.35
		target_player.take_damage(attack_damage, dir)

	_update_frame()

func _fire_cultist_bolt() -> void:
	attack_cooldown = 2.0
	attack_anim_timer = 0.4
	var proj := EnemyProjectile.new()
	proj.vfx_col = 5
	proj.damage = attack_damage
	proj.speed = 135.0
	proj.direction = Vector2(dir, 0)
	proj.global_position = global_position + Vector2(dir * 18.0, -24.0)
	get_parent().add_child(proj)

func _update_frame() -> void:
	if not sprite or sprite.hframes < 4 or sprite.vframes < 4:
		return
	var row := int(minion_type) % 4
	var col := 3 if attack_anim_timer > 0.0 else (1 + int(anim_timer * 6.0) % 2)
	sprite.frame_coords = Vector2i(col, row)

func apply_freeze(duration: float) -> void:
	if status_comp:
		status_comp.apply_freeze(duration)

func apply_sear_impact() -> void:
	if status_comp and status_comp.is_kin:
		status_comp.force_stagger(1.8)

func force_whistle_stagger(duration: float = 2.0) -> void:
	if status_comp:
		status_comp.force_stagger(duration)

func take_damage(amount: int, knockback_dir: int = 0) -> void:
	var dmg := amount
	if status_comp:
		dmg = int(dmg * status_comp.get_damage_taken_mult())
		status_comp.add_stagger(34.0)
	hp -= dmg
	hurt_flash = 0.14
	velocity.x = knockback_dir * 130.0
	if not _is_flying():
		velocity.y = -90.0
	if hp <= 0:
		_drop_loot()
		queue_free()

func _drop_loot() -> void:
	var drop := PickupItem.new()
	var leaf_bonus := 0.28 if StoryState.has_flag("potions_purged") else 0.12
	if randf() < leaf_bonus:
		drop.item_kind = PickupItem.ItemKind.ANTIDOTE_LEAF
	elif randf() < 0.26:
		drop.item_kind = PickupItem.ItemKind.CRIMSON_HEART
	else:
		drop.item_kind = PickupItem.ItemKind.GOLD_COINS
		drop.gold_value = gold_reward
	drop.global_position = global_position + Vector2(0, -14)
	get_parent().add_child(drop)
