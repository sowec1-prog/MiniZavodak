extends SceneTree

var lobby
var received_host_and_guest := false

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
	lobby.update_local_profile("Guest", "taxi", Color("#00c6ff"))
	var error: int = lobby.join_server("127.0.0.1", port)
	_expect(error == OK, "client should start connecting to host")
	await create_timer(5.0).timeout
	_expect(received_host_and_guest, "client should receive the host and its own synchronized paint profile")
	lobby.close_session()
	print("PASS: client received host and local paint profiles")
	quit(0)

func _on_roster_changed(roster: Array) -> void:
	var host_seen := false
	var guest_seen := false
	for profile in roster:
		var peer_id := int(profile.get("peer_id", 0))
		var color := Color.from_string(str(profile.get("paint_color", "")), Color.BLACK)
		if peer_id == 1 and str(profile.get("vehicle_id", "")) == "racecar":
			host_seen = color.is_equal_approx(Color("#e34843"))
		if peer_id > 1 and str(profile.get("vehicle_id", "")) == "taxi":
			guest_seen = color.is_equal_approx(Color("#00c6ff"))
	received_host_and_guest = host_seen and guest_seen
