extends Area2D
class_name VeinCurrent

## Continuous blood-vein current pushing Kael in `push_dir` while inside the zone.

var push_vec: Vector2 = Vector2.RIGHT
var force: float = 160.0
var t: float = 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1

func setup(rect_tiles: Array, push_arr: Array, f_mult: float, tile_px: float) -> void:
	var sh := RectangleShape2D.new()
	sh.size = Vector2(float(rect_tiles[2]) * tile_px, float(rect_tiles[3]) * tile_px)
	var cs := CollisionShape2D.new()
	cs.shape = sh
	cs.position = Vector2((float(rect_tiles[0]) + float(rect_tiles[2]) * 0.5) * tile_px, (float(rect_tiles[1]) + float(rect_tiles[3]) * 0.5) * tile_px)
	add_child(cs)

	push_vec = Vector2(float(push_arr[0]), float(push_arr[1])).normalized()
	force = f_mult * 72.0

	var p := CPUParticles2D.new()
	p.position = cs.position
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = sh.size * 0.45
	p.amount = 18
	p.lifetime = 0.8
	p.gravity = Vector2.ZERO
	p.direction = push_vec
	p.spread = 8.0
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 85.0
	p.scale_amount_min = 1.4
	p.scale_amount_max = 2.8
	p.color = Color(0.95, 0.25, 0.35, 0.55)
	add_child(p)

func _physics_process(delta: float) -> void:
	t += delta
	for b in get_overlapping_bodies():
		if b is HeroPlayer and not (b as HeroPlayer).is_dead:
			var pl := b as HeroPlayer
			if not pl.is_backdashing:
				pl.velocity += push_vec * force * delta * 3.5
