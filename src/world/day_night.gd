class_name DayNight
extends Node

## Lights the scene for the time of day of [member cycle] (RF-11): sun and
## ambient light drop to a tenth at night, with a blue tint.

const NIGHT_LIGHT: float = 0.1
const NIGHT_COLOR: Color = Color(0.55, 0.65, 1.0)
const DAY_COLOR: Color = Color.WHITE

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

var cycle: DayCycle = DayCycle.new()


## Moves the clock on by [param delta] seconds of play and relights the scene.
func advance(delta: float) -> void:
	cycle.advance(delta)
	apply()


func apply() -> void:
	var light: float = lerpf(NIGHT_LIGHT, 1.0, cycle.daylight())
	var direction: Vector3 = cycle.light_direction()
	# A directional light shines along its -Z: from the sun towards the ground.
	sun.basis = Basis.looking_at(-direction, Vector3.UP)
	sun.light_energy = light
	sun.light_color = NIGHT_COLOR.lerp(DAY_COLOR, cycle.daylight())
	var environment: Environment = world_environment.environment
	environment.ambient_light_energy = light
	environment.background_energy_multiplier = light
