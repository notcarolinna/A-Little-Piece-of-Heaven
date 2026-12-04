
extends Node



# ==================================================
# SIGNALS
# ==================================================

signal stage_changed(previous: int, current: int)
signal flag_changed(flag: StringName, value: bool)
signal state_reset
signal state_loaded

# ==================================================
# PROLOGUE STAGES
# ==================================================

enum PrologueStage {
	WAITING,
	PHONE_CALL,
	DRINK,
	KEY,
	WISH,
	BLACKOUT,
	NOISES,
	ESCAPE,
	SUITE,
	REUNION,
	COMPLETED
}

var prologue_stage: PrologueStage = PrologueStage.WAITING


# ==================================================
# NARRATIVE FLAGS
# ==================================================

var phone_call_received: bool = false
var drink_cabinet_inspected: bool = false
var basement_key_collected: bool = false
var basement_unlocked: bool = false
var drink_consumed: bool = false
var wish_made: bool = false
var blackout_completed: bool = false
var atelier_sounds_triggered: bool = false
var basement_light_broken: bool = false
var second_floor_unlocked: bool = false
var vase_event_triggered: bool = false
var anna_found: bool = false
var anna_bath_completed: bool = false
var chess_memory_unlocked: bool = false
var wine_preferences_known: bool = false

const STATE_VERSION: int = 1

const VALID_FLAGS = [
	&"phone_call_received",
	&"drink_cabinet_inspected",
	&"basement_key_collected",
	&"basement_unlocked",
	&"drink_consumed",
	&"wish_made",
	&"blackout_completed",
	&"atelier_sounds_triggered",
	&"basement_light_broken",
	&"second_floor_unlocked",
	&"vase_event_triggered",
	&"anna_found",
	&"anna_bath_completed",
	&"chess_memory_unlocked",
	&"wine_preferences_known"
]


# ==================================================
# INITIALIZATION
# ==================================================


func _ready() -> void:
	print("[GameState] Initialized successfully.")
	print("[GameState] Current stage: ",
		PrologueStage.keys()[prologue_stage])

# ==================================================
# STAGE MANAGEMENT
# ==================================================

func get_stage() -> PrologueStage:
	return prologue_stage


func advance_stage(next_stage: PrologueStage) -> bool:
	if next_stage != prologue_stage + 1:
		push_warning("[GameState] Invalid stage transition.")
		return false

	var previous_stage := prologue_stage
	prologue_stage = next_stage

	stage_changed.emit(previous_stage, prologue_stage)

	print("[GameState] Stage changed: ",
		PrologueStage.keys()[previous_stage],
		" -> ",
		PrologueStage.keys()[prologue_stage])

	return true


func is_prologue_completed() -> bool:
	return prologue_stage == PrologueStage.COMPLETED


# ==================================================
# FLAG MANAGEMENT
# ==================================================

func has_flag(flag: StringName) -> bool:
	if not VALID_FLAGS.has(flag):
		push_warning("[GameState] Unknown flag: " + str(flag))
		return false

	return get(flag) == true


func set_flag(flag: StringName, value: bool = true) -> bool:
	if not VALID_FLAGS.has(flag):
		push_warning("[GameState] Unknown flag: " + str(flag))
		return false

	if has_flag(flag) == value:
		return false

	set(flag, value)
	flag_changed.emit(flag, value)

	print("[GameState] Flag changed: ", flag, " = ", value)

	return true


func trigger_once(flag: StringName) -> bool:
	return set_flag(flag, true)


# ==================================================
# ROOM ACCESS MANAGEMENT
# ==================================================

func can_access_room(room_id: StringName) -> bool:
	match room_id:

		# Always accessible
		&"garden", &"living_room", &"dining_room", \
		&"kitchen", &"main_staircase":
			return true

		# Basement
		&"flooded_stairwell", &"game_room":
			return basement_unlocked and not second_floor_unlocked

		# Second floor
		&"upper_hall", &"master_bedroom", &"closet":
			return second_floor_unlocked

		# Bathroom
		&"ensuite_bathroom":
			if not second_floor_unlocked:
				return false

			if is_prologue_completed():
				return anna_bath_completed

			return true

		# Post-prologue rooms
		&"guest_bedroom", &"storage":
			return is_prologue_completed()

		# Locked during the prologue
		&"garage_workshop", &"gym", &"atelier", \
		&"ritual_corridor", &"ritual_room", \
		&"hidden_archive", &"grand_ritual_chamber":
			return false

		_:
			push_warning("[GameState] Unknown room: " + str(room_id))
			return false

# ==================================================
# STATE RESET
# ==================================================

func reset_state() -> void:
	prologue_stage = PrologueStage.WAITING

	for flag in VALID_FLAGS:
		set(flag, false)

	state_reset.emit()

	print("[GameState] State reset successfully.")


# ==================================================
# STATE EXPORT AND IMPORT
# ==================================================

func export_state() -> Dictionary:
	var flags: Dictionary = {}

	for flag in VALID_FLAGS:
		flags[str(flag)] = has_flag(flag)

	return {
		"version": STATE_VERSION,
		"prologue_stage": int(prologue_stage),
		"flags": flags
	}


func import_state(data: Dictionary) -> bool:
	if data.get("version", -1) != STATE_VERSION:
		push_warning("[GameState] Incompatible state version.")
		return false

	var saved_stage = data.get("prologue_stage", -1)

	if not (saved_stage is int or saved_stage is float):
		return false

	if saved_stage != int(saved_stage):
		return false

	if not PrologueStage.values().has(int(saved_stage)):
		push_warning("[GameState] Invalid saved stage.")
		return false

	var saved_flags = data.get("flags", {})

	if not saved_flags is Dictionary:
		push_warning("[GameState] Invalid saved flags.")
		return false

	# Validate flags before changing the current state
	for flag in VALID_FLAGS:
		if not saved_flags.has(str(flag)):
			push_warning("[GameState] Missing saved flag.")
			return false

		if not saved_flags[str(flag)] is bool:
			push_warning("[GameState] Invalid flag value.")
			return false

	# Restore validated state
	prologue_stage = int(saved_stage) as PrologueStage

	for flag in VALID_FLAGS:
		set(flag, saved_flags[str(flag)])

	state_loaded.emit()

	print("[GameState] State loaded successfully.")

	return true
