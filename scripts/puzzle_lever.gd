extends Area2D
class_name PuzzleLever

## Interactive castle switch/lever for room puzzles (Bridge gate, Crypt vat valves, Clock Tower gear lock).
## Can be activated either by slashing with sword (layer 4) OR pressing [E] nearby (layer 1).

signal toggled(puzzle_id: String)

var puzzle_id: String = ""
var lever_key: String = ""
var label_text: String = "Lever"
var charge_cost: int = 0
var activated: bool = false

var sprite: Sprite2D
var prompt_lbl: Label

func _ready() -> void:
	collision_layer = 5 # bit 1 (interact) + bit 3 (value 4, attack_area)
	collision_mask = 1
	activated = StoryState.has_event("lever_" + lever_key)

	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/tilesets/tileset_03_catacombs_clocktower.png")
	sprite.region_enabled = true
	sprite.region_rect = Rect2(6 * 128, 2 * 128, 128, 128)
	sprite.scale = Vector2(0.18, 0.18)
	sprite.position = Vector2(0, -14)
	_update_visual()
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28, 32)
	col.position = Vector2(0, -16)
	col.shape = shape
	add_child(col)

	prompt_lbl = Label.new()
	prompt_lbl.text = "[E / Hit] " + label_text
	prompt_lbl.position = Vector2(-42, -44)
	prompt_lbl.add_theme_font_size_override("font_size", 8)
	prompt_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.55))
	prompt_lbl.visible = false
	add_child(prompt_lbl)

	body_entered.connect(func(b):
		if b is HeroPlayer and not activated:
			prompt_lbl.visible = true
	)
	body_exited.connect(func(b):
		if b is HeroPlayer:
			prompt_lbl.visible = false
	)

func _update_visual() -> void:
	if sprite:
		sprite.modulate = Color(0.45, 1.25, 0.55) if activated else Color(1.0, 0.65, 0.35)
		sprite.rotation_degrees = 45.0 if activated else 0.0

func _activate(player: HeroPlayer = null) -> void:
	if activated:
		return
	if charge_cost > 0 and not StoryState.spend_pendant_charge(charge_cost):
		if player:
			player.emit_signal("status_toast", "Needs %d%% Pendant Charge! (Rest at a Save Altar or read a note)" % charge_cost)
		return
	activated = true
	StoryState.mark_event("lever_" + lever_key)
	_update_visual()
	if prompt_lbl:
		prompt_lbl.visible = false
	if player:
		player.emit_signal("camera_shake_requested", 3.0)
		player.emit_signal("status_toast", label_text + " activated! Somewhere a mechanism clicks...")
	emit_signal("toggled", puzzle_id)

func interact(player: HeroPlayer, _dlg: Node) -> void:
	_activate(player)

func take_damage(_amount: int, _knock: int = 0) -> void:
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	_activate(p)
