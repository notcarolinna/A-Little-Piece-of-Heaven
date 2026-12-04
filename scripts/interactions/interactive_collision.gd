@tool
extends Area2D
class_name InteractiveCollision

signal viewer_closed

@export var pages: Array[InteractionPage] = []
@export var dialogue_title: String = "REGISTRO"
@export var expanded_viewer: bool = false
## Optional zero-argument method on the player; it must return true to enable interaction.
@export var unlock_condition_method: StringName = &""
@export var collider_offset := Vector2.ZERO:
	set(value):
		collider_offset = value
		if is_node_ready():
			_shape.position = collider_offset
@export var collider_size := Vector2(96.0, 64.0):
	set(value):
		collider_size = value.max(Vector2.ONE)
		if is_node_ready():
			_update_shape()

var _player: CharacterBody2D
var _visible_pages: Array[InteractionPage] = []
var _page_index := 0
var _viewer_open := false
var _opened_from_interaction := false
var _prompt_tween: Tween

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _prompt: Panel = $Prompt
@onready var _viewer: CanvasLayer = $Viewer
@onready var _image: TextureRect = $Viewer/Frame/Content/Image
@onready var _page_text: Label = $Viewer/Frame/Content/PageText
@onready var _counter: Label = $Viewer/Frame/Counter
@onready var _title: Label = $Viewer/Frame/TitlePlate/Title
@onready var _previous: Button = $Viewer/Frame/Previous
@onready var _next: Button = $Viewer/Frame/Next

func _ready() -> void:
	_update_shape()
	if Engine.is_editor_hint():
		return
	_viewer.hide()
	_prompt.hide()
	if expanded_viewer:
		_expand_viewer()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_previous.pressed.connect(_change_page.bind(-1))
	_next.pressed.connect(_change_page.bind(1))
	$Viewer/Frame/Close.pressed.connect(_close_viewer)

func _process(_delta: float) -> void:
	if is_instance_valid(_player) and not unlock_condition_method.is_empty():
		_prompt.visible = not _viewer_open and _condition_passes(_player, unlock_condition_method)

func _update_shape() -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = collider_size
	_shape.shape = rectangle
	_shape.position = collider_offset
	_prompt.position = Vector2(-20.0, -collider_size.y * 0.5 - 48.0)

func _expand_viewer() -> void:
	var frame: Panel = $Viewer/Frame
	frame.set_anchor_and_offset(SIDE_TOP, 0.075, 0.0)
	$Viewer/Dim.show()
	$Viewer/Frame/TitlePlate.offset_right = 310.0
	$Viewer/Frame/HeaderDiamondLeft.position.x = 321.0
	_page_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _on_body_entered(body: Node2D) -> void:
	var character := body as CharacterBody2D
	if character == null or not character.is_in_group(&"sanity_source"):
		return
	_player = character
	if _condition_passes(character, unlock_condition_method):
		_prompt.show()
		_animate_prompt()
	set_process_unhandled_input(true)

func _on_body_exited(body: Node2D) -> void:
	if body != _player:
		return
	_player = null
	_prompt.hide()
	set_process_unhandled_input(false)
	if _viewer_open:
		_close_viewer()

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_player):
		return
	if _viewer_open:
		if event.is_action_pressed(&"ui_cancel") or (_opened_from_interaction and event.is_action_pressed(&"interact") and not event.is_echo()):
			_close_viewer()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_left"):
			_change_page(-1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_right"):
			_change_page(1)
			get_viewport().set_input_as_handled()
		return
	if event.is_echo() or DialogueManager.is_active or get_tree().has_group(&"inventory_open") \
			or get_tree().has_group(&"narrative_movement_lock") \
			or get_tree().has_group(&"active_room_transition"):
		return
	if event.is_action_pressed(&"interact") and _condition_passes(_player, unlock_condition_method):
		_open_viewer()
		get_viewport().set_input_as_handled()

func show_pages_for(player: CharacterBody2D) -> void:
	_player = player
	_opened_from_interaction = true
	set_process_unhandled_input(true)
	_open_viewer()


func _open_viewer() -> void:
	_visible_pages.clear()
	for page in pages:
		if page != null and _condition_passes(_player, page.condition_method):
			_visible_pages.append(page)
	_page_index = 0
	_viewer_open = true
	add_to_group(&"interaction_viewer_open")
	_prompt.hide()
	_viewer.show()
	if _visible_pages.is_empty():
		_image.texture = null
		_page_text.show()
		_page_text.text = "Nenhuma página disponível. Configure uma imagem e um texto nesta colisão."
		_title.text = dialogue_title
		_counter.text = ""
		_previous.hide()
		_next.hide()
	else:
		_show_page()

func _show_page() -> void:
	var page := _visible_pages[_page_index]
	_title.text = dialogue_title
	_image.texture = page.image
	_page_text.text = page.text
	_page_text.visible = not page.text.is_empty()
	_counter.text = "%d / %d" % [_page_index + 1, _visible_pages.size()]
	_previous.visible = _page_index > 0
	_next.visible = _page_index < _visible_pages.size() - 1

func _change_page(direction: int) -> void:
	var target := _page_index + direction
	if target < 0 or target >= _visible_pages.size():
		return
	_page_index = target
	_show_page()

func _close_viewer() -> void:
	if not _viewer_open:
		return
	_viewer_open = false
	remove_from_group(&"interaction_viewer_open")
	_viewer.hide()
	if _opened_from_interaction:
		_player = null
		_opened_from_interaction = false
		set_process_unhandled_input(false)
	elif is_instance_valid(_player) and _condition_passes(_player, unlock_condition_method):
		_prompt.show()
	viewer_closed.emit()

func _condition_passes(subject: Object, method: StringName) -> bool:
	return method.is_empty() or (subject.has_method(method) and bool(subject.call(method)))

func _animate_prompt() -> void:
	if _prompt_tween != null and _prompt_tween.is_running():
		return
	var base_y := _prompt.position.y
	_prompt_tween = create_tween().set_loops()
	_prompt_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_prompt_tween.tween_property(_prompt, "position:y", base_y - 5.0, 0.75)
	_prompt_tween.tween_property(_prompt, "position:y", base_y, 0.75)
