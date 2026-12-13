extends Control

func _on_start_button_pressed() -> void:
	# Укажите точный путь к вашей игровой сцене
	get_tree().change_scene_to_file("res://scenes/room_1.tscn")

func _on_quit_button_pressed() -> void:
	get_tree().quit()
