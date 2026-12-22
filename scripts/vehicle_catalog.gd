extends RefCounted
class_name VehicleCatalog

const IDS := ["racecar", "pickup", "taxi", "offroader", "sports_car", "van", "boat"]
const SPECS := {
    "racecar": {
        "name": "Závodák", "map": "kitchen", "color": Color("#e34843"),
        "max_speed": 470.0, "acceleration": 590.0, "handling": 2.85, "mass": 820.0,
    },
    "pickup": {
        "name": "Pickup", "map": "workshop", "color": Color("#3d82d1"),
        "max_speed": 350.0, "acceleration": 430.0, "handling": 1.75, "mass": 1540.0,
    },
    "taxi": {
        "name": "Taxík", "map": "kitchen", "color": Color("#f0c23e"),
        "max_speed": 385.0, "acceleration": 460.0, "handling": 2.15, "mass": 1190.0,
    },
    "offroader": {
        "name": "Teréňák", "map": "garden", "color": Color("#4d985b"),
        "max_speed": 365.0, "acceleration": 510.0, "handling": 2.05, "mass": 1430.0,
    },
    "sports_car": {
        "name": "Sporťák", "map": "billiards", "color": Color("#8656cf"),
        "max_speed": 505.0, "acceleration": 560.0, "handling": 2.72, "mass": 1030.0,
    },
    "van": {
        "name": "Dodávka", "map": "garden", "color": Color("#e47b32"),
        "max_speed": 325.0, "acceleration": 365.0, "handling": 1.48, "mass": 1670.0,
    },
    "boat": {
        "name": "Člun", "map": "bath", "color": Color("#4a9cd4"),
        "max_speed": 305.0, "acceleration": 420.0, "handling": 1.20, "mass": 980.0,
    },
}

static func ids() -> Array:
    return IDS.duplicate()

static func get_spec(vehicle_id: String) -> Dictionary:
    return SPECS.get(vehicle_id, SPECS["racecar"]).duplicate(true)

static func map_for_vehicle(vehicle_id: String) -> String:
    return str(get_spec(vehicle_id).map)

static func map_name(map_id: String) -> String:
    match map_id:
        "kitchen": return "Kuchyňský stůl"
        "workshop": return "Dílenský stůl"
        "garden": return "Zahrada"
        "bath": return "Vana s čluny"
        "billiards": return "Kulečníkový stůl"
        _: return "Kuchyňský stůl"
