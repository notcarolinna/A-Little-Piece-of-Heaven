@tool
extends Node2D

const ROOM_SHADOW_SHADER := preload("res://resources/shaders/room_shadow_lighting.gdshader")
const CANDLE_SCENE := preload("res://scenes/props/Luz_Vela.tscn")
const ROOM_LIGHT_GROUP: StringName = &"character_shadow_lights"

@export var floor_name: String = ""
@export var room_name: String = ""
@export var background_texture: Texture2D
@export var spawn_position := Vector2.ZERO
@export var camera_zoom := 1.0
@export var ambient_color := Color.WHITE
@export var light_positions := PackedVector2Array()

@onready var background: Sprite2D = $Background
@onready var oliver: CharacterBody2D = $Oliver
@onready var anna: CharacterBody2D = $Anna
@onready var camera: Camera2D = $Camera2D
@onready var ambient: CanvasModulate = $Ambient


func _ready() -> void:
	y_sort_enabled = true
	if background_texture != null:
		background.texture = background_texture
	_configure_background()
	if Engine.is_editor_hint():
		return

	ambient.color = ambient_color
	camera.zoom = Vector2.ONE * camera_zoom
	oliver.position = spawn_position
	anna.position = spawn_position + Vector2(220.0, 0.0)
	_create_room_bounds()
	_create_room_lights()


func _configure_background() -> void:
	background.centered = true
	background.z_index = -3
	background.process_priority = 100
	var receiver := ShaderMaterial.new()
	receiver.shader = ROOM_SHADOW_SHADER
	background.material = receiver


func _create_room_bounds() -> void:
	if background_texture == null:
		return
	var size := background_texture.get_size()
	var half := size * 0.5
	var body := StaticBody2D.new()
	body.name = "RoomBounds"
	body.collision_layer = 1
	body.collision_mask = 1
	add_child(body)
	_add_wall(body, "North", Vector2(0.0, -half.y), Vector2(size.x, 32.0))
	_add_wall(body, "South", Vector2(0.0, half.y), Vector2(size.x, 32.0))
	_add_wall(body, "West", Vector2(-half.x, 0.0), Vector2(32.0, size.y))
	_add_wall(body, "East", Vector2(half.x, 0.0), Vector2(32.0, size.y))


func _add_wall(body: StaticBody2D, wall_name: String, wall_position: Vector2, wall_size: Vector2) -> void:
	var collision := CollisionShape2D.new()
	collision.name = wall_name
	var shape := RectangleShape2D.new()
	shape.size = wall_size
	collision.shape = shape
	collision.position = wall_position
	body.add_child(collision)


func _create_room_lights() -> void:
	if light_positions.is_empty() and background_texture != null:
		var half_size := background_texture.get_size() * 0.5
		var min_y := -half_size.y + 110.0
		var max_y := half_size.y - 110.0
		var upper_light_y := clampf(spawn_position.y - 150.0, min_y, max_y)
		var lower_light_y := clampf(spawn_position.y + 150.0, min_y, max_y)
		light_positions = PackedVector2Array([
			Vector2(spawn_position.x - 220.0, upper_light_y),
			Vector2(spawn_position.x + 220.0, upper_light_y),
			Vector2(spawn_position.x - 220.0, lower_light_y),
			Vector2(spawn_position.x + 220.0, lower_light_y),
		])

	for index in light_positions.size():
		var light := CANDLE_SCENE.instantiate() as PointLight2D
		light.name = "RoomLight_%02d" % index
		light.position = light_positions[index]
		light.shadow_color = Color(0.12, 0.08, 0.06, 0.35)
		light.set("flicker_amount", 0.10)
		light.set("sway_pixels", Vector2(1.0, 0.75))
		light.add_to_group(ROOM_LIGHT_GROUP)
		add_child(light)
