extends Control

@export var enemy_variant: String = "stone"

const PLAYER_MAX_HP: int = 100
const GOLEM_MAX_HP: int = 120
const GOLEM_ARMOR: int = 2
const GOLEM_ATTACK_DAMAGE: int = 12
const GOLEM_HEAVY_ATTACK_DAMAGE: int = 24
const LIGHTNING_DAMAGE: int = 5
const QUICKBAR_LIMIT: int = 3
const LOW_HP_THRESHOLD: int = 30
const NICOLE_DAMAGE_POSE_DURATION: float = 1.75
const WIZARD_BATTLE_SCENE: String = "res://scenes/battle/battle_wizard.tscn"

const NICOLE_IDLE_FRAME = preload("res://assets/animations/Nikol/Nikol_khodba1.png")
const NICOLE_POTION_FRAME = preload("res://assets/animations/Nikol/Nikol_s_zelyem.png")
const NICOLE_DRINK_FRAME = preload("res://assets/animations/Nikol/Nikol_s_zelyem_2.png")
const NICOLE_HURT_FRAME = preload("res://assets/animations/Nikol/Nikol_nedovolna.png")
const NICOLE_FEAR_FRAME = preload("res://assets/animations/Nikol/Nikol_boitsya.png")
const NICOLE_LIGHTNING_FRAME = preload("res://assets/animations/Nikol/Nikol_puskaet_molniyu.png")
const COLOR_KEY_SHADER = preload("res://assets/shaders/color_key.gdshader")
const NARRATION_POPUP_SCENE = preload("res://scenes/ui/narration_popup.tscn")

@onready var turn_label: Label = $TurnLabel
@onready var timer_label: Label = $TimerLabel
@onready var message_label: Label = $MessageLabel
@onready var player_hp_label: Label = $PlayerHPLabel
@onready var player_hp_bar: ProgressBar = $PlayerHPBar
@onready var golem_hp_label: Label = $GolemHPLabel
@onready var golem_hp_bar: ProgressBar = $GolemHPBar
@onready var golem_status_label: Label = $GolemStatusLabel
@onready var potion_list: HBoxContainer = $PotionList
@onready var bag_button: Button = $BagButton
@onready var cauldron_button: Button = $CauldronButton
@onready var cauldron_icon: TextureRect = $CauldronButton/CauldronIcon
@onready var lightning_button: Button = $LightningButton
@onready var return_potion_button: Button = $ReturnPotionButton
@onready var return_potion_dialog: ConfirmationDialog = $ReturnPotionDialog
@onready var nicole_image: TextureRect = $NicoleImage
@onready var inventory_panel: Panel = $InventoryPanel
@onready var inventory_grid: GridContainer = $InventoryPanel/InventoryGrid
@onready var close_inventory_button: Button = $InventoryPanel/CloseInventoryButton
@onready var cauldron_panel: Panel = $CauldronPanel
@onready var cauldron_ingredients_grid: GridContainer = $CauldronPanel/IngredientsGrid
@onready var cauldron_selected_label: Label = $CauldronPanel/SelectedIngredientsLabel
@onready var cauldron_brew_button: Button = $CauldronPanel/BrewButton
@onready var cauldron_result_label: Label = $CauldronPanel/ResultLabel
@onready var cauldron_close_button: Button = $CauldronPanel/CloseButton
@onready var golem_sprite: AnimatedSprite2D = $GolemPanel/GolemSprite
@onready var enemy_target_button: Button = $GolemPanel/EnemyTargetButton
@onready var death_door_overlay: Control = $DeathDoorOverlay
@onready var death_door_message: Label = $DeathDoorOverlay/DeathDoorPanel/DeathDoorMessage
@onready var death_door_countdown: Label = $DeathDoorOverlay/DeathDoorPanel/DeathDoorCountdown
@onready var death_door_potion_button: Button = $DeathDoorOverlay/DeathDoorPanel/DeathDoorPotionButton

var selected_potion: Dictionary = {}
var selected_potion_index: int = -1
var action_target_selected: bool = false
var battle_finished: bool = false
var action_in_progress: bool = false
var player_hp: int = PLAYER_MAX_HP
var golem_hp: int = GOLEM_MAX_HP
var golem_max_hp: int = GOLEM_MAX_HP
var golem_armor: int = GOLEM_ARMOR
var golem_attack_damage: int = GOLEM_ATTACK_DAMAGE
var golem_heavy_attack_damage: int = GOLEM_HEAVY_ATTACK_DAMAGE
var enemy_display_name: String = "Голем"
var golem_traits: Array[String] = ["stone", "normal_golem"]
var golem_statuses: Array[Dictionary] = []
var golem_vulnerability_multiplier: float = 1.0
var golem_preparing_heavy_attack: bool = false
var selected_for_cauldron: Array[String] = []
var nicole_damage_pose_active: bool = false
var nicole_lightning_pose_active: bool = false
var return_confirmation_open: bool = false
var return_sequence_active: bool = false
var death_door_active: bool = false
var death_door_time_remaining: float = 5.0
var intro_popup: Control

func _process(delta: float) -> void:
	timer_label.text = "Время: %s" % Global.get_formatted_time()
	if not death_door_active:
		return
	death_door_time_remaining = maxf(0.0, death_door_time_remaining - delta)
	death_door_countdown.text = "До конца: %d сек." % ceili(death_door_time_remaining)
	if death_door_time_remaining <= 0.0:
		death_door_active = false
		Global.end_game("death")

func _ready() -> void:
	_configure_encounter()
	_update_health_ui()

	bag_button.pressed.connect(_on_bag_button_pressed)
	cauldron_button.pressed.connect(_on_cauldron_button_pressed)
	lightning_button.pressed.connect(_on_lightning_button_pressed)
	return_potion_button.pressed.connect(_on_return_potion_pressed)
	death_door_potion_button.pressed.connect(_on_death_door_potion_pressed)
	death_door_potion_button.icon = Global.get_return_potion_icon()
	death_door_potion_button.add_theme_constant_override("icon_max_width", 42)
	death_door_potion_button.expand_icon = true
	return_potion_button.text = Global.RETURN_POTION_DISPLAY_TEXT
	return_potion_button.tooltip_text = Global.RETURN_POTION_DESCRIPTION
	return_potion_button.icon = Global.get_return_potion_icon()
	return_potion_button.add_theme_constant_override("icon_max_width", 38)
	return_potion_button.expand_icon = true
	bag_button.text = ""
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
	return_potion_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	return_potion_dialog.min_size = Vector2i(440, 150)
	Global.apply_translucent_dialog_style(return_potion_dialog)
	return_potion_dialog.dialog_text = "Выпить зелье возврата и вернуться в начало уровня?"
	return_potion_dialog.cancel_button_text = "Нет"
	return_potion_dialog.get_ok_button().text = "Да"
	return_potion_dialog.confirmed.connect(_on_return_potion_confirmed)
	return_potion_dialog.canceled.connect(_on_return_potion_canceled)
	_update_nicole_pose()
	close_inventory_button.pressed.connect(_on_close_inventory_pressed)
	cauldron_brew_button.pressed.connect(_on_cauldron_brew_pressed)
	cauldron_close_button.pressed.connect(_on_close_cauldron_pressed)
	enemy_target_button.pressed.connect(_on_enemy_target_pressed)
	cauldron_panel.hide()
	death_door_overlay.hide()
	enemy_target_button.disabled = true
	enemy_target_button.hide()
	golem_sprite.play("moving")
	_refresh_potion_list()
	_refresh_inventory()
	if _get_potion_count() == 0:
		message_label.text = "Зелий нет — используй молнию или свари зелье из растений."
	else:
		message_label.text = "Выбери зелье, используй молнию или свари новое."
	if enemy_variant != "wizard" and not Global.first_golem_intro_shown:
		Global.first_golem_intro_shown = true
		intro_popup = NARRATION_POPUP_SCENE.instantiate()
		add_child(intro_popup)
		intro_popup.connect("dismissed", _on_first_golem_intro_dismissed)
		action_in_progress = true
		_set_player_actions_enabled(false)
		intro_popup.call("show_message", "О нет! Стражи Старой цивилизации всё ещё живы! Мне придётся сразиться за побег.")

func _configure_encounter() -> void:
	if enemy_variant == "wizard":
		player_hp = clampi(Global.battle_player_hp, 1, PLAYER_MAX_HP)
		golem_max_hp = 150
		golem_armor = 1
		golem_attack_damage = 16
		golem_heavy_attack_damage = 28
		enemy_display_name = "Голем-маг"
		golem_traits = ["stone", "wizard_golem"]
	else:
		player_hp = PLAYER_MAX_HP
		Global.battle_player_hp = PLAYER_MAX_HP
		golem_max_hp = GOLEM_MAX_HP
		golem_armor = GOLEM_ARMOR
		golem_attack_damage = GOLEM_ATTACK_DAMAGE
		golem_heavy_attack_damage = GOLEM_HEAVY_ATTACK_DAMAGE
		enemy_display_name = "Голем"
		golem_traits = ["stone", "normal_golem"]
	golem_hp = golem_max_hp
	turn_label.text = "Ход Николь"

func _on_first_golem_intro_dismissed() -> void:
	if battle_finished:
		return
	action_in_progress = false
	_set_player_actions_enabled(true)
	_update_nicole_pose()

func _refresh_potion_list() -> void:
	for child in potion_list.get_children():
		child.queue_free()

	var shown_count: int = 0
	for inventory_index in range(Global.inventory.size()):
		var item: Dictionary = Global.inventory[inventory_index]
		if item.get("type", "") != "potion":
			continue
		if shown_count >= QUICKBAR_LIMIT:
			break

		var potion: Dictionary = item
		var button = Button.new()
		button.custom_minimum_size = Vector2(140, 76)
		button.add_theme_font_size_override("font_size", 10)
		button.autowrap_mode = 3
		button.text = "%s\n%d ед. урона" % [potion.get("name", "Зелье"), potion.get("power", 0)]
		button.icon = Global.get_item_icon(potion)
		button.add_theme_constant_override("icon_max_width", 48)
		button.expand_icon = true
		button.tooltip_text = potion.get("description", potion.get("name", "Зелье"))
		button.disabled = battle_finished or action_in_progress
		button.pressed.connect(_on_potion_selected.bind(inventory_index))
		potion_list.add_child(button)
		shown_count += 1

func _refresh_inventory() -> void:
	for child in inventory_grid.get_children():
		child.queue_free()

	for index in range(Global.max_slots):
		var button = Button.new()
		button.custom_minimum_size = Vector2(220, 112)
		if index < Global.inventory.size():
			var item: Dictionary = Global.inventory[index]
			button.text = Global.get_slot_display_text(item)
			button.autowrap_mode = 3
			button.icon = Global.get_item_icon(item)
			button.add_theme_constant_override("icon_max_width", 52)
			button.expand_icon = true
			if item.get("type", "") == "potion":
				button.tooltip_text = item.get("description", item.get("name", "Зелье"))
				button.disabled = battle_finished or action_in_progress
				button.pressed.connect(_on_potion_selected.bind(index))
			else:
				button.disabled = true
		else:
			button.text = "Пусто"
			button.disabled = true
		inventory_grid.add_child(button)

	var return_slot = Button.new()
	return_slot.custom_minimum_size = Vector2(220, 90)
	return_slot.text = Global.RETURN_POTION_DISPLAY_TEXT
	return_slot.tooltip_text = Global.RETURN_POTION_DESCRIPTION
	return_slot.icon = Global.get_return_potion_icon()
	return_slot.add_theme_constant_override("icon_max_width", 38)
	return_slot.expand_icon = true
	return_slot.pressed.connect(_on_return_potion_pressed)
	inventory_grid.add_child(return_slot)

func _get_potion_count() -> int:
	var count: int = 0
	for item in Global.inventory:
		if item.get("type", "") == "potion":
			count += 1
	return count

func _on_potion_selected(inventory_index: int) -> void:
	if battle_finished or action_in_progress or inventory_index < 0 or inventory_index >= Global.inventory.size():
		return
	var item: Dictionary = Global.inventory[inventory_index]
	if item.get("type", "") != "potion":
		return
	selected_potion = item.duplicate(true)
	selected_potion_index = inventory_index
	action_target_selected = false
	_update_nicole_pose()
	enemy_target_button.disabled = false
	enemy_target_button.show()
	enemy_target_button.text = "Выбрать голема"
	turn_label.text = "Ход Николь — выбор цели"
	message_label.text = "Выбрано: %s. Нажми на голема, чтобы подтвердить цель." % selected_potion.get("name", "Зелье")
	inventory_panel.hide()
	_refresh_potion_list()

func _on_enemy_target_pressed() -> void:
	if battle_finished or action_in_progress or selected_potion.is_empty():
		message_label.text = "Сначала выбери зелье."
		return
	if action_target_selected:
		return

	action_target_selected = true
	_update_nicole_pose()
	enemy_target_button.text = "Голем выбран"
	enemy_target_button.disabled = true
	enemy_target_button.hide()
	await _resolve_selected_potion()

func _on_lightning_button_pressed() -> void:
	if battle_finished or action_in_progress:
		return

	action_in_progress = true
	_set_player_actions_enabled(false)
	inventory_panel.hide()
	cauldron_panel.hide()
	selected_potion.clear()
	selected_potion_index = -1
	action_target_selected = false
	enemy_target_button.hide()
	nicole_lightning_pose_active = true
	_update_nicole_pose()
	message_label.text = "Николь вызывает молнию..."
	await _play_golem_animation("hit")
	nicole_lightning_pose_active = false
	_update_nicole_pose()

	var damage: int = LIGHTNING_DAMAGE
	if golem_vulnerability_multiplier > 1.0:
		damage = int(round(float(damage) * golem_vulnerability_multiplier))
		golem_vulnerability_multiplier = 1.0
	golem_hp = maxi(0, golem_hp - damage)
	_update_health_ui()

	var result_message: String = "Молния наносит %s %d урона." % [enemy_display_name.to_lower(), damage]
	if golem_hp <= 0:
		await _play_golem_animation("victory", false)
		_finish_battle(true, result_message + " %s повержен!" % enemy_display_name)
		return

	await _take_golem_turn(result_message)
	_finish_player_action()

func _resolve_selected_potion() -> void:
	if selected_potion_index < 0 or selected_potion_index >= Global.inventory.size():
		message_label.text = "Выбранное зелье больше не находится в сумке."
		selected_potion.clear()
		selected_potion_index = -1
		action_target_selected = false
		_update_nicole_pose()
		enemy_target_button.disabled = true
		enemy_target_button.hide()
		_refresh_potion_list()
		return

	var potion: Dictionary = Global.inventory[selected_potion_index]
	if potion.get("type", "") != "potion":
		message_label.text = "Выбранный предмет нельзя использовать в бою."
		selected_potion.clear()
		selected_potion_index = -1
		action_target_selected = false
		_update_nicole_pose()
		enemy_target_button.disabled = true
		enemy_target_button.hide()
		_refresh_potion_list()
		return

	action_in_progress = true
	_set_player_actions_enabled(false)
	inventory_panel.hide()
	cauldron_panel.hide()

	var potion_name: String = potion.get("name", "Зелье")
	message_label.text = "%s летит в сторону голема..." % potion_name
	await _play_golem_animation("hit")

	var damage: int = int(potion.get("power", 0))
	var target_condition: String = potion.get("target_condition", "")
	var target_condition_met: bool = target_condition == "" or _golem_has_condition(target_condition)
	if not target_condition_met:
		damage = 0
	if damage > 0 and golem_vulnerability_multiplier > 1.0:
		damage = int(round(float(damage) * golem_vulnerability_multiplier))
		golem_vulnerability_multiplier = 1.0
	var damage_type: String = potion.get("damage_type", "")
	var armor_absorbed: int = 0
	if damage > 0 and damage_type != "pure" and not _potion_ignores_armor(potion):
		armor_absorbed = mini(golem_armor, damage)
		damage -= armor_absorbed
	golem_hp = maxi(0, golem_hp - damage)

	var effect_messages = _apply_potion_effects(potion)
	Global.inventory.remove_at(selected_potion_index)
	selected_potion.clear()
	selected_potion_index = -1
	action_target_selected = false
	_update_nicole_pose()
	_refresh_potion_list()
	_refresh_inventory()
	_update_health_ui()

	var result_message = "%s наносит %s %d урона." % [potion_name, enemy_display_name.to_lower(), damage]
	if not target_condition_met:
		result_message += " Условие для этой цели не выполнено."
	elif armor_absorbed > 0:
		result_message += " Броня поглотила %d." % armor_absorbed
	if not effect_messages.is_empty():
		result_message += "\n" + "; ".join(effect_messages)
	if golem_hp <= 0:
		await _play_golem_animation("victory", false)
		_finish_battle(true, result_message + " %s повержен!" % enemy_display_name)
		return

	await _take_golem_turn(result_message)
	_finish_player_action()

func _apply_potion_effects(potion: Dictionary) -> Array[String]:
	var messages: Array[String] = []
	for effect in potion.get("effects", []):
		match effect.get("id", ""):
			"armor_break":
				var previous_armor = golem_armor
				golem_armor = maxi(0, golem_armor - int(effect.get("amount", 1)))
				messages.append("броня голема снижена с %d до %d" % [previous_armor, golem_armor])
			"destroy_armor":
				golem_armor = 0
				messages.append("броня голема разрушена")
			"skip_turn", "freeze", "stun":
				var turns = int(effect.get("turns", 1))
				golem_statuses.append({"id": effect["id"], "turns": turns})
				messages.append("голем пропустит ходов: %d" % turns)
			"next_damage_multiplier":
				golem_vulnerability_multiplier = float(effect.get("value", 1.5))
				messages.append("следующая атака по голему усилена на 50%")
			"instant_kill":
				if effect.get("enemy_type", "") == "normal_golem":
					golem_hp = 0
					messages.append("обычный голем мгновенно расплавлен")
			"interrupt_heavy_attack":
				if golem_preparing_heavy_attack:
					golem_preparing_heavy_attack = false
					messages.append("подготовка сильной атаки прервана")
				else:
					messages.append("голем не готовил сильную атаку")
			"ignore_defenses":
				if effect.get("armor", false):
					messages.append("зелье игнорирует броню")
	return messages

func _take_golem_turn(previous_message: String) -> void:
	turn_label.text = "%s: ход" % enemy_display_name
	if _consume_control_statuses():
		_update_health_ui()
		turn_label.text = "Ход Николь"
		message_label.text = previous_message + "\n%s пропускает ход." % enemy_display_name
		enemy_target_button.disabled = true
		enemy_target_button.hide()
		enemy_target_button.text = "Выбрать голема"
		return

	var attack_damage: int = golem_attack_damage
	var attack_description: String = "обычную атаку"
	if golem_preparing_heavy_attack:
		attack_damage = golem_heavy_attack_damage
		attack_description = "сильную атаку"
		golem_preparing_heavy_attack = false
	else:
		golem_preparing_heavy_attack = true
	message_label.text = "%s готовится атаковать..." % enemy_display_name
	await _play_golem_animation("attack")
	player_hp = maxi(0, player_hp - attack_damage)
	_update_health_ui()
	await _play_nicole_damage_reaction()
	if player_hp <= 0:
		_start_death_door()
		return

	turn_label.text = "Ход Николь"
	message_label.text = previous_message + "\n%s наносит %d урона (%s). Теперь ход Николь." % [enemy_display_name, attack_damage, attack_description]
	enemy_target_button.disabled = true
	enemy_target_button.hide()
	enemy_target_button.text = "Выбрать голема"

func _play_golem_animation(animation_name: StringName, return_to_moving: bool = true) -> void:
	if golem_sprite.sprite_frames == null or not golem_sprite.sprite_frames.has_animation(animation_name):
		return
	golem_sprite.play(animation_name)
	await golem_sprite.animation_finished
	if return_to_moving and not battle_finished:
		golem_sprite.play("moving")

func _play_nicole_damage_reaction() -> void:
	nicole_damage_pose_active = true
	_update_nicole_pose()
	await get_tree().create_timer(NICOLE_DAMAGE_POSE_DURATION, false).timeout
	nicole_damage_pose_active = false
	_update_nicole_pose()

func _update_nicole_pose() -> void:
	if return_sequence_active:
		nicole_image.texture = NICOLE_DRINK_FRAME
	elif death_door_active:
		nicole_image.texture = NICOLE_FEAR_FRAME
	elif return_confirmation_open:
		nicole_image.texture = NICOLE_POTION_FRAME
	elif nicole_damage_pose_active:
		nicole_image.texture = NICOLE_HURT_FRAME
	elif nicole_lightning_pose_active:
		nicole_image.texture = NICOLE_LIGHTNING_FRAME
	elif not selected_potion.is_empty() and not action_target_selected:
		nicole_image.texture = NICOLE_POTION_FRAME
	elif player_hp <= LOW_HP_THRESHOLD:
		nicole_image.texture = NICOLE_FEAR_FRAME
	else:
		nicole_image.texture = NICOLE_IDLE_FRAME

func _set_player_actions_enabled(enabled: bool) -> void:
	var can_act: bool = enabled and not battle_finished and not death_door_active
	bag_button.disabled = not can_act
	cauldron_button.disabled = not can_act
	lightning_button.disabled = not can_act
	enemy_target_button.visible = can_act and not selected_potion.is_empty()
	enemy_target_button.disabled = not can_act or selected_potion.is_empty()
	for button in potion_list.get_children():
		button.disabled = not can_act

func _finish_player_action() -> void:
	action_in_progress = false
	_update_nicole_pose()
	if not battle_finished:
		_set_player_actions_enabled(true)

func _start_death_door() -> void:
	death_door_active = true
	death_door_time_remaining = 5.0
	battle_finished = true
	action_in_progress = true
	selected_potion.clear()
	selected_potion_index = -1
	action_target_selected = false
	death_door_message.text = "Чтобы спастись, нужно применить последнее зелье, иначе путь окончен. Я не хочу умирать."
	death_door_countdown.text = "До конца: 5 сек."
	death_door_overlay.show()
	inventory_panel.hide()
	cauldron_panel.hide()
	return_potion_dialog.hide()
	_set_player_actions_enabled(false)
	_update_nicole_pose()

func _on_death_door_potion_pressed() -> void:
	if not death_door_active:
		return
	death_door_active = false
	death_door_overlay.hide()
	return_sequence_active = true
	nicole_image.texture = NICOLE_DRINK_FRAME
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree() and not Global.game_over_triggered:
		Global.return_to_level_start()

func _consume_control_statuses() -> bool:
	var skipped_turn = false
	for index in range(golem_statuses.size() - 1, -1, -1):
		var status: Dictionary = golem_statuses[index].duplicate(true)
		if status.get("id", "") in ["skip_turn", "freeze", "stun"]:
			skipped_turn = true
			status["turns"] = int(status.get("turns", 1)) - 1
		if int(status.get("turns", 0)) <= 0:
			golem_statuses.remove_at(index)
		else:
			golem_statuses[index] = status
	return skipped_turn

func _update_health_ui() -> void:
	player_hp_bar.max_value = PLAYER_MAX_HP
	player_hp_bar.value = player_hp
	player_hp_label.text = "Николь: %d / %d HP" % [player_hp, PLAYER_MAX_HP]
	golem_hp_bar.max_value = golem_max_hp
	golem_hp_bar.value = golem_hp
	golem_hp_label.text = "%s: %d / %d HP" % [enemy_display_name, golem_hp, golem_max_hp]
	var status_text = "Броня: %d" % golem_armor
	for status in golem_statuses:
		status_text += " · %s (%d)" % [_get_status_name(status.get("id", "")), int(status.get("turns", 0))]
	if golem_vulnerability_multiplier > 1.0:
		status_text += " · Уязвимость +50%"
	if golem_preparing_heavy_attack:
		status_text += " · Готовит сильную атаку"
	golem_status_label.text = status_text

func _golem_has_condition(condition: String) -> bool:
	if condition == "stone_or_brittle":
		return "stone" in golem_traits or "brittle" in golem_traits
	return condition in golem_traits

func _potion_ignores_armor(potion: Dictionary) -> bool:
	for effect in potion.get("effects", []):
		if effect.get("id", "") == "ignore_defenses" and effect.get("armor", false):
			return true
	return false

func _get_status_name(status_id: String) -> String:
	match status_id:
		"skip_turn": return "пропуск хода"
		"freeze": return "заморозка"
		"stun": return "оглушение"
	return status_id

func _finish_battle(victory: bool, result_message: String) -> void:
	battle_finished = true
	action_in_progress = false
	action_target_selected = false
	nicole_lightning_pose_active = false
	_update_nicole_pose()
	turn_label.text = "Победа!" if victory else "Поражение"
	message_label.text = result_message
	if not victory:
		message_label.text += "\nСражение окончено. Используй зелье возврата, чтобы вернуться в комнату."
	var advance_to_wizard: bool = victory and enemy_variant != "wizard"
	bag_button.disabled = advance_to_wizard
	return_potion_button.disabled = advance_to_wizard
	enemy_target_button.disabled = true
	enemy_target_button.hide()
	lightning_button.disabled = true
	cauldron_button.disabled = true
	cauldron_brew_button.disabled = true
	cauldron_panel.hide()
	for button in potion_list.get_children():
		button.disabled = true
	_refresh_inventory()
	if advance_to_wizard:
		await get_tree().create_timer(2.0).timeout
		if is_inside_tree() and not Global.game_over_triggered:
			Global.battle_player_hp = player_hp
			get_tree().change_scene_to_file(WIZARD_BATTLE_SCENE)

func _on_bag_button_pressed() -> void:
	if action_in_progress:
		return
	cauldron_panel.hide()
	inventory_panel.visible = not inventory_panel.visible
	if inventory_panel.visible:
		_refresh_inventory()

func _on_cauldron_button_pressed() -> void:
	if battle_finished or action_in_progress:
		return
	inventory_panel.hide()
	cauldron_panel.visible = not cauldron_panel.visible
	if cauldron_panel.visible:
		selected_potion.clear()
		selected_potion_index = -1
		action_target_selected = false
		_update_nicole_pose()
		enemy_target_button.disabled = true
		enemy_target_button.hide()
		enemy_target_button.text = "Выбрать голема"
		_refresh_potion_list()
		selected_for_cauldron.clear()
		cauldron_result_label.text = ""
		_refresh_cauldron_ui()

func _refresh_cauldron_ui() -> void:
	for child in cauldron_ingredients_grid.get_children():
		child.queue_free()

	var ingredient_count: int = 0
	for item in Global.inventory:
		if item.get("type", "") != "ingredient":
			continue
		ingredient_count += 1
		var item_id: String = item.get("id", "")
		var ingredient_button = Button.new()
		ingredient_button.custom_minimum_size = Vector2(180, 90)
		ingredient_button.autowrap_mode = 3
		ingredient_button.text = Global.get_slot_display_text(item)
		ingredient_button.icon = Global.get_item_icon(item)
		ingredient_button.add_theme_constant_override("icon_max_width", 48)
		ingredient_button.expand_icon = true
		ingredient_button.disabled = item_id in selected_for_cauldron or selected_for_cauldron.size() >= 3
		ingredient_button.pressed.connect(_on_cauldron_ingredient_selected.bind(item_id))
		cauldron_ingredients_grid.add_child(ingredient_button)

	var selected_names: Array[String] = []
	for item_id in selected_for_cauldron:
		var ingredient_data: Dictionary = Global.INGREDIENTS_DB.get(item_id, {"name": item_id})
		selected_names.append(ingredient_data.get("name", item_id))
	cauldron_selected_label.text = "В котле (%d/3):\n%s" % [selected_for_cauldron.size(), "\n".join(selected_names)]
	if ingredient_count == 0:
		cauldron_result_label.text = "В рюкзаке не осталось растений."
	cauldron_brew_button.disabled = selected_for_cauldron.is_empty()

func _on_cauldron_ingredient_selected(item_id: String) -> void:
	if selected_for_cauldron.size() >= 3 or item_id in selected_for_cauldron:
		return
	selected_for_cauldron.append(item_id)
	_refresh_cauldron_ui()

func _on_cauldron_brew_pressed() -> void:
	if battle_finished or action_in_progress or selected_for_cauldron.is_empty():
		return

	var result: Dictionary = Global.brew_potion_with_result(selected_for_cauldron)
	cauldron_result_label.text = str(result.get("message", "Не удалось сварить зелье."))
	if not result.get("success", false):
		return

	var brewed_potion: Dictionary = Global.inventory.back()
	var action_message: String = "Николь сварила %s (%d урона)." % [
		brewed_potion.get("name", "зелье"),
		int(brewed_potion.get("power", 0))
	]
	action_in_progress = true
	_set_player_actions_enabled(false)
	selected_for_cauldron.clear()
	_refresh_potion_list()
	_refresh_inventory()
	_refresh_cauldron_ui()
	cauldron_panel.hide()
	await _take_golem_turn(action_message)
	_finish_player_action()

func _on_close_cauldron_pressed() -> void:
	cauldron_panel.hide()

func _on_return_potion_pressed() -> void:
	if return_confirmation_open or return_sequence_active:
		return
	return_confirmation_open = true
	_update_nicole_pose()
	get_tree().paused = true
	return_potion_dialog.popup_centered()

func _on_return_potion_confirmed() -> void:
	return_confirmation_open = false
	return_sequence_active = true
	_update_nicole_pose()
	await get_tree().create_timer(2.0, true).timeout
	if is_inside_tree() and not Global.game_over_triggered:
		get_tree().paused = false
		Global.return_to_level_start()

func _on_return_potion_canceled() -> void:
	return_confirmation_open = false
	get_tree().paused = false
	_update_nicole_pose()

func _on_close_inventory_pressed() -> void:
	inventory_panel.hide()
