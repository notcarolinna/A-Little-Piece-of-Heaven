
extends Area2D
class_name Interactable

@export var event_id: StringName = &""
@export var interaction_text: String = "Interagir"
@export var one_shot: bool = true
@export var enabled: bool = true
@export var required_flag: StringName = &""
@export var blocked_flag: StringName = &""

var nearby_player: CharacterBody2D
var interaction_prompt: Label

const INTERACTION_FONT = preload(
	"res://assets/fonts/CrimsonText-Regular.ttf"
)


func _ready() -> void:
	_create_prompt()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	interaction_prompt.visible = can_interact()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact"):
		return

	if event.is_echo():
		return

	if not can_interact():
		return

	if StoryEventManager.trigger_event(event_id, one_shot):
		get_viewport().set_input_as_handled()


func can_interact() -> bool:
	if not enabled:
		return false

	if event_id == &"":
		return false

	if not is_instance_valid(nearby_player):
		return false

	if DialogueManager.is_active:
		return false

	if StoryEventManager.is_event_active():
		return false

	if get_tree().has_group(&"active_room_transition"):
		return false

	if one_shot and StoryEventManager.has_completed_event(event_id):
		return false

	if required_flag != &"":
		if not GameState.has_flag(required_flag):
			return false

	if blocked_flag != &"":
		if GameState.has_flag(blocked_flag):
			return false

	return true


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		if body.is_in_group(&"sanity_source"):
			nearby_player = body


func _on_body_exited(body: Node2D) -> void:
	if body == nearby_player:
		nearby_player = null


func _create_prompt() -> void:
	interaction_prompt = Label.new()
	interaction_prompt.text = "[E] " + interaction_text
	interaction_prompt.position = Vector2(-150, -75)
	interaction_prompt.size = Vector2(300, 40)
	interaction_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_prompt.z_index = 100

	interaction_prompt.add_theme_font_override(
		"font", INTERACTION_FONT
	)
	interaction_prompt.add_theme_font_size_override(
		"font_size", 26
	)
	interaction_prompt.add_theme_color_override(
		"font_color", Color("#F2DFC4")
	)
	interaction_prompt.add_theme_color_override(
		"font_outline_color", Color("#16100C")
	)
	interaction_prompt.add_theme_constant_override(
		"outline_size", 5
	)

	add_child(interaction_prompt)
	interaction_prompt.hide()
