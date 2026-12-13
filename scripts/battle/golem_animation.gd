extends AnimatedSprite2D

const FRAME_SIZE: int = 384
const COLUMNS: int = 5
const DEFAULT_FRAME_COUNT: int = 19
const FRAMES_PER_SECOND: float = 10.0

const ANIMATION_SHEETS: Array[Dictionary] = [
	{"name": "moving", "path": "res://assets/animations/Golem/sheets/golem_moving.png", "loop": true, "frame_count": 19},
	{"name": "attack", "path": "res://assets/animations/Golem/sheets/golem_attack.png", "loop": false, "frame_count": 10},
	{"name": "hit", "path": "res://assets/animations/Golem/sheets/golem_taking_damage.png", "loop": false, "frame_count": 10},
	{"name": "victory", "path": "res://assets/animations/Golem/sheets/golem_defeat.png", "loop": false, "frame_count": 10}
]

func _ready() -> void:
	var frames := SpriteFrames.new()
	frames.clear_all()

	for animation_data in ANIMATION_SHEETS:
		var animation_name: StringName = animation_data["name"]
		var sheet: Texture2D = load(animation_data["path"]) as Texture2D
		if sheet == null:
			push_error("Не удалось загрузить спрайты голема: %s" % animation_data["path"])
			continue

		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, FRAMES_PER_SECOND)
		var loop_mode = SpriteFrames.LOOP_LINEAR if animation_data["loop"] else SpriteFrames.LOOP_NONE
		frames.set_animation_loop_mode(animation_name, loop_mode)

		var frame_count: int = int(animation_data.get("frame_count", DEFAULT_FRAME_COUNT))
		for frame_index in range(frame_count):
			var column: int = frame_index % COLUMNS
			var row: int = floori(float(frame_index) / float(COLUMNS))
			var atlas_frame := AtlasTexture.new()
			atlas_frame.atlas = sheet
			atlas_frame.region = Rect2(
				column * FRAME_SIZE,
				row * FRAME_SIZE,
				FRAME_SIZE,
				FRAME_SIZE
			)
			frames.add_frame(animation_name, atlas_frame)

	sprite_frames = frames
	if sprite_frames.has_animation("moving"):
		play("moving")
