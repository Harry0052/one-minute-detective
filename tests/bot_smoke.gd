extends Bot
## Play-test bot: starts the real game and plays it with real touch events -
## the guided first case (briefing, play, a tap on the gallery), an object
## inspected while paused (time stands still: T03), a timeline marker tapped to
## jump back, a rewind that puts everyone back (T01), a hint, the pause menu
## (the minute stands still), the app sent to the background mid-minute (T05),
## a wrong accusation and the lesson it teaches (T04), then all six cases
## closed through the accusation dialog, the tools appearing as they're
## earned, the case board and settings. On every screen, every piece of text is
## checked for size and contrast and every suspect for a shape (T06).
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 13


func _minute() -> Minute:
	return App.current.get("minute")


func _view() -> SceneView:
	return App.current.get("view")


func _text(node_name: String) -> String:
	var n := find(node_name)
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	return ""


func _note() -> String:
	return _text("NoteLabel")


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _coach_text() -> String:
	var coach: Array = App.current.find_children("*", "Coach", true, false)
	if coach.is_empty() or not (coach[0] as Coach).is_showing():
		return ""
	return (coach[0] as Coach).text


## Every visible label and button: big enough, and readable against what's behind it (T06).
func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		var px := c.get_theme_font_size("font_size")
		if px < MIN_PX:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.SLATE


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout()
	_audit_text(App.screen_name if App.modal_count() == 0 else str(App.top_modal().name))


## Taps a control inside a scrolling list: scrolled into view first, as a finger would.
func _tap_in_list(node_name: String) -> bool:
	var c := await wait_for(node_name)
	if c == null:
		return false
	var sc := _scroll_parent(c)
	if sc != null:
		sc.ensure_control_visible(c)
		await wait(0.25)
	await tap(c.get_global_rect().get_center())
	await wait(0.15)
	return true


## Accuses through the dialog, by tapping the three choices and the button.
func _accuse_by_hand(who: String, evidence_id: String, moment_id: String) -> void:
	await tap_node("AccuseButton")
	if await wait_for("AccuseModal") == null:
		return
	await wait(0.3)
	await _tap_in_list("Suspect%sButton" % who.to_pascal_case())
	await _tap_in_list("Evidence%sButton" % evidence_id.to_pascal_case())
	await _tap_in_list("Moment%sButton" % moment_id.to_pascal_case())
	var confirm := find("ConfirmAccuseButton") as BaseButton
	expect(confirm != null and not confirm.disabled, "Accuse is ready once all three are chosen")
	await tap_node("ConfirmAccuseButton")
	await wait(0.6)


## Every suspect seen on screen has a shape of their own as well as a colour (T06).
func _audit_suspects(where: String) -> void:
	var m := _minute()
	var shapes := {}
	for sp in m.def["suspects"]:
		shapes[str(sp["shape"])] = true
		expect(["circle", "square", "triangle"].has(str(sp["shape"])), "%s: %s has a drawn shape" % [where, str(sp["name"])])
	expect(shapes.size() == (m.def["suspects"] as Array).size(), "%s: no two suspects share a shape" % where)


func _solve_current(how: String) -> void:
	var m := _minute()
	Investigator.investigate(m)
	await wait(0.2)
	var sol: Dictionary = m.def["solution"]
	var ev := ""
	for e in sol["evidence"]:
		if m.evidence().has(str(e)):
			ev = str(e)
	await _accuse_by_hand(str(sol["culprit"]), ev, str(sol["moment"]))
	expect(await wait_for("SolvedModal") != null, "%s: case closed" % how)


func run() -> void:
	step("cold start: home")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")
	expect(_text("PlayButton") == "PLAY", "a new player is offered PLAY")

	step("settings from home")
	await tap_node("SettingsButton")
	await wait_for("SettingsModal")
	await wait(0.4)
	_screen()
	await tap_node("ReducedMotionToggle")
	expect(bool(Save.setting("reduced_motion")), "reduce-motion toggle switches on")
	await tap_node("ReducedMotionToggle")
	expect(not bool(Save.setting("reduced_motion")), "and off again")
	var slider := await wait_for("SfxSlider")
	if slider != null:
		var r := slider.get_global_rect()
		await drag(Vector2(r.position.x + r.size.x * 0.9, r.get_center().y), Vector2(r.position.x + r.size.x * 0.3, r.get_center().y), 0.2)
		expect(float(Save.setting("sfx")) < 0.6, "dragging the SFX slider lowers the volume (now %.2f)" % float(Save.setting("sfx")))
	await tap_node("DoneButton")
	await wait(0.3)

	# ---- the first case, guided ------------------------------------------------------------------
	step("the first case: the briefing")
	await tap_node("PlayButton")
	await wait_screen("case")
	expect(await wait_for("BriefingModal") != null, "a briefing opens the case")
	await wait(0.4)
	_screen()
	await shot("briefing")
	expect(App.state == "TUTORIAL", "the first case is guided")
	await tap_node("StartButton")
	await wait(0.5)
	var m := _minute()
	_screen()
	_audit_suspects("case 1")
	expect(_coach_text().contains("play"), "the guide points at play: '%s'" % _coach_text())
	await shot("guide_play")

	step("press play, then walk to the gallery")
	await tap_node("PlayButton")
	await wait_until(func() -> bool: return m.time() > 1.0, 3.0)
	expect(m.time() > 1.0, "the minute runs")
	await wait_until(func() -> bool: return _coach_text().contains("Gallery"), 3.0)
	expect(_coach_text().contains("Gallery"), "the guide points at the gallery: '%s'" % _coach_text())
	await shot("guide_gallery")
	await tap(_view().zone_screen(1).get_center())
	await wait(0.1)
	expect(m.walking() or m.zone() == 1, "walking to the gallery")
	await wait_until(func() -> bool: return not (m.s["seen"] as Array).is_empty(), 15.0)
	expect(not (m.s["seen"] as Array).is_empty(), "something is seen in the gallery")
	expect(App.state == "PLAYING", "the guide steps aside")
	expect(_note().begins_with("0:"), "what was seen is written down: '%s'" % _note())
	await wait(0.5)
	await shot("seen")

	step("T03: inspecting while paused stands still")
	await tap_node("PlayButton")
	await wait(0.2)
	expect(not bool(App.current.get("playing")), "paused")
	var t0 := m.time()
	var obj: Dictionary = {}
	for o in m.def["objects"]:
		if int(o["zone"]) == m.zone():
			obj = o
	if expect(not obj.is_empty(), "there is something to inspect here"):
		await tap(_view().to_screen(Minute.spot_pos(int(obj["zone"]), int(obj["spot"]))))
		await wait(0.3)
		expect(_note().begins_with(str(obj["name"])), "the inspection is read out: '%s'" % _note())
		await tap(_view().to_screen(Minute.spot_pos(int(obj["zone"]), int(obj["spot"]))))
		await wait(0.5)
		expect(m.time() == t0, "and the clock hasn't moved (%.2f -> %.2f)" % [t0, m.time()])
		await shot("inspect")

	step("a timeline marker jumps back to its moment")
	var tl: TimelineView = App.current.get("timeline")
	var marks := tl.markers()
	var first_seen := str(m.s["seen"][0])
	for mk in marks:
		if str(mk["id"]) == first_seen:
			await tap(tl.get_global_rect().position + (mk["pos"] as Vector2))
	await wait(0.3)
	expect(tl.selected == first_seen, "the marker is selected")
	expect(m.time() < float(m.event(first_seen)["t"]), "the minute is back just before it (%.1f)" % m.time())

	step("T01: rewind puts everyone back")
	await tap_node("PlayButton")
	await wait(2.0)
	var at_start := {}
	for id in m.suspect_ids():
		at_start[id] = m.actor_pos(str(id), 0.0)
	var seen_count := (m.s["seen"] as Array).size()
	await tap_node("RewindButton")
	await wait(0.2)
	expect(m.time() == 0.0, "back to 0:00")
	var same := true
	for id in m.suspect_ids():
		if not _view().actor_screen(str(id)).is_equal_approx(_view().to_screen(at_start[id])):
			same = false
	expect(same, "every suspect is drawn where they started")
	expect((m.s["seen"] as Array).size() == seen_count, "and nothing seen is forgotten")
	await shot("rewound")

	step("a hint")
	var tokens := (App.current.get("bureau") as Bureau).tokens()
	await tap_node("HintButton")
	await wait(0.3)
	expect((App.current.get("bureau") as Bureau).tokens() == tokens - 1, "a hint costs a token")
	expect(_view().hint_zone >= 0, "a room is marked")
	expect(_text("HintButton") == "Hint %d" % (tokens - 1), "the button shows what's left")
	await wait(0.6)
	await shot("hint")

	step("pause: the minute stands still")
	await tap_node("PlayButton")
	await wait(0.5)
	App.handle_back()
	await wait_for("PauseModal")
	expect(App.state == "PAUSED", "the back button pauses")
	var tp := m.time()
	await wait(1.0)
	expect(m.time() == tp, "a second paused, and the minute hasn't moved")
	_screen()
	await shot("paused")
	await tap_node("ResumeButton")
	await wait(0.6)
	expect(App.state == "PLAYING", "resumed")
	expect(m.time() > tp, "and the minute runs on")

	step("T05: sent to the background mid-minute")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	expect(not bool(App.current.get("playing")), "the minute stops when the app goes to the background")
	var saved: Dictionary = _disk()["bureau"]["progress"].get("c1", {})
	expect(absf(float(saved.get("t", -1.0)) - m.time()) < 0.001, "the exact second is on disk (%.2f / %.2f)" % [float(saved.get("t", -1.0)), m.time()])
	expect(saved.get("seen", []) == m.s["seen"], "and what was seen")

	step("T04: a wrong accusation teaches")
	Investigator.investigate(m)
	await wait(0.2)
	await tap_node("CluesButton")
	await wait_for("ClueSheetModal")
	await wait(0.3)
	_screen()
	await shot("clue_sheet")
	await tap_node("OkButton")
	await wait(0.4)
	var sol: Dictionary = m.def["solution"]
	var wrong := ""
	for who in m.suspect_ids():
		if str(who) != str(sol["culprit"]):
			wrong = str(who)
	await tap_node("AccuseButton")
	await wait_for("AccuseModal")
	await wait(0.4)
	_screen()
	await shot("accuse")
	var confirm := find("ConfirmAccuseButton") as BaseButton
	expect(confirm != null and confirm.disabled, "Accuse waits until who, clue and moment are chosen")
	await tap_node("CancelButton")
	await wait(0.4)
	await _accuse_by_hand(wrong, str(sol["evidence"][0]), str(sol["moment"]))
	expect(int(m.s["wrong"]) == 1, "the wrong accusation is counted")
	expect(not bool(m.s["solved"]), "the case goes on")
	expect(_note() == str(m.def["wrong"][wrong]), "and its lesson is shown: '%s'" % _note())
	await shot("wrong")

	step("case 1 closed by hand")
	await _accuse_by_hand(str(sol["culprit"]), str(sol["evidence"][0]), str(sol["moment"]))
	expect(await wait_for("SolvedModal") != null, "case closed")
	await wait(0.8)
	_screen()
	expect(find("NewTool") != null, "the new tool is announced")
	await shot("solved")
	expect(int(_disk()["bureau"]["solved"].get("c1", 0)) == 2, "two stars saved")
	await tap_node("NextButton")
	await wait_screen("case")

	# ---- the rest of the cases ---------------------------------------------------------------------
	for i in range(2, 7):
		var id := "c%d" % i
		step("case %d" % i)
		expect(await wait_for("BriefingModal") != null, "%s: briefing" % id)
		await wait(0.3)
		_screen()
		await tap_node("StartButton")
		await wait(0.4)
		m = _minute()
		expect(str(m.def["id"]) == id, "%s is open" % id)
		_audit_suspects(id)
		expect(find("SlowButton") != null, "%s: slow motion is on the controls" % id)
		expect((find("BackTenButton") != null) == (i >= 3), "%s: ten-seconds-back appears once earned" % id)
		if i == 2:
			await tap_node("SlowButton")
			await tap_node("PlayButton")
			await wait(1.0)
			expect(m.time() > 0.3 and m.time() < 0.7, "%s: slow motion runs at half speed (%.2f s in 1 s)" % [id, m.time()])
			await tap_node("PlayButton")
			await tap_node("SlowButton")
		if i == 3:
			await tap_node("PlayButton")
			await wait(2.0)
			await tap_node("PlayButton")
			var before := m.time()
			await tap_node("BackTenButton")
			await wait(0.2)
			expect(m.time() == 0.0 and before > 0.0, "%s: ten seconds back from %.1f lands at the start" % [id, before])
		await wait(0.5)
		await shot("case_%d" % i)
		await _solve_current(id)
		await wait(0.6)
		_screen()
		expect(int(_disk()["bureau"]["solved"].get(id, 0)) == 3, "%s: three stars saved" % id)
		if i < 6:
			await tap_node("NextButton")
			await wait_screen("case")
		else:
			await shot("last_solved")
			await tap_node("BoardButton")
			await wait_screen("board")

	step("the case board")
	await wait(0.5)
	_screen()
	await shot("board")
	for i in range(1, 7):
		expect(_text("Case%dButton" % i).contains("of 3 stars"), "case %d shows its stars: '%s'" % [i, _text("Case%dButton" % i)])
	expect(find("ToolBoard") != null, "the tools are listed")
	await tap_node("Case1Button")
	await wait_screen("case")
	await wait_for("BriefingModal")
	await tap_node("StartButton")
	await wait(0.4)
	expect(_minute().s["seen"] == [], "a closed case opens fresh to play again")
	App.handle_back()
	await wait_for("PauseModal")
	await tap_node("PauseHomeButton")
	await wait_screen("home")
	await wait(0.6)
	_screen()
	expect(_text("PlayButton") == "CONTINUE", "CONTINUE on the way back")
	expect(_text("ProgressLine").contains("Every case"), "home says every case is closed: '%s'" % _text("ProgressLine"))
	await shot("home_done")
