extends Area2D
class_name PickupItem

## Map pickups: coins, hearts, food, potions, chests, lore notes, plus crafting materials
## (Bridge Iron, Secret Relic, Wraith Bone, Behemoth Plate) and Antidote Leaves.

enum ItemKind {
	GOLD_COINS = 0,
	CRIMSON_HEART = 1,
	WALL_CHICKEN = 2,
	ARMOR_RELIC = 3,
	POTION_VIAL = 4,
	TREASURE_CHEST = 5,
	LORE_NOTE = 6,
	ANTIDOTE_LEAF = 7,
	BRIDGE_IRON = 8,
	WRAITH_BONE = 9,
	BEHEMOTH_PLATE = 10,
	HEALTH_POTION = 11,
	GIFT_BOTTLE = 12,
	PENDANT_FRAGMENT = 13,
	SEED_SHARD = 14
}

@export var item_kind: ItemKind = ItemKind.GOLD_COINS
@export var gold_value: int = 20
@export var note_id: String = ""

var sprite: Sprite2D
var bob_timer: float = 0.0
var base_y: float = 0.0

func _ready() -> void:
	base_y = position.y
	if has_node("Sprite2D"):
		sprite = $Sprite2D
	else:
		sprite = Sprite2D.new()
		if item_kind == ItemKind.LORE_NOTE:
			sprite.texture = preload("res://assets/sprites/villagers_and_cocoons_spritesheet.png")
			sprite.hframes = 4
			sprite.vframes = 4
		else:
			sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
			sprite.hframes = 6
			sprite.vframes = 3
		sprite.scale = Vector2(0.14, 0.14)
		add_child(sprite)

		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 14.0
		col.shape = shape
		add_child(col)

	match item_kind:
		ItemKind.LORE_NOTE:
			sprite.frame_coords = Vector2i(0, 3)
		ItemKind.ANTIDOTE_LEAF:
			sprite.frame_coords = Vector2i(4, 2)
			sprite.modulate = Color(0.5, 1.0, 0.55)
		ItemKind.BRIDGE_IRON:
			sprite.frame_coords = Vector2i(3, 2)
			sprite.modulate = Color(0.75, 0.8, 0.9)
		ItemKind.WRAITH_BONE:
			sprite.frame_coords = Vector2i(1, 2)
			sprite.modulate = Color(0.9, 0.95, 1.0)
		ItemKind.BEHEMOTH_PLATE:
			sprite.frame_coords = Vector2i(3, 2)
			sprite.modulate = Color(1.0, 0.8, 0.45)
		ItemKind.ARMOR_RELIC:
			sprite.frame_coords = Vector2i(3, 2)
			sprite.modulate = Color(1.0, 0.9, 0.5)
		ItemKind.HEALTH_POTION:
			sprite.frame_coords = Vector2i(4, 2)
			sprite.modulate = Color(1.0, 0.45, 0.45)
		ItemKind.GIFT_BOTTLE:
			sprite.frame_coords = Vector2i(4, 2)
			sprite.modulate = Color(1.0, 0.3, 0.75)
		ItemKind.PENDANT_FRAGMENT, ItemKind.SEED_SHARD:
			sprite.frame_coords = Vector2i(1, 2)
			sprite.modulate = Color(0.45, 1.0, 0.75)
		_:
			sprite.frame_coords = Vector2i(int(item_kind), 2)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	bob_timer += delta * 4.0
	if sprite:
		sprite.position.y = sin(bob_timer) * 3.0
	# Magnetic Soul/Gold/Heart Orb pull (Soul of Darkness feel!)
	if item_kind == ItemKind.GOLD_COINS or item_kind == ItemKind.CRIMSON_HEART:
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		if pl:
			var target := pl.global_position + Vector2(0, -18)
			var dist := global_position.distance_to(target)
			if dist < 92.0 and dist > 2.0:
				global_position = global_position.move_toward(target, 240.0 * delta)

func _toast(player: HeroPlayer, msg: String) -> void:
	player.emit_signal("status_toast", msg)

func _on_body_entered(body: Node) -> void:
	if not body is HeroPlayer:
		return
	var player := body as HeroPlayer
	match item_kind:
		ItemKind.GOLD_COINS:
			player.add_gold(gold_value)
		ItemKind.CRIMSON_HEART:
			player.heal_hp(22)
		ItemKind.WALL_CHICKEN:
			player.heal_hp(65)
			_toast(player, "Secret roast meat! +65 HP!")
		ItemKind.ARMOR_RELIC:
			StoryState.add_material("secret_relic")
			player.add_gold(50)
			_toast(player, "Secret Relic found! Bram needs it for Paladin armour. +50 gold")
		ItemKind.BRIDGE_IRON:
			StoryState.add_material("bridge_iron")
			_toast(player, "Bridge Iron (%d/3 for Bram)" % StoryState.get_material("bridge_iron"))
		ItemKind.WRAITH_BONE:
			StoryState.add_material("wraith_bone")
			_toast(player, "Wraith Bone collected (x%d)" % StoryState.get_material("wraith_bone"))
		ItemKind.BEHEMOTH_PLATE:
			StoryState.add_material("behemoth_plate")
			_toast(player, "Behemoth Plate collected. Bram can use it for a Pendant Seal.")
		ItemKind.ANTIDOTE_LEAF:
			StoryState.add_leaf(1)
			_toast(player, "Antidote Leaf (x%d). Press [G] to use: slow heal, no sap." % StoryState.leaves)
		ItemKind.POTION_VIAL, ItemKind.HEALTH_POTION:
			player.add_potion(1)
			_toast(player, "Got 1 " + StoryState.get_potion_display_name() + "! Press [H] to drink.")
		ItemKind.GIFT_BOTTLE:
			player.add_potion(1)
			var gnotes: Dictionary = StoryState.lore_data.get("gift_bottle_notes", {})
			var gtxt := String(gnotes.get(note_id, "For the road, sweet boy. - V."))
			_toast(player, "Gift Bottle: " + gtxt)
			note_id = "" # handled via gift note toast
		ItemKind.PENDANT_FRAGMENT:
			StoryState.add_material("pendant_fragment")
			StoryState.add_pendant_charge(20)
			_toast(player, "Pendant Fragment found! (+20 Pendant Charge)")
		ItemKind.SEED_SHARD:
			StoryState.add_material("seed_shard")
			StoryState.add_pendant_charge(20)
			_toast(player, "Seed Shard collected! Bram can forge the Pendant Seal.")
		ItemKind.TREASURE_CHEST:
			player.add_gold(60)
			player.add_potion(1)
			_toast(player, "Treasure Chest! +60 Gold & +1 " + StoryState.get_potion_display_name() + "!")
		ItemKind.LORE_NOTE:
			pass
	if note_id != "":
		var note := StoryState.collect_note(note_id)
		if not note.is_empty():
			var title := String(note.get("title", "Note"))
			var txt := String(note.get("text", ""))
			var cnt := str(StoryState.get_notes_count()) + "/" + str(StoryState.lore_note_total)
			player.emit_signal("status_toast", "Note found (" + cnt + "): " + title + " - show Elara to record the names")
			var dlg := get_tree().get_first_node_in_group("dialogue_box")
			if dlg and dlg.has_method("start_custom_lines"):
				player.controls_locked = true
				dlg.start_custom_lines("lore_" + note_id, [
					{"speaker": "NOTE [" + cnt + "] - " + title, "portrait": "", "text": txt}
				])
	queue_free()
