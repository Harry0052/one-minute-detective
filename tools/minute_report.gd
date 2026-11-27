extends SceneTree
## Content report: every case checked as a puzzle. For each: what each room
## shows across the minute; that no single room is enough (the player must
## move and rewind); that of every possible accusation only the solution
## solves; that the reference detective closes it with three stars; and that a
## player who only follows hints, watching from where they point, gets there.
##   godot --headless --path . --script res://tools/minute_report.gd
## Writes docs/minute_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var db := GameData.db()
	var ok := true
	_say("One-Minute Detective content report: each case as a puzzle.")
	_say("")
	var b := Bureau.new(db, (Progress.DEFAULTS["bureau"] as Dictionary).duplicate(true))
	for cd in b.cases():
		var id := str(cd["id"])
		var sol: Dictionary = cd["solution"]
		# room by room: what standing still for the whole minute gets you
		var rooms: PackedStringArray = []
		var one_room_enough := false
		for z in 4:
			var m := Minute.new(db, cd, Minute.fresh_state(cd))
			if m.zone() != z:
				m.go(z)
			while not m.over():
				m.advance(0.25)
				if not m.walking():
					for o in cd["objects"]:
						if int(o["zone"]) == z:
							m.inspect(str(o["id"]))
			rooms.append("%s %d" % [m.zone_name(z), m.evidence().size()])
			var proof := false
			for ev in sol["evidence"]:
				if m.evidence().has(str(ev)):
					proof = true
			if proof and (m.s["seen"] as Array).has(str(sol["moment"])):
				one_room_enough = true
		# every accusation the reference detective could make
		var ref := Minute.new(db, cd, Minute.fresh_state(cd))
		Investigator.investigate(ref)
		var tried := 0
		var right := 0
		var bad := 0
		for who in ref.suspect_ids():
			for ev in ref.evidence():
				for mo in ref.s["seen"]:
					var trial := Minute.new(db, cd, ref.s.duplicate(true))
					var r := trial.accuse(str(who), str(ev), str(mo))
					tried += 1
					var exact := str(who) == str(sol["culprit"]) and str(mo) == str(sol["moment"]) and (sol["evidence"] as Array).has(str(ev))
					if bool(r["correct"]):
						right += 1
					if bool(r["correct"]) != exact:
						bad += 1
		var solved := Investigator.solve(Minute.new(db, cd, Minute.fresh_state(cd)))
		# hints only: watch the whole minute from wherever the hint points, until there's nothing left to find
		var hb := Bureau.new(db, {"started": true, "solved": {}, "progress": {}, "tokens": 20})
		var hm := hb.open_case(id)
		var hints := 0
		var named := false
		for k in 6:
			var h := hb.hint(hm)
			hints += 1
			if str(h["text"]).contains(str(hm.suspect(str(sol["culprit"]))["name"])):
				named = true
			if int(h["zone"]) < 0:
				break
			hm.rewind()
			if hm.zone() != int(h["zone"]):
				hm.go(int(h["zone"]))
			while not hm.over():
				hm.advance(0.25)
				if not hm.walking() and hm.time() >= float(h["t"]):
					for o in cd["objects"]:
						if int(o["zone"]) == hm.zone():
							hm.inspect(str(o["id"]))
		var proof_ev := ""
		for ev in sol["evidence"]:
			if hm.evidence().has(str(ev)):
				proof_ev = str(ev)
		var hinted := not proof_ev.is_empty() and bool(hm.accuse(str(sol["culprit"]), proof_ev, str(sol["moment"])).get("correct", false))
		var good := not one_room_enough and bad == 0 and right == (sol["evidence"] as Array).size() and bool(solved.get("correct", false)) and int(solved.get("stars", 0)) == 3 and hinted and not named
		if not good:
			ok = false
		_say("  %-18s %s  %d events; per room: %s; one room enough: %s; accusations tried %d, solving %d (all exact: %s); reference: %d stars; hints only: %s in %d hints%s" % [
			str(cd["title"]), "OK  " if good else "FAIL", (cd["events"] as Array).size(), ", ".join(rooms), "YES" if one_room_enough else "no",
			tried, right, "yes" if bad == 0 else "NO", int(solved.get("stars", 0)), "solved" if hinted else "NOT solved", hints, "; a hint NAMED the culprit" if named else ""])
	_say("")
	_say("RESULT: %s" % ("every case is a fair puzzle: you must move and rewind, only the exact answer solves, hints alone get there" if ok else "a case needs work"))
	var f := FileAccess.open("res://docs/minute_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
