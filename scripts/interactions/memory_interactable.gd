extends Interactable
class_name MemoryInteractable


# ==================================================
# MEMORY SETTINGS
# ==================================================

@export_group("Memory Settings")

@export var memory_id: StringName = &""
@export_multiline var monologue: String = ""


# ==================================================
# REFERENCES
# ==================================================

var _pending_dialogue: StringName = &""


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	event_id = StringName(
		"memory_" + String(memory_id)
	)

	one_shot = true

	super._ready()

	DialogueManager.dialogue_finished.connect(
		_on_memory_dialogue_finished
	)


# ==================================================
# INTERACTION AVAILABILITY
# ==================================================

func is_interaction_available() -> bool:
	if memory_id == &"":
		return false

	if not GameState.is_prologue_completed():
		return false

	if MemoryManager.get_memory_data(memory_id).is_empty():
		return false

	if MemoryManager.has_memory(memory_id):
		return false

	if _pending_dialogue != &"":
		return false

	return super.is_interaction_available()


# ==================================================
# INPUT
# ==================================================

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact"):
		return

	if event.is_echo():
		return

	if not can_interact():
		return

	get_viewport().set_input_as_handled()

	_start_memory()


# ==================================================
# MEMORY DIALOGUE
# ==================================================

func _start_memory() -> void:
	var lines: Array[Dictionary] = []

	for paragraph in monologue.split("\n", false):
		var content := paragraph.strip_edges()

		if not content.is_empty():
			lines.append({
				"speaker": "Oliver",
				"text": content
			})

	if lines.is_empty():
		var data := MemoryManager.get_memory_data(memory_id)

		lines.append({
			"speaker": "Oliver",
			"text": data.get("description", "Anna...")
		})

	var dialogue_id := StringName(
		"discover_" + String(memory_id)
	)

	_pending_dialogue = dialogue_id

	if not DialogueManager.start_dialogue(
		dialogue_id,
		lines
	):
		_pending_dialogue = &""

	_update_visuals()


# ==================================================
# MEMORY COMPLETION
# ==================================================

func _on_memory_dialogue_finished(
	dialogue_id: StringName
) -> void:

	if _pending_dialogue == &"":
		return

	if dialogue_id != _pending_dialogue:
		return

	_pending_dialogue = &""

	MemoryManager.unlock_memory(memory_id)

	# Confirm that the memory was successfully registered.
	if not MemoryManager.has_memory(memory_id):
		push_error(
			"[MemoryInteractable] Failed to unlock memory: "
			+ String(memory_id)
		)

		_update_visuals()
		return

	# Hide the interaction prompt and glow.
	_update_visuals()

	print(
		"[MemoryInteractable] Discovered: ",
		memory_id
	)

	print(
		"[AnnaBath] Progress: ",
		MemoryManager.get_anna_memory_count(),
		"/",
		MemoryManager.ANNA_BATH_MEMORY_REQUIREMENT
	)
