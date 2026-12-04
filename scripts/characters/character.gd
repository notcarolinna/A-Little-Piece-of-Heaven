
@tool
extends CharacterBody2D


# ==================================================
# SIGNALS
# ==================================================

signal sanity_changed(current: float, previous: float)


# ==================================================
# CONSTANTS
# ==================================================

const WALK_REFERENCE_SPEED: float = 150.0


# ==================================================
# CHARACTER SETTINGS
# ==================================================

@export var controllable: bool = true
@export var speed: float = 165.0
@export var character_name: String = "Oliver"
@export var pivot_y: float = 246.0
@export var sprite_scale: float = 1.8


# ==================================================
# SANITY SETTINGS
# ==================================================

@export_range(0.0, 100.0, 0.1) var sanity: float = 100.0:
	set(value):
		var previous := sanity
		sanity = clampf(value, 0.0, 100.0)

		if sanity != previous:
			sanity_changed.emit(sanity, previous)


@export_range(0.1, 600.0, 0.1) var sanity_decay_duration: float = 30.0

@export var sanity_decay_enabled: bool = false


# ==================================================
# NODE REFERENCES
# ==================================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: String = "front"


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	add_to_group("characters")

	if character_name == "Oliver":
		add_to_group(&"sanity_source")

	_build_animations()

	sprite.offset = Vector2(0.0, 180.0 - pivot_y)
	sprite.scale = Vector2(sprite_scale, sprite_scale)

	sprite.play("idle")


# ==================================================
# SANITY MANAGEMENT
# ==================================================

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if character_name != "Oliver":
		return

	if not sanity_decay_enabled:
		return

	if sanity <= 0.0:
		return

	var decay_rate := 100.0 / maxf(
		sanity_decay_duration,
		0.1
	)

	change_sanity(-decay_rate * delta)


func change_sanity(amount: float) -> void:
	if character_name == "Oliver":
		sanity += amount


# ==================================================
# MOVEMENT MANAGEMENT
# ==================================================

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if not controllable:
		return

	if is_movement_blocked():
		_stop_movement()
		return

	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	velocity = direction * speed

	move_and_slide()

	var displacement := get_position_delta()

	if direction == Vector2.ZERO or displacement.dot(
		direction.normalized()
	) <= 0.01:

		sprite.speed_scale = 1.0
		sprite.play("idle")
		return

	if absf(direction.x) > absf(direction.y):
		last_direction = "right" if direction.x > 0.0 else "left"
	else:
		last_direction = "back" if direction.y < 0.0 else "front"

	sprite.speed_scale = displacement.length() / (
		delta * WALK_REFERENCE_SPEED
	)

	sprite.play("walk_" + last_direction)


# ==================================================
# MOVEMENT LOCK
# ==================================================

func is_movement_blocked() -> bool:
	if Engine.is_editor_hint():
		return false

	return (
		DialogueManager.is_active
		or get_tree().has_group(&"inventory_open")
		or get_tree().has_group(&"narrative_movement_lock")
	)

func _stop_movement() -> void:
	velocity = Vector2.ZERO

	sprite.speed_scale = 1.0

	if sprite.animation != "idle" or not sprite.is_playing():
		sprite.play("idle")


# ==================================================
# ANIMATION MANAGEMENT
# ==================================================

func _build_animations() -> void:
	var sheet: Texture2D

	if character_name == "Anna":
		sheet = load(
			"res://assets/sprites/characters/anna/gipsy/Anna_Spritesheet.png"
		)
	else:
		sheet = load(
			"res://assets/sprites/characters/oliver/casual/sanity_100/Oliver_Spritesheet.png"
		)

	var frames := SpriteFrames.new()

	frames.remove_animation("default")

	var names := [
		"walk_right",
		"walk_left",
		"walk_front",
		"walk_back",
		"idle"
	]

	for row in range(names.size()):
		var animation_name: String = names[row]

		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, 12.5)
		frames.set_animation_loop(animation_name, true)

		for column in range(16):
			var frame := AtlasTexture.new()

			frame.atlas = sheet

			frame.region = Rect2(
				column * 128,
				row * 360,
				128,
				360
			)

			frames.add_frame(animation_name, frame)

	sprite.sprite_frames = frames
