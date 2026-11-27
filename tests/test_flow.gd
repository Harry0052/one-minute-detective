extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> the first case (TUTORIAL: the briefing, play, a walk to the gallery) ->
## PLAYING -> PAUSED (the minute stands still) -> PLAYING -> the app closed
## mid-minute and reopened (the case comes back exactly: T05) -> a wrong
## accusation (the case goes on) -> solved, paid once -> the case board ->
## HOME -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _minute() -> Minute:
	return App.current.get("minute")


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _top_modal_is(modal_name: String) -> bool:
	return await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == modal_name)


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	eq((_button("PlayButton") as Button).text, "PLAY", "a new player is offered PLAY")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("case"), "straight into the first case")
	eq(App.state, "TUTORIAL", "a first case is guided")
	ok(await _top_modal_is("BriefingModal"), "the briefing first")
	ok(await _press("StartButton"), "start")
	ok(await _wait(func() -> bool: return App.modal_count() == 0), "the briefing closes")
	var m := _minute()
	eq(m.time(), 0.0, "the minute waits for play")
	ok(await _press("PlayButton"), "play")
	ok(await _wait(func() -> bool: return m.time() > 1.0), "the minute runs")
	# walk to the gallery, through the screen's own tap handler
	var view: SceneView = App.current.get("view")
	App.current.call("_tap_scene", view.zone_screen(1).get_center())
	ok(m.walking(), "walking to the gallery")
	ok(await _wait(func() -> bool: return not (m.s["seen"] as Array).is_empty(), 1200), "something is seen in the gallery")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "the guide steps aside once something is seen")
	ok(bool(_disk()["tutorial_complete"]), "and that is saved at once")

	# ---- pause: the minute stands still
	ok(bool(App.current.get("playing")), "still playing")
	App.handle_back()
	eq(App.state, "PAUSED", "the back button pauses")
	var t_paused := m.time()
	for i in 90:
		await tree.process_frame
	eq(m.time(), t_paused, "ninety frames paused and the minute hasn't moved")
	ok(await _press("ResumeButton"), "Resume")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "playing again")
	ok(await _wait(func() -> bool: return m.time() > t_paused + 0.5), "and the minute runs on")

	# ---- a hint, then the app closed mid-minute
	App.current.call("_on_hint")
	eq(int(m.s["hints"]), 1, "a hint taken")
	App.current.set("playing", false)
	await tree.process_frame
	var snapshot := m.s.duplicate(true)
	var tokens := (App.current.get("bureau") as Bureau).tokens()
	await _close_app()

	# ---- T05: reopened, exactly as it was
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened to HOME")
	eq((_button("PlayButton") as Button).text, "CONTINUE", "CONTINUE is offered")
	ok(await _press("PlayButton"), "CONTINUE")
	ok(await _on("case"), "back on the case")
	m = _minute()
	eq(App.modal_count(), 0, "no briefing for a case already started")
	near(m.time(), float(snapshot["t"]), 0.0001, "the same second of the minute (T05)")
	eq(m.zone(), int(snapshot["zone"]), "the same room")
	eq(m.s["seen"], snapshot["seen"], "the same moments seen")
	eq(m.s["found"], snapshot["found"], "the same things found")
	eq(int(m.s["hints"]), 1, "the hint is remembered")
	eq((App.current.get("bureau") as Bureau).tokens(), tokens, "and the token stays spent")

	# ---- a wrong accusation, then solved
	Investigator.investigate(m)
	var sol: Dictionary = m.def["solution"]
	var wrong := ""
	for who in m.suspect_ids():
		if str(who) != str(sol["culprit"]):
			wrong = str(who)
	App.current.call("accuse", wrong, str(sol["evidence"][0]), str(sol["moment"]))
	eq(int(m.s["wrong"]), 1, "a wrong accusation counted")
	no(bool(m.s["solved"]), "the case goes on")
	eq(int(_disk()["bureau"]["progress"]["c1"]["wrong"]), 1, "and that is saved at once")
	App.current.call("accuse", str(sol["culprit"]), str(sol["evidence"][0]), str(sol["moment"]))
	ok(await _top_modal_is("SolvedModal"), "case closed")
	var done: Dictionary = App.current.get("last_close")
	ok(bool(done["ok"]) and bool(done["first"]), "solved for the first time")
	eq(int(done["stars"]), 2, "two stars after one wrong accusation")
	eq(int(_disk()["bureau"]["solved"]["c1"]), 2, "the stars are saved")
	no((_disk()["bureau"]["progress"] as Dictionary).has("c1"), "and the case in progress is cleared")
	eq(done["tools"], ["slow"], "slow motion earned")
	App.current.call("_solved")
	eq((Save.data["bureau"]["solved"] as Dictionary).size(), 1, "solving again does nothing more")
	ok(await _press("BoardButton"), "the case board")
	ok(await _on("board"), "the board screen")
	ok((_button("Case1Button") as Button).text.contains("2 of 3"), "case 1 shows its stars")
	ok((_button("Case2Button") as Button).text.contains("new case"), "case 2 is open")
	App.handle_back()
	ok(await _on("home"), "home")

	# ---- reset
	Save.reset_progress()
	App.go("case", {"case": "c1"})
	ok(await _on("case"), "the first case after a reset")
	eq(App.state, "TUTORIAL", "the guide is offered again")
	eq(_minute().s["seen"], [], "nothing seen yet")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
