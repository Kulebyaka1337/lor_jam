extends Node

const INGREDIENTS_DB = {
	"ing_plant_fire": {"name": "Огнелист", "stat": "Огонь"},
	"ing_plant_acid": {"name": "Едкий плющ", "stat": "Кислота"},
	"ing_plant_cold": {"name": "Иней-трава", "stat": "Холод"},
	"ing_plant_boom": {"name": "Пороховой стручок", "stat": "Взрыв"},
	"ing_mush_fire":  {"name": "Угольный сморчок", "stat": "Огонь"},
	"ing_mush_acid":  {"name": "Желчный поганец", "stat": "Кислота"},
	"ing_mush_cold":  {"name": "Ледяная поганка", "stat": "Холод"},
	"ing_mush_boom":  {"name": "Споровик-пыхтун", "stat": "Взрыв"},
	"ing_body_fire":  {"name": "Железа саламандры", "stat": "Огонь"},
	"ing_body_acid":  {"name": "Брюшко жука", "stat": "Кислота"},
	"ing_body_cold":  {"name": "Сердце нетопыря", "stat": "Холод"},
	"ing_body_boom":  {"name": "Пузырь жабы", "stat": "Взрыв"}
}

# Единая сумка на 6 слотов. Каждый элемент — словарь:
# Для травы: {"type": "ingredient", "id": "ing_plant_fire"}
# Для зелья: {"type": "potion", "name": "Огненная бомба", "power": 35}
var inventory: Array[Dictionary] = []
var max_slots: int = 6

# Память Книги (не сбрасывается при смерти!)
var known_ingredients: Array[String] = []

var loop_count: int = 1
var current_time: float = 0.0

func _process(delta: float) -> void:
	current_time += delta

func get_formatted_time() -> String:
	var minutes = int(current_time) / 60
	var seconds = int(current_time) % 60
	return "%02d:%02d" % [minutes, seconds]

# Положить ингредиент в общую сумку (проверка на 6 мест и отсутствие такого же ингредиента)
func add_ingredient(item_id: String) -> bool:
	if inventory.size() >= max_slots:
		return false
	for item in inventory:
		if item["type"] == "ingredient" and item["id"] == item_id:
			return false
	inventory.append({"type": "ingredient", "id": item_id})
	return true

# Текст для отображения любого предмета в сумке (и травы, и зелья)
func get_slot_display_text(item: Dictionary) -> String:
	if item["type"] == "ingredient":
		var id = item["id"]
		var data = INGREDIENTS_DB.get(id, {"name": "Неизвестно", "stat": "?"})
		if id in known_ingredients:
			return "%s\n[%s]" % [data["name"], data["stat"]]
		else:
			return "%s\n[???]" % data["name"]
	elif item["type"] == "potion":
		return "🧪 %s\n(Урон: %d)" % [item["name"], item["power"]]
	return "Пусто"

# Варка зелья: забирает ингредиенты из сумки и кладёт готовое зелье обратно в сумку
func brew_potion(selected_ids: Array[String]) -> String:
	if selected_ids.is_empty():
		return "Котёл пуст!"
		
	var stats_used: Array[String] = []
	
	# 1. Раскрываем стихии и удаляем использованные ингредиенты из сумки
	for id in selected_ids:
		if not (id in known_ingredients):
			known_ingredients.append(id)
		stats_used.append(INGREDIENTS_DB[id]["stat"])
		
		# Ищем и удаляем этот ингредиент из массива inventory
		for i in range(inventory.size() - 1, -1, -1):
			if inventory[i]["type"] == "ingredient" and inventory[i]["id"] == id:
				inventory.remove_at(i)
				break
				
	# 2. Считаем рецепт по стихиям
	var potion_name = "Мутная жижа"
	var power = 5
	var counts = {"Огонь": 0, "Кислота": 0, "Холод": 0, "Взрыв": 0}
	for s in stats_used:
		counts[s] += 1
		
	var total = selected_ids.size()
	
	for stat_name in counts.keys():
		if counts[stat_name] == total:
			if total == 1:
				potion_name = "Слабый отвар (%s)" % stat_name
				power = 15
			elif total == 2:
				potion_name = "Концентрат (%s)" % stat_name
				power = 30
			elif total == 3:
				potion_name = "Эликсир стихии (%s)" % stat_name
				power = 50
				
	if potion_name == "Мутная жижа":
		if counts["Огонь"] > 0 and counts["Взрыв"] > 0 and counts["Кислота"] == 0 and counts["Холод"] == 0:
			potion_name = "Огненная бомба"
			power = 35
		elif counts["Кислота"] > 0 and counts["Взрыв"] > 0 and counts["Огонь"] == 0 and counts["Холод"] == 0:
			potion_name = "Кислотный снаряд"
			power = 35
		elif counts["Холод"] > 0 and counts["Кислота"] > 0 and counts["Огонь"] == 0 and counts["Взрыв"] == 0:
			potion_name = "Ледяная коррозия"
			power = 30
		elif counts["Огонь"] > 0 and counts["Холод"] > 0:
			potion_name = "Паровой взрыв"
			power = 20

	# 3. Кладём готовое зелье прямо в освободившийся слот сумки!
	inventory.append({"type": "potion", "name": potion_name, "power": power})
	return "Сварено и убрано в сумку:\n%s (Урон: %d)!" % [potion_name, power]
