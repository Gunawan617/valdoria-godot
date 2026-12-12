extends Sprite2D
class_name VfxOneShot

## Efek visual sekali pakai (Tebasan Pedang Perak/Emas, Percikan Hit, Afterimage)

var lifetime: float = 0.22
var elapsed: float = 0.0
var start_scale: Vector2 = Vector2(0.24, 0.24)
var grow_rate: float = 0.45

func _ready() -> void:
	start_scale = scale

func _process(delta: float) -> void:
	elapsed += delta
	var ratio := clampf(elapsed / maxf(0.01, lifetime), 0.0, 1.0)
	modulate.a = 1.0 - ratio
	scale = start_scale * (1.0 + ratio * grow_rate)
	if elapsed >= lifetime:
		queue_free()
