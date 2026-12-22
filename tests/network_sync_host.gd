extends SceneTree

var lobby
var received_guest := false

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("FAIL: " + message)
	quit(1)

func _run() -> void:
	var script = load("res://scripts/network_color_lobby.gd")
	_expect(script != null, "network lobby service should exist")
	if script == null:
		return
	lobby = script.new()
	root.add_child(lobby)
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if not args.is_empty() else 24567
	lobby.roster_changed.connect(_on_roster_changed)
	lobby.update_local_profile("Host", "racecar", Color("#e34843"))
	var error: int = lobby.host_server(port)
	_expect(error == OK, "host should open an ENet session")
	print("READY")
	await create_timer(8.0).timeout
	_expect(received_guest, "host should receive the remote player's car and paint color")
	lobby.close_session()
	print("PASS: host received guest paint profile")
	quit(0)

func _on_roster_changed(roster: Array) -> void:
	for profile in roster:
		if int(profile.get("peer_id", 0)) > 1 and str(profile.get("vehicle_id", "")) == "taxi":
			var color := Color.from_string(str(profile.get("paint_color", "")), Color.BLACK)
			if color.is_equal_approx(Color("#00c6ff")):
				received_guest = true
