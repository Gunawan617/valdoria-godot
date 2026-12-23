extends Node
class_name StatusEffectComponent

## Reusable Combat Status & Stagger Component for Enemies and Bosses.
## Handles: Stagger gauge (0..100 -> stunned 1.5s & +50% damage taken),
## Freeze/Chill, and Kin (root-bound) interaction with Pendant Sear.

signal staggered
signal stagger_ended

@export var is_kin: bool = false
@export var stagger_threshold: float = 100.0
@export var stagger_decay_per_s: float = 18.0
@export var stun_duration_s: float = 1.6

var stagger: float = 0.0
var stun_timer: float = 0.0
var freeze_timer: float = 0.0

func tick(delta: float) -> void:
	if freeze_timer > 0.0:
		freeze_timer = maxf(0.0, freeze_timer - delta)
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		if stun_timer <= 0.0:
			emit_signal("stagger_ended")
	elif stagger > 0.0:
		stagger = maxf(0.0, stagger - stagger_decay_per_s * delta)

func add_stagger(amount: float) -> bool:
	if stun_timer > 0.0:
		return false
	stagger += amount
	if stagger >= stagger_threshold:
		stagger = 0.0
		stun_timer = stun_duration_s
		emit_signal("staggered")
		return true
	return false

func force_stagger(duration: float = -1.0) -> void:
	stagger = 0.0
	stun_timer = stun_duration_s if duration < 0.0 else duration
	emit_signal("staggered")

func apply_freeze(duration: float) -> void:
	freeze_timer = maxf(freeze_timer, duration)

func get_damage_taken_mult() -> float:
	if stun_timer > 0.0:
		return 1.5 + (0.1 if StoryState.has_perk("Hesti") else 0.0)
	return 1.0

func is_stunned() -> bool:
	return stun_timer > 0.0

func is_frozen() -> bool:
	return freeze_timer > 0.0
