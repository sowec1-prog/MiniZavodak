extends RefCounted

# Visible sprite body, excluding the transparent 112x63 canvas margins.
const CAR_HALF := Vector2(40.0, 20.0)
const RESTITUTION := 0.35
const SKIN := 0.05

# Normal points from B toward A. SAT handles rotated boxes and containment.
static func box_contact(a: Vector2, angle_a: float, half_a: Vector2, b: Vector2, angle_b: float, half_b: Vector2) -> Dictionary:
    var ax := Vector2.RIGHT.rotated(angle_a)
    var ay := ax.orthogonal()
    var bx := Vector2.RIGHT.rotated(angle_b)
    var by := bx.orthogonal()
    var offset := a - b
    var depth := INF
    var normal := Vector2.ZERO
    for axis: Vector2 in [ax, ay, bx, by]:
        var extent_a := absf(axis.dot(ax)) * half_a.x + absf(axis.dot(ay)) * half_a.y
        var extent_b := absf(axis.dot(bx)) * half_b.x + absf(axis.dot(by)) * half_b.y
        var overlap := extent_a + extent_b - absf(offset.dot(axis))
        if overlap <= 0.0:
            return {}
        if overlap < depth:
            depth = overlap
            normal = axis if offset.dot(axis) >= 0.0 else -axis
    return {"normal": normal, "depth": depth, "position": (a + b) * 0.5}

static func circle_contact(center: Vector2, angle: float, half: Vector2, circle: Vector2, radius: float) -> Dictionary:
    var local := (circle - center).rotated(-angle)
    var nearest := local.clamp(-half, half)
    var offset := nearest - local
    var distance := offset.length()
    var normal := Vector2.ZERO
    var depth := radius - distance
    if distance > 0.0001:
        if depth <= 0.0:
            return {}
        normal = offset / distance
    else:
        var to_edge := half - local.abs()
        if to_edge.x < to_edge.y:
            normal = Vector2(-1.0 if local.x >= 0.0 else 1.0, 0.0)
            depth = radius + to_edge.x
        else:
            normal = Vector2(0.0, -1.0 if local.y >= 0.0 else 1.0)
            depth = radius + to_edge.y
    return {"normal": normal.rotated(angle), "depth": depth, "position": center + nearest.rotated(angle)}

static func velocity(sim) -> Vector2:
    return Vector2.RIGHT.rotated(sim.heading) * sim.speed

static func set_velocity(sim, value: Vector2) -> void:
    sim.speed = value.length()
    if sim.speed > 0.001:
        sim.heading = value.angle()
