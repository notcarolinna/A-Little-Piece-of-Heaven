@tool
extends CharacterBody2D

@export var controllable: bool = true
@export var speed: float = 150.0
@export var character_name: String = "Oliver"
@export var pivot_y: float = 246.0
@export var sprite_scale: float = 1.8

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var last_direction: String = "front"

func _ready() -> void:
	add_to_group("characters")
	_build_animations()
	sprite.offset = Vector2(0.0, 180.0 - pivot_y)
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.play("idle")

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not controllable:
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	var displacement := get_position_delta()
	if direction == Vector2.ZERO or displacement.dot(direction.normalized()) <= 0.01:
		sprite.play("idle")
		return

	if absf(direction.x) > absf(direction.y):
		last_direction = "right" if direction.x > 0.0 else "left"
	else:
		last_direction = "back" if direction.y < 0.0 else "front"
	sprite.play("walk_" + last_direction)

func _build_animations() -> void:
	var sheet: Texture2D
	if character_name == "Anna":
		sheet = load("res://assets/sprites/characters/anna/gipsy/Anna_Spritesheet.png")
	else:
		sheet = load("res://assets/sprites/characters/oliver/casual/sanity_100/Oliver_Spritesheet.png")

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var names := ["walk_right", "walk_left", "walk_front", "walk_back", "idle"]
	for row in range(names.size()):
		var animation_name: String = names[row]
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, 12.5)
		frames.set_animation_loop(animation_name, true)
		for column in range(16):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(column * 128, row * 360, 128, 360)
			frames.add_frame(animation_name, frame)
	sprite.sprite_frames = frames
