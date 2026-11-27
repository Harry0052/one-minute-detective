extends Bot
## Captures the store-listing screenshots at full device resolution.
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(1290, 2796)


func _minute() -> Minute:
	return App.current.get("minute")


func _view() -> SceneView:
	return App.current.get("view")


## Opens a case past its briefing, with the guide already done.
func _open(id: String) -> void:
	App.go("case", {"case": id})
	await wait_screen("case")
	await wait_for("BriefingModal")
	await tap_node("StartButton")
	await wait(0.4)


## Stands in a room and lets the minute run (really, frame by frame) up to time t, then pauses.
func _watch_until(zone: int, t: float) -> void:
	var m := _minute()
	m.rewind()
	if m.zone() != zone:
		m.go(zone)
	App.current.set("playing", true)
	await wait_until(func() -> bool: return m.time() >= t, 70.0)
	App.current.set("playing", false)


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_every_crime_takes_a_minute", SIZE)
	App.go("case", {"case": "c1"})
	await wait_screen("case")
	await wait_for("BriefingModal")
	await wait(0.8)
	await shot_hires("02_the_moonstone", SIZE)
	await tap_node("StartButton")
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	await wait(0.3)
	var m := _minute()
	# Mr Finch, camera out, the moment he is seen
	var e1 := m.event("e1")
	await _watch_until(int(e1["zone"]), float(e1["t"]) + 0.3)
	await wait(0.4)
	await shot_hires("03_watch_who_goes_where", SIZE)
	# the rest of the minute, room by room
	Investigator.investigate(m)
	m.rewind()
	await wait(0.2)
	var sol: Dictionary = m.def["solution"]
	var mo := m.event(str(sol["moment"]))
	await _watch_until(int(mo["zone"]), float(mo["t"]) + 0.4)
	App.current.call("_on_marker", str(sol["moment"]))
	await _watch_until(int(mo["zone"]), float(mo["t"]) + 0.4)
	App.current.call("say", m.clue_text(str(sol["moment"])))
	await wait(0.4)
	await shot_hires("04_rewind_and_watch_again", SIZE)
	App.current.call("_open_clues")
	await wait_for("ClueSheetModal")
	await wait(0.8)
	await shot_hires("05_every_clue_kept", SIZE)
	App.handle_back()
	await wait(0.5)
	await tap_node("AccuseButton")
	await wait_for("AccuseModal")
	await wait(0.4)
	for n in ["Suspect%sButton" % str(sol["culprit"]).to_pascal_case(), "Evidence%sButton" % str(sol["evidence"][0]).to_pascal_case()]:
		var c := find(n)
		if c != null:
			await tap(c.get_global_rect().get_center())
			await wait(0.15)
	await wait(0.4)
	await shot_hires("06_who_which_clue_when", SIZE)
	App.handle_back()
	await wait(0.4)
	App.current.call("accuse", str(sol["culprit"]), str(sol["evidence"][0]), str(sol["moment"]))
	await wait_for("SolvedModal")
	await wait(1.2)
	await shot_hires("07_case_closed", SIZE)
	# a later case, mid-minute, with the tools earned along the way
	for id in ["c2", "c3"]:
		var b := Progress.bureau(Save.data)
		var mm := b.open_case(id)
		Investigator.solve(mm)
		b.close_case(mm)
	Save.flush()
	await _open("c4")
	m = _minute()
	var e := m.event("e2")
	await _watch_until(int(e["zone"]), float(e["t"]) + 0.3)
	await wait(0.4)
	await shot_hires("08_lights_out", SIZE)
	App.go("board", {})
	await wait_screen("board")
	await wait(0.8)
	await shot_hires("09_the_case_board", SIZE)
