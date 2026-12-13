extends Control

signal dismissed

@onready var message_label: Label = $Panel/MessageLabel
@onready var continue_button: Button = $Panel/ContinueButton

func _ready() -> void:
	continue_button.pressed.connect(_on_continue_pressed)

func show_message(message: String) -> void:
	message_label.text = message
	show()
	continue_button.grab_focus()

func _on_continue_pressed() -> void:
	hide()
	dismissed.emit()
