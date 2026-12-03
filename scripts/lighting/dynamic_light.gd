extends PointLight2D

const BRIGHTNESS_TRANSITION := Vector2(0.7, 1.65)
const RADIUS_TRANSITION := Vector2(1.25, 2.65)
const SWAY_TRANSITION := Vector2(0.38, 0.95)
const MAX_BRIGHTNESS_PAUSE := 0.26
const MAX_RADIUS_PAUSE := 0.48
const MAX_SWAY_PAUSE := 0.12


class FlamePulse:
	var start := 0.0
	var target := 0.0
	var elapsed := 0.0
	var duration := 0.0
	var pause := 0.0

	func sample(delta: float, rng: RandomNumberGenerator, timing: Vector2, max_pause: float) -> float:
		if elapsed >= duration + pause:
			start = target
			target = rng.randf_range(-1.0, 1.0)
			elapsed = 0.0
			duration = rng.randf_range(timing.x, timing.y)
			pause = rng.randf_range(0.0, max_pause)
		elapsed += delta
		return lerpf(start, target, smoothstep(0.0, 1.0, elapsed / duration))


@export var base_energy: float = 2.2
@export var flicker_amount: float = 0.22
@export_range(0.0, 0.4, 0.01) var radius_variation: float = 0.13
@export var sway_pixels := Vector2.ZERO

@onready var base_texture_scale := texture_scale
@onready var base_offset := offset

var rng := RandomNumberGenerator.new()
var brightness_pulse := FlamePulse.new()
var radius_pulse := FlamePulse.new()
var horizontal_pulse := FlamePulse.new()
var vertical_pulse := FlamePulse.new()


func _ready() -> void:
	rng.seed = randi()
	energy = base_energy


func _process(delta: float) -> void:
	var brightness := brightness_pulse.sample(delta, rng, BRIGHTNESS_TRANSITION, MAX_BRIGHTNESS_PAUSE)
	var radius := radius_pulse.sample(delta, rng, RADIUS_TRANSITION, MAX_RADIUS_PAUSE)
	energy = maxf(0.0, base_energy + brightness * flicker_amount)
	texture_scale = base_texture_scale * (1.0 + radius * radius_variation)

	var horizontal := horizontal_pulse.sample(delta, rng, SWAY_TRANSITION, MAX_SWAY_PAUSE)
	var vertical := vertical_pulse.sample(delta, rng, SWAY_TRANSITION, MAX_SWAY_PAUSE)
	offset = base_offset + sway_pixels * Vector2(horizontal, vertical)
