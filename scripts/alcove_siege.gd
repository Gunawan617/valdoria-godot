extends Node2D
class_name AlcoveSiegeController

## Real-time 3-Wave Defense at Throat III (Refugee Alcove).
## Bram holds the west flank, Aldric holds the east flank; whichever ally Kael stays closest
## to when the third wave breaks survives, while the other is taken to the Distillery!

signal siege_completed(choice_id: String)

var waves_left: int = 3
var active_foes: Array = []
var check_t: float = 0.4
var bram_score: float = 0.0
var aldric_score: float = 0.0
var bram_x: float = 168.0
var aldric_x: float = 792.0
var floor_y: float = 240.0
var started: bool = false

func start_siege(p_floor_y: float) -> void:
	floor_y = p_floor_y
	started = true
	_spawn_wave()

func _spawn_wave() -> void:
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	if p:
		p.emit_signal("status_toast", "ALCOVE SIEGE — Wave %d/3! Protect Bram (West) or Aldric (East)!" % (4 - waves_left))
	var specs := [
		{"kind": NewEnemy.Kind.HALBERD_KNIGHT, "var": "HUNTER_BEAK", "x": 220.0},
		{"kind": NewEnemy.Kind.PLAGUE_KNIGHT, "var": "", "x": 480.0},
		{"kind": NewEnemy.Kind.HALBERD_KNIGHT, "var": "HUNTER_BEAK", "x": 740.0},
	]
	for sp in specs:
		var ne := NewEnemy.new()
		ne.kind = sp["kind"]
		ne.v2_variant = sp["var"]
		ne.max_hp = 38
		ne.gold_reward = 16
		ne.position = Vector2(float(sp["x"]), floor_y)
		ne.collision_layer = 4
		ne.collision_mask = 3
		get_parent().add_child(ne)
		active_foes.append(ne)

func _process(delta: float) -> void:
	if not started:
		return
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	if p and not p.is_dead and not p.controls_locked:
		if absf(p.global_position.x - bram_x) <= absf(p.global_position.x - aldric_x):
			bram_score += delta
		else:
			aldric_score += delta

	check_t -= delta
	if check_t > 0.0:
		return
	check_t = 0.35
	active_foes = active_foes.filter(func(f): return is_instance_valid(f))
	if active_foes.is_empty():
		waves_left -= 1
		if waves_left > 0:
			_spawn_wave()
		else:
			started = false
			var loss := "aldric" if bram_score >= aldric_score else "bram"
			StoryState.siege_loss = loss
			StoryState.set_flag("siege_resolved")
			StoryState.set_flag("siege_loss_" + loss)
			if p:
				p.emit_signal("status_toast", "Siege broken! %s was dragged toward the Distillery!" % ("Aldric" if loss == "aldric" else "Bram"))
			emit_signal("siege_completed", loss)
			queue_free()
