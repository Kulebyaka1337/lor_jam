extends TextureButton

@export var item_id: String = "ing_plant_fire"

func _ready() -> void:
	z_index = -1
	pressed.connect(_on_pressed)
	var ingredient_data = Global.INGREDIENTS_DB.get(item_id)
	if ingredient_data != null:
		tooltip_text = ingredient_data["name"]

	var texture_path = "res://assets/ingredients/%s.png" % item_id
	if ResourceLoader.exists(texture_path):
		var ingredient_texture = load(texture_path) as Texture2D
		if ingredient_texture != null:
			texture_normal = ingredient_texture

func _on_pressed() -> void:
	get_tree().call_group("room_ui", "walk_to_and_collect", self)
