
extends Node

# ==================================================
# SIGNALS
# ==================================================

signal prologue_started
signal opening_started
signal phone_ringing
signal phone_answered
signal phone_shock_started
signal phone_call_finished
signal grief_started
signal grief_finished
signal exploration_started


# ==================================================
# CONSTANTS
# ==================================================

const OPENING_EVENT: StringName = &"prologue_opening"
const OPENING_DIALOGUE: StringName = &"prologue_waiting"
const PHONE_DIALOGUE: StringName = &"prologue_phone_call"
const GRIEF_DIALOGUE: StringName = &"prologue_grief"

const OPENING_DURATION: float = 5.0
const PHONE_RING_DURATION: float = 2.5
const GRIEF_SILENCE_DURATION: float = 3.0

const SHOCK_LINE: String = "A Anna morreu?"


# ==================================================
# STATE
# ==================================================

var opening_active: bool = false
var phone_shock_triggered: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	StoryEventManager.event_triggered.connect(
		_on_event_triggered
	)

	DialogueManager.dialogue_finished.connect(
		_on_dialogue_finished
	)

	DialogueManager.line_changed.connect(
		_on_line_changed
	)

	GameState.state_reset.connect(
		_reset_controller
	)

	print("[PrologueController] Initialized successfully.")


# ==================================================
# PROLOGUE START
# ==================================================

func start_prologue() -> void:
	if opening_active:
		return

	if GameState.is_prologue_completed():
		return

	if GameState.has_flag(&"phone_call_received"):
		return

	if GameState.get_stage() != GameState.PrologueStage.WAITING:
		return

	if DialogueManager.is_active:
		return

	StoryEventManager.trigger_event(
		OPENING_EVENT,
		true
	)


func _on_event_triggered(event_id: StringName) -> void:
	match event_id:
		OPENING_EVENT:
			_start_opening()

		_:
			StoryEventManager.cancel_event(event_id)


# ==================================================
# OPENING - GARDEN
# ==================================================


func _start_opening() -> void:
	opening_active = true
	phone_shock_triggered = false

	add_to_group(&"narrative_movement_lock")

	ObjectiveManager.clear_objective()

	prologue_started.emit()
	opening_started.emit()

	# Allow the opening animation to play
	# before displaying the first dialogue.
	await get_tree().create_timer(
		OPENING_DURATION
	).timeout

	if not opening_active:
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Ela já deveria ter chegado..."
		},
		{
			"speaker": "Oliver",
			"text": "Será que perdeu a noção da hora de novo?"
		},
		{
			"speaker": "Oliver",
			"text": "Eu devia ter perguntado a que horas ela voltaria."
		},
		{
			"speaker": "Oliver",
			"text": "Você também está esperando por ela, não é?"
		},
		{
			"speaker": "Oliver",
			"text": "Pelo menos um de nós parece tranquilo."
		},
		{
			"speaker": "Oliver",
			"text": "Vamos esperar mais um pouco."
		}
	]

	DialogueManager.start_dialogue(
		OPENING_DIALOGUE,
		lines
	)


# ==================================================
# DIALOGUE EVENTS
# ==================================================

func _on_dialogue_finished(dialogue_id: StringName) -> void:
	if not opening_active:
		return

	match dialogue_id:
		OPENING_DIALOGUE:
			_start_phone_call.call_deferred()

		PHONE_DIALOGUE:
			_start_grief.call_deferred()

		GRIEF_DIALOGUE:
			_finish_opening.call_deferred()


func _on_line_changed(
	speaker: String,
	text: String
) -> void:
	if not opening_active:
		return

	if phone_shock_triggered:
		return

	if speaker != "Oliver":
		return

	if text == SHOCK_LINE:
		phone_shock_triggered = true
		phone_shock_started.emit()


# ==================================================
# PHONE CALL
# ==================================================

func _start_phone_call() -> void:
	if not opening_active:
		return

	GameState.advance_stage(
		GameState.PrologueStage.PHONE_CALL
	)

	phone_ringing.emit()

	await get_tree().create_timer(
		PHONE_RING_DURATION
	).timeout

	if not opening_active:
		return

	phone_answered.emit()

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Alô?"
		},
		{
			"speaker": "Oliver",
			"text": "Sim, sou eu."
		},
		{
			"speaker": "Oliver",
			"text": "Do hospital...?"
		},
		{
			"speaker": "Oliver",
			"text": "Sim, Anna é minha esposa."
		},
		{
			"speaker": "Oliver",
			"text": "Aconteceu alguma coisa com ela?"
		},
		{
			"speaker": "Oliver",
			"text": "Como assim?"
		},
		{
			"speaker": "Oliver",
			"text": "Mas... ela estava dirigindo."
		},
		{
			"speaker": "Oliver",
			"text": "Espera. Em que estado ela está?"
		},
		{
			"speaker": "Oliver",
			"text": "..."
		},
		{
			"speaker": "Oliver",
			"text": "Não. O que vocês estão querendo dizer?"
		},
		{
			"speaker": "Oliver",
			"text": SHOCK_LINE
		},
		{
			"speaker": "Oliver",
			"text": "Não... Não, deve ter algum engano."
		},
		{
			"speaker": "Oliver",
			"text": "Tem certeza de que é ela?"
		},
		{
			"speaker": "Oliver",
			"text": "A mãe dela está aí?"
		},
		{
			"speaker": "Oliver",
			"text": "Ela já reconheceu o corpo...?"
		},
		{
			"speaker": "Oliver",
			"text": "Meu Deus..."
		},
		{
			"speaker": "Oliver",
			"text": "Eu falei com ela hoje..."
		},
		{
			"speaker": "Oliver",
			"text": "Ela estava bem..."
		},
		{
			"speaker": "Oliver",
			"text": "Eu preciso ir até aí."
		},
		{
			"speaker": "Oliver",
			"text": "..."
		},
		{
			"speaker": "Oliver",
			"text": "Certo. Eu entendo."
		},
		{
			"speaker": "Oliver",
			"text": "Obrigado."
		}
	]

	DialogueManager.start_dialogue(
		PHONE_DIALOGUE,
		lines
	)


# ==================================================
# GRIEF
# ==================================================

func _start_grief() -> void:
	if not opening_active:
		return

	GameState.set_flag(
		&"phone_call_received",
		true
	)

	phone_call_finished.emit()
	grief_started.emit()

	await get_tree().create_timer(
		GRIEF_SILENCE_DURATION
	).timeout

	if not opening_active:
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Não..."
		},
		{
			"speaker": "Oliver",
			"text": "Anna..."
		},
		{
			"speaker": "Oliver",
			"text": "Você estava bem..."
		},
		{
			"speaker": "Oliver",
			"text": "Como isso pôde acontecer?"
		},
		{
			"speaker": "Oliver",
			"text": "Eu estava esperando você voltar."
		},
		{
			"speaker": "Oliver",
			"text": "..."
		},
		{
			"speaker": "Oliver",
			"text": "Por favor..."
		},
		{
			"speaker": "Oliver",
			"text": "Volta pra casa."
		},
		{
			"speaker": "Oliver",
			"text": "Eu não sei o que fazer."
		},
		{
			"speaker": "Oliver",
			"text": "Eu não consigo pensar."
		},
		{
			"speaker": "Oliver",
			"text": "Preciso de uma bebida."
		}
	]

	DialogueManager.start_dialogue(
		GRIEF_DIALOGUE,
		lines
	)


# ==================================================
# OPENING COMPLETION
# ==================================================

func _finish_opening() -> void:
	if not opening_active:
		return

	GameState.advance_stage(
		GameState.PrologueStage.DRINK
	)

	ObjectiveManager.set_objective(
		"Procure algo para beber."
	)

	grief_finished.emit()

	opening_active = false

	remove_from_group(&"narrative_movement_lock")

	StoryEventManager.complete_event(
		OPENING_EVENT
	)

	exploration_started.emit()

	print("[PrologueController] Opening completed.")


# ==================================================
# PUBLIC STATE
# ==================================================

func is_opening_active() -> bool:
	return opening_active


# ==================================================
# RESET
# ==================================================

func _reset_controller() -> void:
	opening_active = false
	phone_shock_triggered = false

	remove_from_group(&"narrative_movement_lock")
