extends TextureButton

@export var item_id: String = "ing_plant_fire"

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	get_tree().call_group("room_ui", "walk_to_and_collect", self)
