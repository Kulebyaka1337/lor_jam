extends Node2D

@onready var nicole = $Nicole
@onready var sprite = $Nicole/Sprite2D
@onready var time_label = $UI/TimeLabel
@onready var bag_button = $UI/BagButton
@onready var inventory_panel = $UI/InventoryPanel
@onready var slots_grid = $UI/InventoryPanel/SlotsGrid

@onready var cauldron_button = $UI/CauldronButton
@onready var cauldron_panel = $UI/CauldronPanel
@onready var cauldron_bag_grid = $UI/CauldronPanel/CauldronBagGrid
@onready var selected_label = $UI/CauldronPanel/SelectedLabel
@onready var brew_button = $UI/CauldronPanel/BrewButton
@onready var result_label = $UI/CauldronPanel/ResultLabel

const HUD_RESERVED_HEIGHT: float = 84.0

var target_position: Vector2
var move_speed: float = 250.0
var is_moving: bool = false
var item_to_collect = null

var selected_for_cauldron: Array[String] = []

func _ready() -> void:
	target_position = nicole.position
	bag_button.pressed.connect(_on_bag_button_pressed)
	cauldron_button.pressed.connect(_on_cauldron_button_pressed)
	brew_button.pressed.connect(_on_brew_button_pressed)
	update_inventory_ui()

func _process(delta: float) -> void:
	time_label.text = "Круг: %d | Время: %s" % [Global.loop_count, Global.get_formatted_time()]
	
	if is_moving:
		var movement_step = move_speed * delta
		if nicole.position.distance_to(target_position) <= movement_step:
			nicole.position = target_position
			is_moving = false
			if item_to_collect != null and is_instance_valid(item_to_collect):
				if Global.add_ingredient(item_to_collect.item_id):
					item_to_collect.queue_free()
					update_inventory_ui()
				item_to_collect = null
		else:
			nicole.position = nicole.position.move_toward(target_position, movement_step)

func _unhandled_input(event: InputEvent) -> void:
	if inventory_panel.visible or cauldron_panel.visible:
		return
		
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.position.y >= get_viewport_rect().size.y - HUD_RESERVED_HEIGHT:
			return
		item_to_collect = null
		start_moving_to(event.position)

func walk_to_and_collect(item) -> void:
	if inventory_panel.visible or cauldron_panel.visible:
		return
	item_to_collect = item
	var item_center = item.global_position + item.size / 2.0
	start_moving_to(item_center)

func start_moving_to(destination: Vector2) -> void:
	var viewport_size = get_viewport_rect().size
	var half_size = Vector2(32.0, 32.0)
	if sprite.texture != null:
		var texture_size = Vector2(sprite.texture.get_size())
		var sprite_scale = Vector2(absf(sprite.scale.x), absf(sprite.scale.y))
		half_size = texture_size * sprite_scale * 0.5

	var min_position = half_size
	var max_position = Vector2(
		maxf(half_size.x, viewport_size.x - half_size.x),
		maxf(half_size.y, viewport_size.y - HUD_RESERVED_HEIGHT - half_size.y)
	)
	target_position = Vector2(
		clampf(destination.x, min_position.x, max_position.x),
		clampf(destination.y, min_position.y, max_position.y)
	)
	is_moving = true
	
	if target_position.x < nicole.position.x:
		sprite.flip_h = true
	elif target_position.x > nicole.position.x:
		sprite.flip_h = false

func _on_bag_button_pressed() -> void:
	cauldron_panel.visible = false
	inventory_panel.visible = !inventory_panel.visible
	if inventory_panel.visible:
		is_moving = false
		item_to_collect = null
		update_inventory_ui()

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
			if item.get("type", "") == "potion":
				slot.tooltip_text = item.get("description", "")
		else:
			slot.text = "Пусто"
		slots_grid.add_child(slot)

func _on_cauldron_button_pressed() -> void:
	inventory_panel.visible = false
	cauldron_panel.visible = !cauldron_panel.visible
	if cauldron_panel.visible:
		is_moving = false
		item_to_collect = null
		selected_for_cauldron.clear()
		result_label.text = ""
		update_cauldron_ui()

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
