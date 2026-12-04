extends CanvasLayer
class_name RoomTransitionRunner

var destination_scene_path: String
var destination_marker_id: StringName
var source_room_id: StringName
var fade_duration: float = 0.3
var _cover: ColorRect


func _ready() -> void:
	add_to_group(&"active_room_transition")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_cover = ColorRect.new()
	_cover.color = Color(0.0, 0.0, 0.0, 0.0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func run(departing_oliver: CharacterBody2D) -> void:
	var was_moving := departing_oliver.is_physics_processing()
	departing_oliver.set_physics_process(false)
	await _fade_to(1.0)

	var tree := get_tree()
	var destination := ResourceLoader.load(destination_scene_path, "PackedScene") as PackedScene
	var sanity := float(departing_oliver.get("sanity"))
	if destination == null or tree.change_scene_to_packed(destination) != OK:
		push_error("Could not open destination room: %s" % destination_scene_path)
		await _fade_to(0.0)
		departing_oliver.set_physics_process(was_moving)
		queue_free()
		return

	await tree.scene_changed
	var arriving_oliver := tree.get_first_node_in_group(&"sanity_source") as CharacterBody2D
	if arriving_oliver != null:
		was_moving = arriving_oliver.is_physics_processing()
		arriving_oliver.set_physics_process(false)
		arriving_oliver.set("sanity", sanity)
		tree.call_group(&"character_shadow_lights", &"sync_to_sanity")
		_place_character_at_arrival(arriving_oliver)

	await tree.process_frame
	await _fade_to(0.0)
	if is_instance_valid(arriving_oliver):
		arriving_oliver.set_physics_process(was_moving)
	queue_free()


func _place_character_at_arrival(oliver: CharacterBody2D) -> void:
	for node in get_tree().get_nodes_in_group(&"room_arrival_markers"):
		var marker := node as RoomArrivalMarker
		if marker == null or marker.marker_id != destination_marker_id:
			continue
		if marker.arrival_from_room_id.is_empty() or marker.arrival_from_room_id == source_room_id:
			oliver.global_position = marker.global_position
			oliver.reset_physics_interpolation()
			return
	push_warning("No matching RoomArrivalMarker found for '%s' from '%s'." % [destination_marker_id, source_room_id])


func _fade_to(alpha: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_cover, "color:a", alpha, fade_duration)
	await tween.finished
