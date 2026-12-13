extends AnimatedSprite2D

const STANDARD_FRAME_SCALE: float = 0.78
const LARGE_FRAME_SCALE: float = STANDARD_FRAME_SCALE * 512.0 / 640.0
const DAMAGE_ANIMATION_SCALE: float = 0.40

const ANIMATION_SHEETS: Array[Dictionary] = [
	{
		"name": "moving",
		"sheet": preload("res://assets/animations/Golem-Wizard/gif_sheets/golem_wizard_moving.png"),
		"columns": 5,
		"frame_width": 512.0,
		"frame_height": 512.0,
		"frame_count": 10,
		"fps": 10.0,
		"scale": STANDARD_FRAME_SCALE,
		"loop": true
	},
	{
		"name": "attack",
		"sheet": preload("res://assets/animations/Golem-Wizard/gif_sheets/golem_wizard_attack.png"),
		"columns": 5,
		"frame_width": 512.0,
		"frame_height": 512.0,
		"frame_count": 19,
		"fps": 10.0,
		"scale": STANDARD_FRAME_SCALE,
		"loop": false
	},
	{
		"name": "hit",
		"sheet": preload("res://assets/animations/Golem-Wizard/gif_sheets/golem_wizard_hit.png"),
		"columns": 4,
		"frame_width": 640.0,
		"frame_height": 640.0,
		"frame_count": 8,
		"fps": 7.7,
		"scale": DAMAGE_ANIMATION_SCALE,
		"loop": false
	},
	{
		"name": "victory",
		"sheet": preload("res://assets/animations/Golem-Wizard/gif_sheets/golem_wizard_defeat.png"),
		"columns": 4,
		"frame_width": 640.0,
		"frame_height": 640.0,
		"frame_count": 12,
		"fps": 7.7,
		"scale": LARGE_FRAME_SCALE,
		"loop": false
	},
	{
		"name": "walking",
		"sheet": preload("res://assets/animations/Golem-Wizard/gif_sheets/golem_wizard_walk.png"),
		"columns": 4,
		"frame_width": 640.0,
		"frame_height": 640.0,
		"frame_count": 8,
		"fps": 7.7,
		"scale": LARGE_FRAME_SCALE,
		"loop": true
	}
]

func _ready() -> void:
	var frames := SpriteFrames.new()
	frames.clear_all()

	for animation_data in ANIMATION_SHEETS:
		var animation_name: StringName = animation_data["name"]
		var sheet := animation_data["sheet"] as Texture2D
		if sheet == null:
			push_error("Unable to load wizard golem animation sheet: %s" % animation_name)
			continue

		var columns: int = int(animation_data["columns"])
		var frame_width: float = float(animation_data["frame_width"])
		var frame_height: float = float(animation_data["frame_height"])
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, float(animation_data["fps"]))
		var loop_mode := SpriteFrames.LOOP_LINEAR if animation_data["loop"] else SpriteFrames.LOOP_NONE
		frames.set_animation_loop_mode(animation_name, loop_mode)

		for frame_index in range(int(animation_data["frame_count"])):
			var column: int = frame_index % columns
			var row: int = floori(float(frame_index) / columns)
			var atlas_frame := AtlasTexture.new()
			atlas_frame.atlas = sheet
			atlas_frame.region = Rect2(
				column * frame_width,
				row * frame_height,
				frame_width,
				frame_height
			)
			atlas_frame.filter_clip = true
			frames.add_frame(animation_name, atlas_frame)

	sprite_frames = frames
	position = Vector2(152.0, 120.0)
	animation_changed.connect(_on_animation_changed)
	if sprite_frames.has_animation("moving"):
		play("moving")
	else:
		_apply_animation_scale()

func _on_animation_changed() -> void:
	_apply_animation_scale()

func _apply_animation_scale() -> void:
	for animation_data in ANIMATION_SHEETS:
		if StringName(animation_data["name"]) == animation:
			var animation_scale: float = float(animation_data["scale"])
			scale = Vector2(animation_scale, animation_scale)
			return
