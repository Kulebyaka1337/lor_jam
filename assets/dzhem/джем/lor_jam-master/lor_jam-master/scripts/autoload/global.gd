extends Node

const INGREDIENTS_DB = {
	"ing_plant_fire": {"name": "Пепельный вьюнок", "stat": "Огонь", "stat_id": "fire"},
	"ing_plant_acid": {"name": "Трупный плющ", "stat": "Кислота", "stat_id": "acid"},
	"ing_plant_cold": {"name": "Могильный пустоцвет", "stat": "Холод", "stat_id": "cold"},
	"ing_plant_boom": {"name": "Гремучий корень", "stat": "Взрыв", "stat_id": "boom"},
	"ing_mush_fire": {"name": "Серный сморчок", "stat": "Огонь", "stat_id": "fire"},
	"ing_mush_acid": {"name": "Купоросная поганка", "stat": "Кислота", "stat_id": "acid"},
	"ing_mush_cold": {"name": "Инеевик", "stat": "Холод", "stat_id": "cold"},
	"ing_mush_boom": {"name": "Пороховой дождевик", "stat": "Взрыв", "stat_id": "boom"},
	"ing_body_fire": {"name": "Угольное сердце", "stat": "Огонь", "stat_id": "fire"},
	"ing_body_acid": {"name": "Железа могильщика", "stat": "Кислота", "stat_id": "acid"},
	"ing_body_cold": {"name": "Крыло нетопыря", "stat": "Холод", "stat_id": "cold"},
	"ing_body_boom": {"name": "Желчный пузырь упыря", "stat": "Взрыв", "stat_id": "boom"}
}

const STAT_NAMES = {
	"fire": "Огонь",
	"acid": "Кислота",
	"cold": "Холод",
	"boom": "Взрыв"
}

# Рецепты хранят боевые параметры отдельно от интерфейса.
# target_mode: single — одна цель, all — все враги в зале.
const RECIPES = {
	# Один ингредиент
	"fire": {
		"id": "fire_flask", "name": "Ведьмин уголь", "power": 15,
		"damage_type": "fire", "target_mode": "single", "target_condition": "",
		"effects": [], "description": "15 ед. урона огнём по одной цели."
	},
	"acid": {
		"id": "acid_flask", "name": "Едкий купорос", "power": 15,
		"damage_type": "acid", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "armor_break", "amount": 1, "target_mode": "single"}],
		"description": "15 ед. урона кислотой и снимает 1 ед. брони с одной цели."
	},
	"cold": {
		"id": "ice_flask", "name": "Дыхание склепа", "power": 10,
		"damage_type": "cold", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "skip_turn", "turns": 1, "target_mode": "single"}],
		"description": "10 ед. урона холодом; цель пропускает следующий ход."
	},
	"boom": {
		"id": "pop_flask", "name": "Пороховая петарда", "power": 15,
		"damage_type": "impact", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "interrupt_heavy_attack", "target_mode": "single"}],
		"description": "15 ед. ударного урона; прерывает подготовку сильной атаки."
	},

	# Два одинаковых ингредиента
	"fire|fire": {
		"id": "volatile_fire", "name": "Гремучая смола", "power": 35,
		"damage_type": "fire", "target_mode": "single", "target_condition": "",
		"effects": [], "description": "35 ед. урона огнём по одной цели."
	},
	"acid|acid": {
		"id": "acid_concentrate", "name": "Царская водка", "power": 30,
		"damage_type": "acid", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "destroy_armor", "target_mode": "single"}],
		"description": "30 ед. урона кислотой; полностью разъедает броню голема."
	},
	"cold|cold": {
		"id": "deep_freeze", "name": "Ледяные оковы", "power": 25,
		"damage_type": "cold", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "freeze", "turns": 2, "target_mode": "single"}],
		"description": "25 ед. урона холодом и заморозка цели на 2 хода."
	},
	"boom|boom": {
		"id": "dynamite_flask", "name": "Шахтерский заряд", "power": 35,
		"damage_type": "impact", "target_mode": "single", "target_condition": "",
		"effects": [], "description": "35 ед. ударного урона по одной цели."
	},

	# Две разные стихии
	"acid|boom": {
		"id": "acid_fog", "name": "Ядовитый туман", "power": 20,
		"damage_type": "acid", "target_mode": "all", "target_condition": "",
		"effects": [{"id": "armor_break", "amount": 1, "target_mode": "all"}],
		"description": "20 ед. урона кислотой всем врагам; снимает 1 ед. брони с каждого."
	},
	"acid|cold": {
		"id": "crystallization", "name": "Хрупкий кристалл", "power": 30,
		"damage_type": "cold_acid", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "next_damage_multiplier", "value": 1.5, "target_mode": "single"}],
		"description": "30 ед. урона холодом и кислотой; следующая атака по цели наносит на 50% больше урона."
	},
	"acid|fire": {
		"id": "boiling_acid", "name": "Кипящая желчь", "power": 45,
		"damage_type": "acid", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "ignore_defenses", "armor": true, "resistances": true, "target_mode": "single"}],
		"description": "45 ед. урона; игнорирует броню и сопротивления цели."
	},
	"boom|cold": {
		"id": "cryo_grenade", "name": "Морозная шрапнель", "power": 20,
		"damage_type": "cold", "target_mode": "all", "target_condition": "",
		"effects": [{"id": "stun", "turns": 1, "target_mode": "all"}],
		"description": "20 ед. урона холодом всем врагам; оглушает их на 1 ход."
	},
	"boom|fire": {
		"id": "fire_bomb", "name": "Адское пламя", "power": 25,
		"damage_type": "fire", "target_mode": "all", "target_condition": "",
		"effects": [], "description": "25 ед. урона огнём всем врагам в зале."
	},
	"cold|fire": {
		"id": "thermal_shock", "name": "Раскол камня", "power": 50,
		"damage_type": "pure", "target_mode": "single", "target_condition": "stone_or_brittle",
		"alias": "Термический шок",
		"effects": [{"id": "bonus_vs_target_condition", "condition": "stone_or_brittle", "damage_type": "pure"}],
		"description": "Раскол камня (термический шок): 50 ед. чистого урона каменным и хрупким врагам."
	},

	# Особые комбинации из трёх ингредиентов
	"acid|acid|fire": {
		"id": "inquisition_fire", "name": "Огонь Инквизиции", "power": 80,
		"damage_type": "fire_acid", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "instant_kill", "enemy_type": "normal_golem", "target_mode": "single"}],
		"description": "80 ед. урона; мгновенно расплавляет обычного голема."
	},
	"acid|fire|fire": {
		"id": "inquisition_fire", "name": "Огонь Инквизиции", "power": 80,
		"damage_type": "fire_acid", "target_mode": "single", "target_condition": "",
		"effects": [{"id": "instant_kill", "enemy_type": "normal_golem", "target_mode": "single"}],
		"description": "80 ед. урона; мгновенно расплавляет обычного голема."
	},
	"boom|cold|cold": {
		"id": "ice_collapse", "name": "Ледяной обвал", "power": 45,
		"damage_type": "cold", "target_mode": "all", "target_condition": "",
		"effects": [{"id": "freeze", "turns": 1, "target_mode": "all"}],
		"description": "45 ед. урона всем врагам; замораживает их на 1 ход."
	},
	"boom|fire|fire": {
		"id": "coven_wrath", "name": "Гнев ковена", "power": 50,
		"damage_type": "fire", "target_mode": "all", "target_condition": "",
		"effects": [], "description": "50 ед. урона огнём всем врагам в зале."
	}
}

const PURE_ESSENCE_RECIPE = {
	"id": "pure_essence",
	"name": "Первородная эссенция",
	"power": 70,
	"damage_type": "",
	"target_mode": "single",
	"target_condition": "",
	"effects": [],
	"description": "70 ед. урона соответствующей стихией по одной цели."
}

const MUDDY_RECIPE = {
	"id": "muddy_sludge",
	"name": "Зловонная жижа",
	"power": 5,
	"damage_type": "mixed",
	"target_mode": "single",
	"target_condition": "",
	"effects": [],
	"description": "5 ед. урона по одной цели. Несовместимая смесь раскрывает свойства ингредиентов в Книге."
}

# Единая сумка на 6 слотов. Для ингредиента хранится id, для зелья — рецепт и эффекты.
var inventory: Array[Dictionary] = []
var max_slots: int = 6

# Память Книги сохраняется между игровыми циклами.
var known_ingredients: Array[String] = []

var loop_count: int = 1
var current_time: float = 0.0

func _process(delta: float) -> void:
	current_time += delta

func get_formatted_time() -> String:
	var minutes = int(current_time) / 60
	var seconds = int(current_time) % 60
	return "%02d:%02d" % [minutes, seconds]

func add_ingredient(item_id: String) -> bool:
	if not INGREDIENTS_DB.has(item_id) or inventory.size() >= max_slots:
		return false
	for item in inventory:
		if item.get("type", "") == "ingredient" and item.get("id", "") == item_id:
			return false
	inventory.append({"type": "ingredient", "id": item_id})
	return true

func get_slot_display_text(item: Dictionary) -> String:
	if item.get("type", "") == "ingredient":
		var item_id: String = item.get("id", "")
		var data: Dictionary = INGREDIENTS_DB.get(item_id, {"name": "Неизвестно", "stat": "?"})
		if item_id in known_ingredients:
			return "%s\n[%s]" % [data["name"], data["stat"]]
		return "%s\n[???]" % data["name"]
	if item.get("type", "") == "potion":
		var target_name = "все враги" if item.get("target_mode", "single") == "all" else "одна цель"
		return "🧪 %s\n%d ед. · %s" % [item.get("name", "Зелье"), item.get("power", 0), target_name]
	return "Пусто"

func _get_recipe_key(stat_ids: Array[String]) -> String:
	var sorted_stats = stat_ids.duplicate()
	sorted_stats.sort()
	return "|".join(sorted_stats)

func _get_recipe_for_stats(stat_ids: Array[String]) -> Dictionary:
	var key = _get_recipe_key(stat_ids)
	if RECIPES.has(key):
		return RECIPES[key].duplicate(true)

	if stat_ids.size() == 3 and stat_ids[0] == stat_ids[1] and stat_ids[1] == stat_ids[2]:
		var element_id = stat_ids[0]
		var recipe = PURE_ESSENCE_RECIPE.duplicate(true)
		recipe["id"] = "pure_essence_%s" % element_id
		recipe["name"] = "Первородная эссенция: %s" % STAT_NAMES[element_id]
		recipe["damage_type"] = element_id
		recipe["description"] = "70 ед. урона стихией %s по одной цели." % STAT_NAMES[element_id]
		return recipe

	# Не описанные в таблице тройные смеси дают базовую мутную жижу.
	return MUDDY_RECIPE.duplicate(true)

func _validate_selected_ingredients(selected_ids: Array[String]) -> String:
	if selected_ids.is_empty():
		return "Выберите хотя бы один ингредиент."
	if selected_ids.size() > 3:
		return "В котёл можно положить не больше трёх ингредиентов."

	var seen_ids: Array[String] = []
	for item_id in selected_ids:
		if not INGREDIENTS_DB.has(item_id):
			return "Неизвестный ингредиент: %s." % item_id
		if item_id in seen_ids:
			return "Один ингредиент нельзя положить в котёл дважды."
		seen_ids.append(item_id)

		var ingredient_is_in_inventory = false
		for item in inventory:
			if item.get("type", "") == "ingredient" and item.get("id", "") == item_id:
				ingredient_is_in_inventory = true
				break
		if not ingredient_is_in_inventory:
			return "Ингредиент отсутствует в сумке: %s." % INGREDIENTS_DB[item_id]["name"]

	return ""

func brew_potion(selected_ids: Array[String]) -> String:
	var validation_error = _validate_selected_ingredients(selected_ids)
	if not validation_error.is_empty():
		return validation_error

	var stat_ids: Array[String] = []
	for item_id in selected_ids:
		stat_ids.append(INGREDIENTS_DB[item_id]["stat_id"])

	var recipe = _get_recipe_for_stats(stat_ids)
	var recipe_key = _get_recipe_key(stat_ids)

	# Раскрываем свойства и удаляем использованные ингредиенты.
	for item_id in selected_ids:
		if not (item_id in known_ingredients):
			known_ingredients.append(item_id)
		for i in range(inventory.size() - 1, -1, -1):
			if inventory[i].get("type", "") == "ingredient" and inventory[i].get("id", "") == item_id:
				inventory.remove_at(i)
				break

	# Сохраняем боевые параметры в предмете, чтобы использовать их в системе боя.
	recipe["type"] = "potion"
	recipe["recipe_key"] = recipe_key
	recipe["ingredient_ids"] = selected_ids.duplicate()
	recipe["stat_ids"] = stat_ids.duplicate()
	inventory.append(recipe)

	return "Сварено:\n%s\n%s" % [recipe["name"], recipe["description"]]
