extends Area2D
class_name RootSpikeHazard

## Serangan Akar Pohon Berduri milik Final Boss & Warden Bramble-Husk
## Row 0 dari vfx_roots_and_items_spritesheet (6 frame: telegraph -> sprout -> rising -> full spike -> snare -> wither)

@export var damage: int = 20
@export var snare_duration: float = 1.4

@onready var sprite: Sprite2D = $Sprite2D

var sfx_erupt: AudioStream = preload("res://assets/audio/sfx_root_erupt.wav")
var delay: float = 0.0
var elapsed: float = 0.0
var has_hit: bool = false
var played_sfx: bool = false

func set_delay(seconds: float) -> void:
	delay = seconds
	visible = false

func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		if delay <= 0.0:
			visible = true
		return

	elapsed += delta
	var frame_idx := mini(5, int(elapsed / 0.22))
	if sprite and sprite.hframes >= 6:
		sprite.frame_coords = Vector2i(frame_idx, 0)

	if frame_idx == 2 and not played_sfx:
		played_sfx = true
		var p := AudioStreamPlayer.new()
		p.stream = sfx_erupt
		p.volume_db = -6.0
		get_parent().add_child(p)
		p.play()
		p.finished.connect(p.queue_free)

	var is_active := frame_idx >= 2 and frame_idx <= 4
	monitoring = is_active

	if is_active and not has_hit:
		for body in get_overlapping_bodies():
			if body is HeroPlayer:
				(body as HeroPlayer).take_damage(damage, 0)
				(body as HeroPlayer).apply_root_snare(snare_duration)
				has_hit = true

	if elapsed >= 1.35:
		queue_free()
