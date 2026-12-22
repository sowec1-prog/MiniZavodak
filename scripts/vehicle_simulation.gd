extends RefCounted
class_name VehicleSimulation

var position: Vector2 = Vector2.ZERO
var heading: float = 0.0
var speed: float = 0.0
var max_speed: float = 390.0
var mass: float = 1000.0
var reverse_speed: float = 135.0
var acceleration: float = 520.0
var braking: float = 720.0
var drag: float = 180.0
var turn_rate: float = 2.55

func apply_spec(spec: Dictionary) -> void:
    max_speed = float(spec.get("max_speed", max_speed))
    acceleration = float(spec.get("acceleration", acceleration))
    turn_rate = float(spec.get("handling", turn_rate))
    mass = float(spec.get("mass", mass))
    reverse_speed = max_speed * 0.34

func apply_obstacle_hit(speed_factor: float = 0.54) -> void:
    speed *= clampf(speed_factor, 0.15, 0.85)

func advance(delta: float, throttle: float, brake: float, steer: float, offroad: bool = false, water: bool = false, slippery: bool = false) -> void:
    var dt := maxf(0.0, delta)
    var gas := clampf(throttle, 0.0, 1.0)
    var brake_amount := clampf(brake, 0.0, 1.0)
    var mass_response := clampf(1000.0 / maxf(mass, 1.0), 0.62, 1.35)
    var grip := 0.30 if water else (0.34 if slippery else (0.58 if offroad else 1.0))
    var speed_limit := max_speed * (0.48 if offroad and not water else 1.0)
    var drag_rate := drag * (0.16 if water else (1.7 if offroad else 1.0))

    if gas > 0.0:
        speed = move_toward(speed, speed_limit, acceleration * mass_response * gas * dt)
    elif brake_amount > 0.0:
        if speed > 0.0:
            speed = move_toward(speed, 0.0, braking * mass_response * brake_amount * dt)
        else:
            speed = move_toward(speed, -reverse_speed, acceleration * mass_response * 0.55 * brake_amount * dt)
    else:
        speed = move_toward(speed, 0.0, drag_rate * dt)

    if absf(speed) > 2.0:
        var steering_scale := clampf(absf(speed) / max_speed, 0.18, 1.0)
        heading += steer * turn_rate * steering_scale * signf(speed) * grip * dt
    position += Vector2.RIGHT.rotated(heading) * speed * dt
