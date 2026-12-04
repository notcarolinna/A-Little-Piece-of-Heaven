
@tool
extends Area2D
class_name RoomTransitionPortal

@export_file("*.tscn") var destination_scene_path: String
@export var destination_marker_id: StringName = &""
@export var source_room_id: StringName = &""
## Shows an E prompt and waits for input while Oliver is inside the portal.
@export var requires_interaction: bool = false
@export_range(0.05, 3.0, 0.05) var fade_duration: float = 0.3
@export var collider_size := Vector2(96.0, 48.0):
	set(value):
		collider_size = value.max(Vector2.ONE)
		if is_node_ready():
			_update_collider()

var _nearby_player: CharacterBody2D

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _prompt: Panel = $InteractionPrompt


func _ready() -> void:
	_update_collider()
	set_process_unhandled_input(false)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func _update_collider() -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = collider_size
	_collision_shape.shape = rectangle
	_prompt.position = Vector2(
		-_prompt.size.x * 0.5,
		-collider_size.y * 0.5 - _prompt.size.y - 10.0
	)


func _on_body_entered(body: Node2D) -> void:
	var player := body as CharacterBody2D
	if player == null or not player.is_in_group(&"sanity_source"):
		return
	if destination_scene_path.is_empty():
		push_warning("RoomTransitionPortal needs a destination_scene_path.")
		return
	if requires_interaction:
		_nearby_player = player
		_prompt.show()
		set_process_unhandled_input(true)
		return
	_start_transition(player)


func _on_body_exited(body: Node2D) -> void:
	if body == _nearby_player:
		_nearby_player = null
		_prompt.hide()
		set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager.is_active:
		return

	if not is_instance_valid(_nearby_player) or not event.is_action_pressed(&"interact"):
		return

	if _start_transition(_nearby_player):
		get_viewport().set_input_as_handled()


func _start_transition(player: CharacterBody2D) -> bool:
	if DialogueManager.is_active:
		return false

	if get_tree().has_group(&"active_room_transition"):
		return false

	var transition := RoomTransitionRunner.new()
	transition.destination_scene_path = destination_scene_path
	transition.destination_marker_id = destination_marker_id
	transition.source_room_id = source_room_id
	transition.fade_duration = fade_duration
	get_tree().root.add_child(transition)
	transition.run(player)
	return true
