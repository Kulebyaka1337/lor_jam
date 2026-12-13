extends Control

const CORPSE_ILLUSTRATION = preload("res://assets/animations/Nikol/smert_bez_zelya.png")
const INQUISITOR_ILLUSTRATION = preload("res://assets/endings/inquisitor.svg")

@onready var illustration: TextureRect = $Illustration
@onready var title_label: Label = $TitleLabel
@onready var message_label: Label = $MessageLabel

func _ready() -> void:
	get_tree().paused = false
	if Global.game_over_reason == "time":
		title_label.text = "ВАС НАШЛИ"
		message_label.text = "вас догнали инквизиторы"
		illustration.texture = INQUISITOR_ILLUSTRATION
		illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		title_label.text = "ПУТЬ ОКОНЧЕН"
		message_label.text = "вы сгнили в катакомбах"
		illustration.texture = CORPSE_ILLUSTRATION
		illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
