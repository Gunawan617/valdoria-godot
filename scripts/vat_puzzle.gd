extends Node2D
class_name VatOrderPuzzle

## Stomach III (Vat Hall): 3 colored alchemy vats (Red -> Green -> Blue per Recipe No. 14).
## Striking them in order unlocks the reward alcove; wrong order vents acid!

var puzzle_id: String = "vat_order"
var expected := ["RED", "GREEN", "BLUE"]
var progress: int = 0
var solved: bool = false

func setup(p_id: String, base_pos: Vector2, tile_px: float) -> void:
	puzzle_id = p_id
	if StoryState.has_event("puzzle_solved_" + puzzle_id):
		solved = true
		return
	var specs := [
		{"col": "RED", "tint": Color(1.0, 0.35, 0.35), "x": -3.0 * tile_px},
		{"col": "GREEN", "tint": Color(0.45, 1.0, 0.55), "x": 0.0},
		{"col": "BLUE", "tint": Color(0.45, 0.72, 1.0), "x": 3.0 * tile_px},
	]
	for sp in specs:
		var vat := BossDestructible.new()
		vat.kind = "VAT"
		vat.hp = 9999
		vat.tint = sp["tint"]
		vat.position = base_pos + Vector2(float(sp["x"]), 0.0)
		var lbl := Label.new()
		lbl.text = String(sp["col"])
		lbl.position = Vector2(-14, -52)
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", sp["tint"])
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		vat.add_child(lbl)
		var col_name := String(sp["col"])
		var hit_area := Area2D.new()
		hit_area.collision_layer = 4
		hit_area.collision_mask = 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(26, 38)
		cs.position = Vector2(0, -20)
		cs.shape = sh
		hit_area.add_child(cs)
		# Attach small script proxy via signal or override: actually BossDestructible already takes damage; let's add a lightweight proxy node
		vat.queue_free()

		var node := _VatTarget.new()
		node.color_name = col_name
		node.tint = sp["tint"]
		node.position = base_pos + Vector2(float(sp["x"]), 0.0)
		node.hit_by_player.connect(_on_vat_struck)
		add_child(node)

func _on_vat_struck(col_name: String, pos: Vector2) -> void:
	if solved:
		return
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	if col_name == expected[progress]:
		progress += 1
		if p:
			p.emit_signal("status_toast", "Vat %s resonated (%d/3)!" % [col_name, progress])
		if progress >= expected.size():
			solved = true
			StoryState.mark_event("puzzle_solved_" + puzzle_id)
			StoryState.mark_event("lever_vat_alcove:puzzle")
			for g in get_tree().get_nodes_in_group("puzzle_gates"):
				if g is PuzzleGate and g.puzzle_id == "vat_alcove":
					g.check_unlocked()
			if p:
				p.emit_signal("status_toast", "Recipe No. 14 matched! Alcove gate unlocked!")
				p.emit_signal("camera_shake_requested", 5.0)
	else:
		progress = 0
		BossAttackVFX.spawn_acid_pool(get_parent(), pos, 14, 3.5, Color(0.9, 0.2, 0.45))
		if p:
			p.emit_signal("status_toast", "Wrong vat order! Check Vespera's Recipe No. 14 (Red -> Green -> Blue)!")

class _VatTarget extends Area2D:
	signal hit_by_player(color_name: String, pos: Vector2)
	var color_name: String = "RED"
	var tint: Color = Color.WHITE
	var sprite: Sprite2D
	var cd: float = 0.0

	func _ready() -> void:
		collision_layer = 4
		collision_mask = 0
		sprite = Sprite2D.new()
		sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
		sprite.hframes = 6
		sprite.vframes = 3
		sprite.frame_coords = Vector2i(4, 2)
		sprite.scale = Vector2(0.26, 0.28)
		sprite.position = Vector2(0, -20)
		sprite.modulate = tint
		add_child(sprite)

		var lbl := Label.new()
		lbl.text = color_name
		lbl.position = Vector2(-14, -48)
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", tint)
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		add_child(lbl)

		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(24, 36)
		cs.position = Vector2(0, -18)
		cs.shape = sh
		add_child(cs)

	func _process(delta: float) -> void:
		if cd > 0.0:
			cd -= delta

	func take_damage(_amount: int, _knock: int = 0) -> void:
		if cd > 0.0:
			return
		cd = 0.45
		emit_signal("hit_by_player", color_name, global_position)
