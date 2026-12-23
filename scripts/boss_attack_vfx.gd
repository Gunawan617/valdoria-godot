extends Node2D
class_name BossAttackVFX

## Reusable visual + damaging boss hazards for dynamic, readable Castlevania / Soul of Darkness boss fights:
## - SHOCKWAVE: travelling ground wave (forces Jump / Backdash!)
## - BEAM: vertical warning pillar that turns into a crashing guillotine/lightning strike!
## - POOL: bubbling floor hazard that forces Kael onto side platforms!
## - WARP_BURST: dramatic teleport vanish/appear ring!

static func spawn_shockwave(parent: Node, start_pos: Vector2, dir: int, dmg: int = 16, speed: float = 210.0, tint: Color = Color(0.55, 1.0, 0.58)) -> void:
	var wave := Area2D.new()
	wave.collision_layer = 0
	wave.collision_mask = 1
	wave.global_position = start_pos

	var sp := Sprite2D.new()
	sp.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
	sp.hframes = 6
	sp.vframes = 3
	sp.frame_coords = Vector2i(0, 1)
	sp.flip_h = dir < 0
	sp.scale = Vector2(0.18, 0.22)
	sp.position = Vector2(0, -16)
	sp.modulate = tint
	wave.add_child(sp)

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(22, 26)
	col.position = Vector2(0, -13)
	col.shape = sh
	wave.add_child(col)

	var hit_done := [false]
	wave.body_entered.connect(func(b: Node2D):
		if not hit_done[0] and b is HeroPlayer:
			hit_done[0] = true
			(b as HeroPlayer).take_damage(dmg, dir)
	)
	parent.add_child(wave)

	var tw := wave.create_tween()
	tw.tween_property(wave, "global_position:x", start_pos.x + dir * speed * 1.15, 1.15)
	tw.parallel().tween_property(sp, "modulate:a", 0.0, 1.15).set_delay(0.75)
	tw.tween_callback(wave.queue_free)

static func spawn_guillotine_beam(parent: Node, ground_pos: Vector2, dmg: int = 24, warn_time: float = 0.58, tint: Color = Color(1.0, 0.28, 0.35)) -> void:
	var root := Node2D.new()
	root.global_position = ground_pos
	parent.add_child(root)

	# 1. Warning beam (thin translucent vertical strip pulsing)
	var beam := ColorRect.new()
	beam.size = Vector2(26.0, 220.0)
	beam.position = Vector2(-13.0, -220.0)
	beam.color = Color(tint.r, tint.g, tint.b, 0.22)
	root.add_child(beam)

	var tw := root.create_tween()
	tw.tween_property(beam, "color:a", 0.55, warn_time * 0.5)
	tw.tween_property(beam, "color:a", 0.25, warn_time * 0.5)
	tw.tween_callback(func():
		if not is_instance_valid(root):
			return
		# 2. Strike! Bright solid column + damage check + sparks
		beam.color = Color(1.0, 0.92, 0.85, 0.92)
		var p := root.get_tree().get_first_node_in_group("player") as HeroPlayer
		if p and not p.is_dead:
			p.emit_signal("camera_shake_requested", 5.5)
			if absf(p.global_position.x - ground_pos.x) <= 22.0 and p.global_position.y >= ground_pos.y - 210.0:
				p.take_damage(dmg, 1 if p.global_position.x >= ground_pos.x else -1)
		var fade := root.create_tween()
		fade.tween_property(beam, "color:a", 0.0, 0.28)
		fade.tween_callback(root.queue_free)
	)

static func spawn_acid_pool(parent: Node, ground_pos: Vector2, dmg: int = 12, duration: float = 4.2, tint: Color = Color(0.85, 0.18, 0.45)) -> void:
	var pool := Area2D.new()
	pool.collision_layer = 0
	pool.collision_mask = 1
	pool.global_position = ground_pos

	var rect := ColorRect.new()
	rect.size = Vector2(54.0, 7.0)
	rect.position = Vector2(-27.0, -6.0)
	rect.color = Color(tint.r, tint.g, tint.b, 0.85)
	pool.add_child(rect)

	var bubbles := CPUParticles2D.new()
	bubbles.position = Vector2(0, -6.0)
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(24.0, 2.0)
	bubbles.amount = 10
	bubbles.lifetime = 0.6
	bubbles.gravity = Vector2(0, -35.0)
	bubbles.scale_amount_min = 1.2
	bubbles.scale_amount_max = 2.6
	bubbles.color = tint
	pool.add_child(bubbles)

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(50.0, 12.0)
	col.position = Vector2(0, -6.0)
	col.shape = sh
	pool.add_child(col)

	pool.body_entered.connect(func(b: Node2D):
		if b is HeroPlayer:
			(b as HeroPlayer).take_damage(dmg, 0)
	)
	parent.add_child(pool)

	var tw := pool.create_tween()
	tw.tween_interval(duration - 0.5)
	tw.tween_property(pool, "modulate:a", 0.0, 0.5)
	tw.tween_callback(pool.queue_free)

static func spawn_warp_burst(parent: Node, pos: Vector2, tint: Color = Color(0.75, 0.35, 1.0)) -> void:
	var p := CPUParticles2D.new()
	p.global_position = pos + Vector2(0, -28)
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 22
	p.lifetime = 0.38
	p.spread = 180.0
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 125.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.2
	p.color = tint
	parent.add_child(p)
	p.emitting = true
	parent.get_tree().create_timer(0.45).timeout.connect(p.queue_free)
