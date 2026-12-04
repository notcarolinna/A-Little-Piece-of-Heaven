
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal memory_unlocked(memory_id: StringName)
signal memories_reset


# ==================================================
# MEMORY CONFIGURATION
# ==================================================

const ANNA_BATH_MEMORY_REQUIREMENT: int = 5

const MEMORY_FLAGS: Dictionary = {
	&"chess_memory": &"chess_memory_unlocked",
	&"wine_preferences": &"wine_preferences_known"
}

const MEMORY_DATA: Dictionary = {
	&"chess_memory": {
		"title": "Partidas de xadrez",
		"description": "Oliver recorda as partidas de xadrez com Anna.",
		"category": "relationship",
		"character": &"anna"
	},
	&"wine_preferences": {
		"title": "Preferências de vinho",
		"description": "Oliver recorda as preferências de vinho de Anna.",
		"category": "preference",
		"character": &"anna"
	}
}


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(_on_state_reset)
	GameState.stage_changed.connect(_on_stage_changed)
	GameState.state_loaded.connect(_on_state_loaded)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	print("[MemoryManager] Initialized.")


# ==================================================
# MEMORY MANAGEMENT
# ==================================================

func unlock_memory(memory_id: StringName) -> bool:
	if not MEMORY_FLAGS.has(memory_id):
		push_warning(
			"[MemoryManager] Unknown memory: %s" % memory_id
		)
		return false

	if has_memory(memory_id):
		return false

	var flag: StringName = MEMORY_FLAGS[memory_id]

	GameState.set_flag(flag, true)

	return has_memory(memory_id)


func has_memory(memory_id: StringName) -> bool:
	if not MEMORY_FLAGS.has(memory_id):
		return false

	var flag: StringName = MEMORY_FLAGS[memory_id]

	return GameState.has_flag(flag)


func get_unlocked_memories() -> Array[StringName]:
	var unlocked: Array[StringName] = []

	for memory_id in MEMORY_FLAGS:
		if has_memory(memory_id):
			unlocked.append(memory_id)

	return unlocked


func get_memory_data(memory_id: StringName) -> Dictionary:
	if not MEMORY_DATA.has(memory_id):
		return {}

	var data: Dictionary = MEMORY_DATA[memory_id]

	return data.duplicate(true)


func get_memory_count() -> int:
	return get_unlocked_memories().size()


func get_total_memory_count() -> int:
	return MEMORY_FLAGS.size()


func reset_memories() -> void:
	for memory_id in MEMORY_FLAGS:
		var flag: StringName = MEMORY_FLAGS[memory_id]
		GameState.set_flag(flag, false)

	memories_reset.emit()


# ==================================================
# CHARACTER MEMORIES
# ==================================================

func get_character_memories(
	character_id: StringName
) -> Array[StringName]:

	var unlocked: Array[StringName] = []

	for memory_id in get_unlocked_memories():
		var data := get_memory_data(memory_id)

		var owner := StringName(
			data.get("character", "")
		)

		if owner == character_id:
			unlocked.append(memory_id)

	return unlocked


func get_character_memory_count(
	character_id: StringName
) -> int:

	return get_character_memories(character_id).size()


func get_anna_memory_count() -> int:
	return get_character_memory_count(&"anna")


# ==================================================
# ANNA BATH PROGRESSION
# ==================================================

func _check_anna_bath_completion() -> void:
	# Only after the prologue.
	if not GameState.is_prologue_completed():
		return

	# Anna must have been found.
	if not GameState.has_flag(&"anna_found"):
		return

	# Privacy choice must have been completed.
	if not GameState.has_trust_choice(&"reunion_privacy"):
		return

	# Prevent repeated completion.
	if GameState.has_flag(&"anna_bath_completed"):
		return

	# Wait until the current dialogue finishes.
	if DialogueManager.is_active:
		return

	var memory_count := get_anna_memory_count()

	print(
		"[AnnaBath] Memory progress: ",
		memory_count,
		"/",
		ANNA_BATH_MEMORY_REQUIREMENT
	)

	if memory_count < ANNA_BATH_MEMORY_REQUIREMENT:
		return

	GameState.set_flag(
		&"anna_bath_completed",
		true
	)

	ObjectiveManager.set_objective(
		"Volte ao quarto do casal."
	)

	print("[AnnaBath] Anna finished her shower.")
	print("[RoomAccess] Bathroom unlocked.")


# ==================================================
# STATE SIGNALS
# ==================================================

func _on_flag_changed(
	flag: StringName,
	value: bool
) -> void:

	if not value:
		return

	for memory_id in MEMORY_FLAGS:
		if MEMORY_FLAGS[memory_id] == flag:

			print(
				"[MemoryManager] Memory unlocked: %s"
				% memory_id
			)

			memory_unlocked.emit(memory_id)

			_check_anna_bath_completion.call_deferred()

			return


func _on_stage_changed(
	_previous: int,
	current: int
) -> void:

	if current == GameState.PrologueStage.COMPLETED:
		_check_anna_bath_completion.call_deferred()


func _on_dialogue_finished(
	_dialogue_id: StringName
) -> void:

	_check_anna_bath_completion.call_deferred()


func _on_state_loaded() -> void:
	_check_anna_bath_completion.call_deferred()


func _on_state_reset() -> void:
	memories_reset.emit()


# ==================================================
# MEMORY-BASED CHOICES
# ==================================================

func filter_choices(
	choices: Array[Dictionary]
) -> Array[Dictionary]:

	var available_choices: Array[Dictionary] = []

	for choice in choices:
		var required_memory: StringName = StringName(
			choice.get("required_memory", "")
		)

		if required_memory != &"":
			if not has_memory(required_memory):
				continue

		var available_choice: Dictionary = choice.duplicate(true)

		available_choice.erase("required_memory")

		available_choices.append(available_choice)

	return available_choices


# ==================================================
# DEBUG
# ==================================================

func debug_test_choices() -> void:
	var choices: Array[Dictionary] = [
		{
			"id": &"normal",
			"text": "Normal answer"
		},
		{
			"id": &"chess",
			"text": "Chess answer",
			"required_memory": &"chess_memory"
		},
		{
			"id": &"wine",
			"text": "Wine answer",
			"required_memory": &"wine_preferences"
		}
	]

	var available := filter_choices(choices)

	print("[MemoryTest] Available choices: ", available.size())

	for choice in available:
		print("[MemoryTest] Choice: ", choice["id"])
