extends Node2D

const NICOLE_WALK_FRAME_1 = preload("res://assets/animations/Nikol/Nikol_khodba1.png")
const NICOLE_WALK_FRAME_2 = preload("res://assets/animations/Nikol/Nikol_khodba2.png")
const NICOLE_PICKUP_FRAME = preload("res://assets/animations/Nikol/Nikol_sidit.png")
const NICOLE_RETURN_FRAME = preload("res://assets/animations/Nikol/Nikol_s_zelyem.png")
const NICOLE_RETURN_DRINK_FRAME = preload("res://assets/animations/Nikol/Nikol_s_zelyem_2.png")
const COLOR_KEY_SHADER = preload("res://assets/shaders/color_key.gdshader")
const NARRATION_POPUP_SCENE = preload("res://scenes/ui/narration_popup.tscn")

@onready var nicole = $Nicole
@onready var sprite = $Nicole/Sprite2D
@onready var time_label = $UI/TimeLabel
@onready var bag_button = $UI/BagButton
@onready var return_potion_button: Button = $UI/ReturnPotionButton
@onready var inventory_panel = $UI/InventoryPanel
@onready var slots_grid = $UI/InventoryPanel/SlotsGrid
@onready var return_potion_slot: Button = $UI/InventoryPanel/ReturnPotionSlot

@onready var cauldron_button = $UI/CauldronButton
@onready var cauldron_icon: TextureRect = $UI/CauldronButton/CauldronIcon
@onready var battle_button = $UI/BattleButton
@onready var cauldron_panel = $UI/CauldronPanel
@onready var cauldron_bag_grid = $UI/CauldronPanel/CauldronBagGrid
@onready var selected_label = $UI/CauldronPanel/SelectedLabel
@onready var brew_button = $UI/CauldronPanel/BrewButton
@onready var result_label = $UI/CauldronPanel/ResultLabel
@onready var return_potion_dialog: ConfirmationDialog = $ReturnPotionDialog

const HUD_RESERVED_HEIGHT: float = 84.0
const WALKABLE_TOP_Y: float = 330.0
const WALKABLE_LEFT_TOP_X: float = 215.0
const WALKABLE_LEFT_BOTTOM_X: float = 130.0
const NICOLE_SCALE: float = 0.4
const NICOLE_SPRITE_BASE_Y: float = -100.0
const PICKUP_SPRITE_DROP: float = 24.0
const WALK_FRAME_DURATION: float = 0.2
const PICKUP_POSE_DURATION: float = 1.5

var target_position: Vector2
var move_speed: float = 250.0
var is_moving: bool = false
var item_to_collect = null
var walk_frame_timer: float = 0.0
var walk_frame_index: int = 0
var is_collecting: bool = false
var pickup_pose_timer: float = 0.0
var return_confirmation_open: bool = false
var return_sequence_active: bool = false
var is_approaching_exit: bool = false
var narration_popup: Control

var selected_for_cauldron: Array[String] = []

func _ready() -> void:
	sprite.texture = NICOLE_WALK_FRAME_1
	sprite.position.y = NICOLE_SPRITE_BASE_Y
	target_position = nicole.position
	bag_button.pressed.connect(_on_bag_button_pressed)
	return_potion_button.pressed.connect(_on_return_potion_pressed)
	return_potion_slot.pressed.connect(_on_return_potion_pressed)
	return_potion_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	return_potion_dialog.min_size = Vector2i(440, 150)
	Global.apply_translucent_dialog_style(return_potion_dialog)
	return_potion_dialog.dialog_text = "Выпить зелье возврата и вернуться в начало уровня?"
	return_potion_dialog.cancel_button_text = "Нет"
	return_potion_dialog.get_ok_button().text = "Да"
	return_potion_dialog.confirmed.connect(_on_return_potion_confirmed)
	return_potion_dialog.canceled.connect(_on_return_potion_canceled)
	bag_button.text = ""
	bag_button.tooltip_text = "Открыть сумку"
	bag_button.icon = Global.get_bag_icon()
	bag_button.add_theme_constant_override("icon_max_width", 68)
	bag_button.expand_icon = true
	cauldron_button.text = ""
	var cauldron_key_material := ShaderMaterial.new()
	cauldron_key_material.shader = COLOR_KEY_SHADER
	cauldron_key_material.set_shader_parameter("key_color", Color.WHITE)
	cauldron_key_material.set_shader_parameter("key_threshold", 0.16)
	cauldron_key_material.set_shader_parameter("key_softness", 0.12)
	cauldron_icon.material = cauldron_key_material
	return_potion_button.text = Global.RETURN_POTION_DISPLAY_TEXT
	return_potion_button.tooltip_text = Global.RETURN_POTION_DESCRIPTION
	return_potion_button.icon = Global.get_return_potion_icon()
	return_potion_button.add_theme_constant_override("icon_max_width", 38)
	return_potion_button.expand_icon = true
	return_potion_slot.text = Global.RETURN_POTION_DISPLAY_TEXT
	return_potion_slot.tooltip_text = Global.RETURN_POTION_DESCRIPTION
	return_potion_slot.icon = Global.get_return_potion_icon()
	return_potion_slot.add_theme_constant_override("icon_max_width", 34)
	return_potion_slot.expand_icon = true
	cauldron_button.pressed.connect(_on_cauldron_button_pressed)
	battle_button.pressed.connect(_on_battle_button_pressed)
	brew_button.pressed.connect(_on_brew_button_pressed)
	update_inventory_ui()
	narration_popup = NARRATION_POPUP_SCENE.instantiate()
	$UI.add_child(narration_popup)
	if not Global.gathering_intro_shown:
		Global.gathering_intro_shown = true
		narration_popup.call("show_message", "Здесь что-то растёт? Наверняка из них можно что-то сварить по этой важной старой книге.")

func _process(delta: float) -> void:
	time_label.text = "Круг: %d | Время: %s" % [Global.loop_count, Global.get_formatted_time()]
	if return_sequence_active:
		return
	if is_collecting:
		pickup_pose_timer -= delta
		if pickup_pose_timer <= 0.0:
			_finish_item_collection()
		return

	if is_moving:
		_advance_walk_animation(delta)
		var movement_step = move_speed * delta
		if nicole.position.distance_to(target_position) <= movement_step:
			nicole.position = target_position
			is_moving = false
			if is_approaching_exit:
				is_approaching_exit = false
				Global.battle_player_hp = 100
				get_tree().change_scene_to_file("res://scenes/battle/battle.tscn")
				return
			elif item_to_collect != null and is_instance_valid(item_to_collect):
				is_collecting = true
				pickup_pose_timer = PICKUP_POSE_DURATION
				sprite.texture = NICOLE_PICKUP_FRAME
				sprite.position.y = NICOLE_SPRITE_BASE_Y + PICKUP_SPRITE_DROP
				_set_room_controls_enabled(false)
			else:
				_set_idle_walk_frame()
		else:
			nicole.position = nicole.position.move_toward(target_position, movement_step)
	else:
		_set_idle_walk_frame()

func _advance_walk_animation(delta: float) -> void:
	walk_frame_timer += delta
	if walk_frame_timer >= WALK_FRAME_DURATION:
		walk_frame_timer = fmod(walk_frame_timer, WALK_FRAME_DURATION)
		walk_frame_index = 1 - walk_frame_index
	sprite.texture = NICOLE_WALK_FRAME_1 if walk_frame_index == 0 else NICOLE_WALK_FRAME_2

func _set_idle_walk_frame() -> void:
	walk_frame_timer = 0.0
	walk_frame_index = 0
	if not is_collecting and not return_confirmation_open and not return_sequence_active:
		sprite.texture = NICOLE_WALK_FRAME_1

func _finish_item_collection() -> void:
	sprite.position.y = NICOLE_SPRITE_BASE_Y
	if item_to_collect != null and is_instance_valid(item_to_collect):
		if Global.add_ingredient(item_to_collect.item_id):
			item_to_collect.queue_free()
			update_inventory_ui()
	item_to_collect = null
	is_collecting = false
	_set_room_controls_enabled(true)
	_set_idle_walk_frame()

func _set_room_controls_enabled(enabled: bool) -> void:
	bag_button.disabled = not enabled
	return_potion_button.disabled = not enabled
	cauldron_button.disabled = not enabled
	battle_button.disabled = not enabled

func _unhandled_input(event: InputEvent) -> void:
	if inventory_panel.visible or cauldron_panel.visible or is_collecting or return_sequence_active or is_approaching_exit:
		return
		
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.position.y >= get_viewport_rect().size.y - HUD_RESERVED_HEIGHT:
			return
		item_to_collect = null
		start_moving_to(event.position)

func walk_to_and_collect(item) -> void:
	if inventory_panel.visible or cauldron_panel.visible or is_collecting or return_sequence_active or is_approaching_exit:
		return
	item_to_collect = item
	var item_center = item.global_position + item.size / 2.0
	start_moving_to(item_center)

func start_moving_to(destination: Vector2) -> void:
	var viewport_size = get_viewport_rect().size
	var half_width: float = 150.0 * NICOLE_SCALE
	var max_y: float = maxf(WALKABLE_TOP_Y, viewport_size.y - HUD_RESERVED_HEIGHT)
	var target_y: float = clampf(destination.y, WALKABLE_TOP_Y, max_y)
	var left_boundary: float = _get_left_walk_boundary(target_y, max_y)
	var max_position = Vector2(
		maxf(left_boundary, viewport_size.x - half_width),
		max_y
	)
	target_position = Vector2(
		clampf(destination.x, left_boundary, max_position.x),
		target_y
	)
	is_moving = true
	walk_frame_timer = 0.0
	walk_frame_index = 0
	
	if target_position.x < nicole.position.x:
		sprite.flip_h = true
	elif target_position.x > nicole.position.x:
		sprite.flip_h = false

func _get_left_walk_boundary(y: float, max_y: float) -> float:
	var depth: float = inverse_lerp(WALKABLE_TOP_Y, max_y, y)
	return lerpf(WALKABLE_LEFT_TOP_X, WALKABLE_LEFT_BOTTOM_X, depth)

func _on_bag_button_pressed() -> void:
	cauldron_panel.visible = false
	inventory_panel.visible = !inventory_panel.visible
	if inventory_panel.visible:
		is_moving = false
		item_to_collect = null
		_set_idle_walk_frame()
		update_inventory_ui()

func _on_return_potion_pressed() -> void:
	if return_confirmation_open or return_sequence_active or is_collecting or is_approaching_exit:
		return
	return_confirmation_open = true
	_update_room_nicole_pose()
	get_tree().paused = true
	return_potion_dialog.popup_centered()

func _on_return_potion_confirmed() -> void:
	return_confirmation_open = false
	return_sequence_active = true
	sprite.texture = NICOLE_RETURN_DRINK_FRAME
	await get_tree().create_timer(2.0, true).timeout
	if is_inside_tree() and not Global.game_over_triggered:
		get_tree().paused = false
		Global.return_to_level_start()

func _on_return_potion_canceled() -> void:
	return_confirmation_open = false
	get_tree().paused = false
	_update_room_nicole_pose()

func _update_room_nicole_pose() -> void:
	if return_sequence_active:
		sprite.texture = NICOLE_RETURN_DRINK_FRAME
	elif return_confirmation_open:
		sprite.texture = NICOLE_RETURN_FRAME
	elif is_collecting:
		sprite.texture = NICOLE_PICKUP_FRAME
	elif is_moving:
		sprite.texture = NICOLE_WALK_FRAME_1 if walk_frame_index == 0 else NICOLE_WALK_FRAME_2
	else:
		_set_idle_walk_frame()

# Обновление общей сумки (показывает и ингредиенты, и сваренные зелья)
func update_inventory_ui() -> void:
	for child in slots_grid.get_children():
		child.queue_free()
		
	for i in range(Global.max_slots):
		var slot = Button.new()
		slot.custom_minimum_size = Vector2(212, 88)
		if i < Global.inventory.size():
			var item = Global.inventory[i]
			slot.text = Global.get_slot_display_text(item)
			slot.autowrap_mode = 3
			var item_icon: Texture2D = Global.get_item_icon(item)
			if item_icon != null:
				slot.icon = item_icon
				slot.add_theme_constant_override("icon_max_width", 42)
				slot.expand_icon = true
			if item.get("type", "") == "potion":
				slot.tooltip_text = item.get("description", "")
			elif item.get("type", "") == "ingredient":
				var ingredient_data: Dictionary = Global.INGREDIENTS_DB.get(item.get("id", ""), {})
				slot.tooltip_text = ingredient_data.get("name", "Ингредиент")
		else:
			slot.text = "Пусто"
		slots_grid.add_child(slot)

func _on_cauldron_button_pressed() -> void:
	inventory_panel.visible = false
	cauldron_panel.visible = !cauldron_panel.visible
	if cauldron_panel.visible:
		is_moving = false
		item_to_collect = null
		_set_idle_walk_frame()
		selected_for_cauldron.clear()
		result_label.text = ""
		update_cauldron_ui()

func _on_battle_button_pressed() -> void:
	if inventory_panel.visible or cauldron_panel.visible or is_collecting or return_sequence_active or is_approaching_exit:
		return
	item_to_collect = null
	is_approaching_exit = true
	_set_room_controls_enabled(false)
	var button_center: Vector2 = battle_button.get_global_transform_with_canvas() * (battle_button.size * 0.5)
	start_moving_to(button_center + Vector2(-100.0, 60.0))

func update_cauldron_ui() -> void:
	for child in cauldron_bag_grid.get_children():
		child.queue_free()
		
	# В котёл можно выбрать ТОЛЬКО ингредиенты из сумки (готовые зелья пропускаем)
	for item in Global.inventory:
		if item["type"] == "ingredient":
			var item_id = item["id"]
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(180, 90)
			btn.text = Global.get_slot_display_text(item)
			if item_id in selected_for_cauldron:
				btn.disabled = true
			btn.pressed.connect(func(): _on_select_ingredient(item_id))
			cauldron_bag_grid.add_child(btn)
		
	var names: Array[String] = []
	for id in selected_for_cauldron:
		names.append(Global.INGREDIENTS_DB[id]["name"])
	selected_label.text = "В котле (%d/3):\n%s" % [selected_for_cauldron.size(), "\n".join(names)]

func _on_select_ingredient(item_id: String) -> void:
	if selected_for_cauldron.size() < 3 and not (item_id in selected_for_cauldron):
		selected_for_cauldron.append(item_id)
		update_cauldron_ui()

func _on_brew_button_pressed() -> void:
	if selected_for_cauldron.is_empty():
		result_label.text = "Выберите хотя бы 1 ингредиент!"
		return
	var msg = Global.brew_potion(selected_for_cauldron)
	selected_for_cauldron.clear()
	result_label.text = msg
	update_cauldron_ui()
	update_inventory_ui()
