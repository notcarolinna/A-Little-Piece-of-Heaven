extends Node


func _ready() -> void:
	_start_opening.call_deferred()


func _start_opening() -> void:
	if GameState.get_stage() != GameState.PrologueStage.WAITING:
		return

	if GameState.has_flag(&"phone_call_received"):
		return

	PrologueController.start_prologue()
