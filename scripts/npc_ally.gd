extends Area2D
class_name NpcAlly

## Ally NPC with unique gameplay service (ServiceMenu), story dialogue, and position changes after bosses.

enum AllyRole {
	BRAM_BLACKSMITH = 0,
	ELARA_HERBALIST = 1,
	VEX_PEDDLER = 2,
	SIR_ALDRIC_MENTOR = 3
}

@export var ally_role: AllyRole = AllyRole.BRAM_BLACKSMITH
@export var default_dialogue_id: String = "bram_tier1"
@export var paladin_dialogue_id: String = "bram_tier3"
@export var after_warden_dialogue_id: String = ""
@export var act3_free_herb: bool = false
@export var prompt_text: String = "[E] Talk"

var sprite: Sprite2D
var prompt_label: Label
var anim_timer: float = 0.0
var is_talking: bool = false
var talk_timer: float = 0.0
var has_introduced: bool = false
var played_after_warden: bool = false

func _ready() -> void:
	if has_node("Sprite2D"):
		sprite = $Sprite2D
	else:
		sprite = Sprite2D.new()
		sprite.texture = preload("res://assets/sprites/npc_allies_spritesheet.png")
		sprite.hframes = 4
		sprite.vframes = 4
		sprite.position = Vector2(0, -28)
		sprite.scale = Vector2(0.23, 0.23)
		add_child(sprite)

		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(36, 52)
		col.position = Vector2(0, -26)
		col.shape = shape
		add_child(col)

	prompt_label = Label.new()
	prompt_label.text = prompt_text
	prompt_label.position = Vector2(-42, -68)
	prompt_label.add_theme_font_size_override("font_size", 8)
	prompt_label.visible = false
	add_child(prompt_label)

	body_entered.connect(func(b):
		if b is HeroPlayer:
			prompt_label.visible = true
	)
	body_exited.connect(func(b):
		if b is HeroPlayer:
			prompt_label.visible = false
	)

func _physics_process(delta: float) -> void:
	anim_timer += delta
	if talk_timer > 0.0:
		talk_timer -= delta
		if talk_timer <= 0.0:
			is_talking = false
	if sprite and sprite.hframes >= 4 and sprite.vframes >= 4:
		var row := int(ally_role)
		var col := (2 + int(anim_timer * 4.0) % 2) if is_talking else (int(anim_timer * 2.5) % 2)
		sprite.frame_coords = Vector2i(col, row)

func _pick_dialogue(player: HeroPlayer) -> String:
	if after_warden_dialogue_id != "" and StoryState.has_event("boss_warden_defeated") and not played_after_warden:
		played_after_warden = true
		has_introduced = true
		return after_warden_dialogue_id
	if not has_introduced:
		has_introduced = true
		if player.current_tier == HeroPlayer.GearTier.GOTHIC_PALADIN and paladin_dialogue_id != "":
			return paladin_dialogue_id
		return default_dialogue_id
	return ""

func interact(player: HeroPlayer, dialogue_box: Node) -> void:
	is_talking = true
	talk_timer = 2.0
	player.checkpoint_position = global_position + Vector2(0, -4)

	var dlg_id := _pick_dialogue(player)
	if dlg_id != "" and dialogue_box and dialogue_box.has_method("start_dialogue"):
		dialogue_box.dialogue_finished.connect(func(_i: String): _open_menu(player, dialogue_box), CONNECT_ONE_SHOT)
		dialogue_box.start_dialogue(dlg_id)
	else:
		_open_menu(player, dialogue_box)

func _open_menu(player: HeroPlayer, dialogue_box: Node) -> void:
	var menu := ServiceMenu.new()
	add_child(menu)
	menu.open(player, self, dialogue_box, int(ally_role))
