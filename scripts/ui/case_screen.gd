extends Screen
## A case: the diorama, the timeline, and the controls. Press play and the
## minute runs; tap a room to walk there (you see only the room you stand
## in); tap an object to inspect it, playing or paused; rewind to start again
## knowing what you know. Tap a marker on the timeline to read it and return
## to that moment. Accuse when you can say who, with which clue, and when.
## The minute runs on a fixed 1/60 s step and stands still while paused.

var bureau: Bureau
var minute: Minute
## The rules again, under the name the shared soak bot looks for.
var sim: Variant
var view: SceneView
var timeline: TimelineView
var playing: bool = false
var slow: bool = false
var autoplay: bool = false
var case_id: String = ""
var last_close: Dictionary = {}

var _clock: SimClock = SimClock.new()
var _coach: Coach
var _note: Label
var _clock_label: Label
var _hint_button: KitButton
var _play_button: KitButton
var _slow_button: KitButton
var _leaving: bool = false
var _save_wait: float = 0.0
var _closed: bool = false


func _enter() -> void:
	bureau = Progress.bureau(Save.data)
	case_id = str(screen_args.get("case", bureau.next_case()))
	if case_id.is_empty() or not bureau.is_open(case_id):
		case_id = "c1"
	var fresh := not bureau.in_progress(case_id)
	minute = bureau.open_case(case_id)
	sim = minute
	Save.commit()
	var bg := ColorRect.new()
	bg.color = Pal.SLATE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	view = SceneView.new()
	view.name = "SceneView"
	view.minute = minute
	add_child(view)
	var safe := UI.safe_area(10.0, 560.0)
	add_child(safe)
	var col := UI.vbox(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(col)
	var head := UI.hbox(6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: leave_to("board"))
	head.add_child(back)
	# a long title wraps onto a second line rather than being cut off
	var title := UI.label(str(minute.def["title"]), 16, Pal.CHALK, true, HORIZONTAL_ALIGNMENT_LEFT)
	title.name = "CaseTitle"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_clock_label = UI.label("0:00", 20, Pal.BRASS, true)
	_clock_label.name = "ClockLabel"
	_clock_label.custom_minimum_size.x = 64
	head.add_child(_clock_label)
	_hint_button = UI.button("Hint", "secondary", "bulb")
	_hint_button.name = "HintButton"
	_hint_button.custom_minimum_size = Vector2(88, 52)
	_hint_button.pressed.connect(_on_hint)
	head.add_child(_hint_button)
	var note := UI.card(10.0, Draw.alpha(Pal.CHALK, 0.95), false)
	note.name = "NoteCard"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(note)
	_note = UI.label(str(minute.def["intro"]), 14, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	_note.name = "NoteLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.y = UI.fs(14) * 2.7
	_note.max_lines_visible = 3
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_child(_note)
	var gap := Control.new()
	gap.name = "SceneGap"
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	timeline = TimelineView.new()
	timeline.name = "Timeline"
	timeline.minute = minute
	timeline.marker_tapped.connect(_on_marker)
	col.add_child(timeline)
	# with every tool earned there are six controls: slimmer buttons, and Accuse keeps its word
	var many := bureau.has_tool("skip_back") and bureau.has_tool("slow")
	var bs := 48.0 if many else 52.0
	var controls := UI.hbox(5 if many else 6)
	controls.name = "Controls"
	col.add_child(controls)
	var rewind := UI.icon_button("retry", bs, "secondary")
	rewind.name = "RewindButton"
	rewind.pressed.connect(_on_rewind)
	controls.add_child(rewind)
	if bureau.has_tool("skip_back"):
		var back10 := UI.icon_button("undo", bs, "secondary")
		back10.name = "BackTenButton"
		back10.pressed.connect(func() -> void:
			minute.skip_back(float(GameData.db()["tuning"]["rewind_seconds"]))
			say("Ten seconds back. Everything is as it was then."))
		controls.add_child(back10)
	_play_button = UI.icon_button("play", bs, "primary")
	_play_button.name = "PlayButton"
	_play_button.pressed.connect(_on_play)
	controls.add_child(_play_button)
	if bureau.has_tool("slow"):
		_slow_button = UI.icon_button("clock", bs, "secondary")
		_slow_button.name = "SlowButton"
		_slow_button.pressed.connect(func() -> void:
			slow = not slow
			_slow_button.set_kind("accent" if slow else "secondary")
			say("Slow motion %s." % ("on: half speed" if slow else "off")))
		controls.add_child(_slow_button)
	var clues := UI.icon_button("list", bs, "secondary")
	clues.name = "CluesButton"
	clues.pressed.connect(_open_clues)
	controls.add_child(clues)
	var accuse := UI.button("Accuse", "accent", "" if many else "flag")
	accuse.name = "AccuseButton"
	accuse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accuse.custom_minimum_size.y = 52
	accuse.pressed.connect(_open_accuse)
	controls.add_child(accuse)
	_coach = Coach.new()
	_coach.max_width = 260.0
	_coach.font_size = 16.0
	_coach.bubble_color = Pal.CHALK
	_coach.text_color = Pal.INK
	add_child(_coach)
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) and case_id == "c1" else "PLAYING")
	Audio.play_music("theme")
	_refresh()
	if fresh:
		_show_briefing.call_deferred()
	else:
		say("Back on the case: the minute is paused at %s, in the %s." % [_clock_text(), minute.zone_name(minute.zone())])


func _show_briefing() -> void:
	var m := CasePanels.briefing(minute)
	m.closed.connect(func(_r: String) -> void: say("Press play to start the minute."))
	App.push_modal(m)


func say(text: String) -> void:
	_note.text = text


func _clock_text() -> String:
	return "%d:%02d" % [int(minute.time()) / 60, int(minute.time()) % 60]


func _refresh() -> void:
	_clock_label.text = _clock_text()
	_hint_button.text = "Hint %d" % bureau.tokens()
	_play_button.set_icon("pause" if playing else "play")


# ---- every frame ---------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _leaving:
		return
	view.calm = App.reduced_motion()
	var top := timeline.get_global_rect().position.y
	var note := find_child("NoteCard", true, false) as Control
	var from := note.get_global_rect().end.y + 6.0 if note != null else 120.0
	view.area = Rect2(6.0, from, App.viewport_size().x - 12.0, maxf(160.0, top - from - 6.0))
	if autoplay and App.state == "PLAYING" and not bool(minute.s["solved"]):
		_autoplay(delta)
	if playing and not minute.over():
		var n := _clock.advance(delta * (0.5 if slow else 1.0))
		for i in n:
			minute.advance(SimClock.STEP)
			if minute.over():
				break
	for e in minute.events:
		_on_event(e)
	minute.events.clear()
	_refresh()
	_update_tutorial()
	_save_wait -= delta
	if _save_wait <= 0.0:
		_save_wait = 2.0
		Save.commit()


func _on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"seen":
			var ev := minute.event(str(e["id"]))
			view.bubble(str(ev["actor"]), str(ev["kind"]))
			say("%s %s" % ["0:%02d" % int(float(ev["t"])), str(ev["text"])])
			Audio.play("seen")
			App.haptic(10)
		"found":
			Audio.play("found")
			App.haptic(12)
		"walk":
			Audio.play("step")
		"arrived":
			say("In the %s." % minute.zone_name(int(e["zone"])))
		"minute_over":
			playing = false
			Audio.play("minute_over")
			say("The minute is over. Rewind and watch it again - you keep everything you've seen.")
		"rewind":
			Audio.play("rewind")
		"solved", "wrong":
			pass


# ---- touches --------------------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if _leaving or App.state == "PAUSED" or App.modal_count() > 0:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var p := (event as InputEventScreenTouch).position
		if not view.area.has_point(p):
			return
		_tap_scene(p)


func _tap_scene(p: Vector2) -> void:
	var obj := view.object_at(p)
	if not obj.is_empty():
		var r := minute.inspect(obj)
		say(str(r["text"]))
		if bool(r["ok"]) and not bool(r.get("new", false)):
			Audio.play("tap")
		return
	var z := view.zone_at(p)
	if z < 0 or (z == minute.zone() and not minute.walking()):
		return
	if minute.over():
		say("The minute is over. Rewind first, then walk.")
		Audio.play("nope")
		return
	minute.go(z)
	if not playing:
		_on_play()
	say("Walking to the %s..." % minute.zone_name(z))


func _on_play() -> void:
	if minute.over():
		minute.rewind()
	playing = not playing
	Audio.play("tap")
	if playing and _note.text.begins_with("Press play"):
		say("The minute is running. Tap a room to walk there.")


func _on_rewind() -> void:
	minute.rewind()
	playing = false
	_clock.reset()
	say("Back to 0:00. Everyone is where they started; you remember everything.")


func _on_marker(id: String) -> void:
	timeline.selected = id
	if not minute.event(id).is_empty():
		minute.revisit(id)
		playing = false
		say("%s  (Back to just before it - press play to watch again.)" % minute.clue_text(id))
	else:
		say(minute.clue_text(id))


func _on_hint() -> void:
	var h := bureau.hint(minute)
	if not bool(h["ok"]):
		say(str(h["text"]))
		Audio.play("nope")
		return
	Audio.play("hint")
	say(str(h["text"]))
	view.hint_zone = int(h["zone"])
	timeline.hint_t = float(h["t"])
	Save.commit()


func _open_clues() -> void:
	playing = false
	App.push_modal(CasePanels.clue_sheet(minute, bureau.has_tool("board")))


func _open_accuse() -> void:
	playing = false
	if minute.s["seen"].is_empty():
		say("You need to have seen something before you can accuse anyone.")
		Audio.play("nope")
		return
	var m := CasePanels.accusation(minute)
	m.closed.connect(func(result: String) -> void:
		if result == "accuse":
			var ch: Dictionary = m.get_meta("choice")
			accuse(str(ch["who"]), str(ch["evidence"]), str(ch["moment"])))
	App.push_modal(m)


func accuse(who: String, evidence_id: String, moment_id: String) -> void:
	var r := minute.accuse(who, evidence_id, moment_id)
	if not bool(r["ok"]):
		say(str(r["text"]))
		Audio.play("nope")
		return
	if bool(r["correct"]):
		_solved()
	else:
		Audio.play("wrong")
		App.haptic(30)
		say(str(r["text"]))
		Save.flush()


func _solved() -> void:
	if _closed:
		return
	_closed = true
	playing = false
	last_close = bureau.close_case(minute)
	bureau.events.clear()
	if App.state == "TUTORIAL":
		_finish_tutorial()
	Save.flush()
	Audio.play("solved")
	App.haptic(40)
	var m := CasePanels.solved(minute, last_close, bureau)
	m.closed.connect(func(result: String) -> void:
		var nxt := bureau.next_case()
		if result == "next" and not nxt.is_empty():
			_leaving = true
			App.go("case", {"case": nxt})
		else:
			leave_to("board"))
	App.push_modal(m)


# ---- the reference detective, for the screenshot and soak bots --------------------------------------
var _pilot_zone: int = 0


func _autoplay(_delta: float) -> void:
	if not playing:
		playing = true
	if minute.over():
		_pilot_zone = (_pilot_zone + 1) % 4
		minute.rewind()
		if minute.zone() != _pilot_zone:
			minute.go(_pilot_zone)
	for o in minute.def["objects"]:
		if int(o["zone"]) == minute.zone() and not minute.walking():
			var st := minute.object_state(str(o["id"]), minute.time())
			if not str(st["clue"]).is_empty() and not (minute.s["found"] as Array).has(str(st["clue"])):
				minute.inspect(str(o["id"]))


# ---- the guide ---------------------------------------------------------------------------------------
func _update_tutorial() -> void:
	if App.state != "TUTORIAL" or App.modal_count() > 0:
		_coach.hide_hint()
		return
	if not minute.s["seen"].is_empty():
		_finish_tutorial()
		return
	if not playing and minute.time() < 0.01:
		_coach.gap = 60.0
		_coach.show_hint("Press play to start the minute", _play_button.get_global_rect().get_center(), "tap", "above")
		return
	if minute.zone() == 0 and not minute.walking():
		var gal := view.zone_screen(1)
		_coach.gap = 40.0
		_coach.show_hint("You only see this room. Tap the Gallery to walk there", gal.get_center(), "tap", "below")
		return
	_coach.hide_hint()


func _finish_tutorial() -> void:
	_coach.hide_hint()
	if App.state != "TUTORIAL":
		return
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	Save.flush()


# ---- leaving -------------------------------------------------------------------------------------------
func leave_to(screen: String) -> void:
	if _leaving:
		return
	_leaving = true
	playing = false
	Save.flush()
	App.go(screen, {})


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		playing = false
		if Save != null and minute != null:
			Save.commit()
