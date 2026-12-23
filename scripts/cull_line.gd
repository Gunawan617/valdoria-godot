extends Node2D
class_name CullLinePursuer

## The Cull Line (Veins I & II): A relentless advancing wall of Order fire & lashing roots.
## Moves vertically ('up' or 'down') at `speed_px_s`, pulsing and stalling for 0.4s every `pulse_stall_s`.

var dir_y: float = -1.0 # -1 = up, 1 = down
var speed_px_s: float = 38.4
var pulse_stall_s: float = 3.0
var stall_timer: float = 0.0
var pulse_timer: float = 0.0
var hit_cd: float = 0.0
var width_px: float = 640.0
var active: bool = true

var visual_bar: ColorRect
var glow_bar: ColorRect

func setup(p_dir: String, tiles_per_s: float, stall_s: float, room_width_px: float, tile_px: float) -> void:
	dir_y = 1.0 if p_dir == "down" else -1.0
	speed_px_s = tiles_per_s * tile_px
	pulse_stall_s = maxf(1.5, stall_s)
	width_px = room_width_px

	visual_bar = ColorRect.new()
	visual_bar.position = Vector2(0.0, -14.0)
	visual_bar.size = Vector2(width_px, 28.0)
	visual_bar.color = Color(0.95, 0.22, 0.14, 0.72)
	add_child(visual_bar)

	glow_bar = ColorRect.new()
	glow_bar.position = Vector2(0.0, -4.0)
	glow_bar.size = Vector2(width_px, 8.0)
	glow_bar.color = Color(1.0, 0.85, 0.45, 0.88)
	add_child(glow_bar)

	var flames := CPUParticles2D.new()
	flames.position = Vector2(width_px * 0.5, 0.0)
	flames.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flames.emission_rect_extents = Vector2(width_px * 0.48, 8.0)
	flames.amount = 44
	flames.lifetime = 0.9
	flames.gravity = Vector2(0.0, dir_y * 36.0)
	flames.initial_velocity_min = 10.0
	flames.initial_velocity_max = 28.0
	flames.scale_amount_min = 2.0
	flames.scale_amount_max = 4.2
	flames.color = Color(1.0, 0.42, 0.15, 0.85)
	add_child(flames)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	if not p or p.is_dead or p.controls_locked:
		return

	if hit_cd > 0.0:
		hit_cd -= delta

	if stall_timer > 0.0:
		stall_timer -= delta
		if glow_bar:
			glow_bar.color = Color(0.45, 0.95, 0.65, 0.75)
		return

	pulse_timer += delta
	if pulse_timer >= pulse_stall_s:
		pulse_timer = 0.0
		stall_timer = 0.45
		return

	if glow_bar:
		glow_bar.color = Color(1.0, 0.85, 0.45, 0.88)

	# Gentle rubberbanding so it's tense without impossible softlocks
	var dist_to_player := (p.global_position.y - global_position.y) * dir_y
	var eff_speed := speed_px_s * (1.28 if dist_to_player > 170.0 else (0.78 if dist_to_player < 52.0 else 1.0))
	global_position.y += dir_y * eff_speed * delta

	var caught := (dir_y < 0.0 and p.global_position.y >= global_position.y - 12.0) or (dir_y > 0.0 and p.global_position.y <= global_position.y + 12.0)
	if caught and hit_cd <= 0.0:
		hit_cd = 1.15
		p.take_damage(26, 0)
		p.velocity.y = dir_y * 235.0
		p.emit_signal("status_toast", "THE CULL LINE! Keep moving!")
