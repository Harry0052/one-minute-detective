extends TestCase
## The minute's rules: the blueprint tests that live in the rules (T01-T05;
## T05's resume is also walked through the real screens in test_flow.gd, and
## T06 is checked on every screen the play-test bot sees) and the cases
## themselves - each one solvable, fair, and teaching when guessed wrong.


func _db() -> Dictionary:
	return GameData.db()


func _bureau() -> Bureau:
	return Bureau.new(_db(), (Progress.DEFAULTS["bureau"] as Dictionary).duplicate(true))


func _minute(id: String) -> Minute:
	var b := _bureau()
	return Minute.new(_db(), b.case_def(id), Minute.fresh_state(b.case_def(id)))


func _ids() -> Array:
	var out: Array = []
	for c in _db()["cases"]["cases"]:
		out.append(str(c["id"]))
	return out


## Everything in the world at time t: where each suspect is and what each object shows.
func _world(m: Minute, t: float) -> Dictionary:
	var w := {}
	for id in m.suspect_ids():
		w[id] = m.actor_pos(str(id), t)
	for o in m.def["objects"]:
		w[str(o["id"])] = m.object_state(str(o["id"]), t)
	return w


func _event_order(m: Minute) -> Array:
	var out: Array = []
	for e in m.events:
		if str(e["type"]) == "event":
			out.append(str(e["id"]))
	return out


# ---- the content ----------------------------------------------------------------------------------------
func test_the_content_matches_the_blueprint() -> void:
	var cases: Array = _db()["cases"]["cases"]
	eq(cases.size(), 6, "six cases")
	eq((_db()["tuning"]["tools"] as Array).size(), 3, "three tools earned along the way")
	near(float(_db()["tuning"]["minute"]), 60.0, 0.001, "the minute is a minute")
	for c in cases:
		var id := str(c["id"])
		eq((c["zones"] as Array).size(), 4, "%s: four rooms" % id)
		eq((c["suspects"] as Array).size(), 3, "%s: three suspects" % id)
		var shapes := {}
		var colours := {}
		for sp in c["suspects"]:
			shapes[str(sp["shape"])] = true
			colours[str(sp["color"])] = true
		eq(shapes.size(), 3, "%s: every suspect has their own shape, not only a colour (T06)" % id)
		eq(colours.size(), 3, "%s: and their own colour" % id)
		ok(not str(c["intro"]).is_empty() and not str(c["reveal"]).is_empty(), "%s: a briefing and a reveal" % id)


func test_every_case_is_well_made() -> void:
	var kinds: Dictionary = _db()["tuning"]["kinds"]
	for id in _ids():
		var m := _minute(str(id))
		var sol: Dictionary = m.def["solution"]
		ok(not m.suspect(str(sol["culprit"])).is_empty(), "%s: the culprit is a suspect" % id)
		ok(not m.event(str(sol["moment"])).is_empty(), "%s: the decisive moment is an event" % id)
		eq(str(m.event(str(sol["moment"]))["actor"]), str(sol["culprit"]), "%s: the culprit acts in the decisive moment" % id)
		ge((sol["evidence"] as Array).size(), 1, "%s: at least one clue proves it" % id)
		for e in m.def["events"]:
			ok(int(e["zone"]) >= 0 and int(e["zone"]) <= 3, "%s/%s: happens in a room" % [id, str(e["id"])])
			ok(float(e["t"]) > 0.0 and float(e["t"]) < m.minute(), "%s/%s: happens inside the minute" % [id, str(e["id"])])
			ok(kinds.has(str(e["kind"])), "%s/%s: a known kind with an icon" % [id, str(e["id"])])
			ok(not m.suspect(str(e["actor"])).is_empty(), "%s/%s: done by a suspect" % [id, str(e["id"])])
		# every clue can be found on some object at some time
		for k in (m.def["clues"] as Dictionary).keys():
			var where := false
			for o in m.def["objects"]:
				for st in o["states"]:
					if str(st[2]) == str(k):
						where = true
			ok(where, "%s: clue %s can be found" % [id, str(k)])
			ok(kinds.has(m.clue_kind(str(k))), "%s: clue %s has a known kind" % [id, str(k)])
		# a lesson for every wrong suspect
		for sp in m.suspect_ids():
			if str(sp) != str(sol["culprit"]):
				ok((m.def["wrong"] as Dictionary).has(str(sp)), "%s: a lesson for accusing %s" % [id, str(sp)])
		var r := Investigator.solve(m)
		ok(bool(r.get("correct", false)), "%s: the reference detective solves it" % id)


func test_one_room_is_never_enough() -> void:
	# a case is a puzzle about where to be when: standing still in one room for the whole minute,
	# inspecting everything there, never finds both the moment and a clue that proves it.
	for id in _ids():
		for z in 4:
			var m := _minute(str(id))
			if m.zone() != z:
				m.go(z)
			while not m.over():
				m.advance(0.5)
				if not m.walking():
					for o in m.def["objects"]:
						if int(o["zone"]) == z:
							m.inspect(str(o["id"]))
			var sol: Dictionary = m.def["solution"]
			var has_moment := (m.s["seen"] as Array).has(str(sol["moment"]))
			var has_proof := false
			for ev in sol["evidence"]:
				if m.evidence().has(str(ev)):
					has_proof = true
			ok(not (has_moment and has_proof), "%s: the %s alone does not solve it" % [id, m.zone_name(z)])


# ---- T01 ---------------------------------------------------------------------------------------------------
func test_t01_rewinding_restores_the_world_exactly() -> void:
	for id in _ids():
		var m := _minute(str(id))
		var first: Array = []
		var t := 0.0
		while t < m.minute():
			first.append(_world(m, m.time()))
			m.advance(2.5)
			t += 2.5
			if int(t) % 15 == 0:
				m.go((m.zone() + 1) % 4)
		var seen_before: Array = (m.s["seen"] as Array).duplicate()
		m.rewind()
		eq(m.time(), 0.0, "%s: back to the start" % id)
		no(m.walking(), "%s: standing still after a rewind" % id)
		eq(m.s["seen"], seen_before, "%s: what was seen is kept" % id)
		var same := true
		var i := 0
		while not m.over():
			if _world(m, m.time()) != first[i]:
				same = false
			m.advance(2.5)
			i += 1
		ok(same, "%s: every suspect and object is exactly where it was, second by second" % id)
		# skipping back and revisiting land on the same world too
		m.skip_back(10.0)
		eq(_world(m, m.time()), _world(_minute(str(id)), 50.0), "%s: ten seconds back is the world at 0:50" % id)
		if not seen_before.is_empty():
			var e := m.event(str(seen_before[0]))
			ok(bool(m.revisit(str(seen_before[0]))["ok"]), "%s: a seen moment can be revisited" % id)
			eq(m.zone(), int(e["zone"]), "%s: standing where it was seen from" % id)
			lt(m.time(), float(e["t"]), "%s: just before it happens" % id)
		no(bool(m.revisit("nope")["ok"]), "%s: an unseen moment can't be revisited" % id)


# ---- T02 ---------------------------------------------------------------------------------------------------
func test_t02_the_minute_plays_in_the_same_order_at_any_speed() -> void:
	for id in _ids():
		var orders: Array = []
		for step in [1.0 / 60.0, 1.0 / 30.0, 0.25, 1.0, 7.0, 60.0]:
			var m := _minute(str(id))
			m.events.clear()
			while not m.over():
				m.advance(float(step))
			orders.append(_event_order(m))
		var want: Array = []
		for e in _minute(str(id)).sorted_events():
			want.append(str(e["id"]))
		var all_same := true
		for o in orders:
			if o != want:
				all_same = false
		ok(all_same, "%s: every step size sees the events in the same, time order" % id)
		# events sharing a second keep the order they were written in
		var sorted := _minute(str(id)).sorted_events()
		for k in range(1, sorted.size()):
			le(float(sorted[k - 1]["t"]), float(sorted[k]["t"]), "%s: sorted by time" % id)


# ---- T03 ---------------------------------------------------------------------------------------------------
func test_t03_inspecting_stops_time_and_nothing_is_ever_skipped() -> void:
	for id in _ids():
		var m := _minute(str(id))
		var o: Dictionary = m.def["objects"][0]
		if m.zone() != int(o["zone"]):
			m.go(int(o["zone"]))
		m.advance(5.0)
		var t := m.time()
		for k in 20:
			m.inspect(str(o["id"]))
		eq(m.time(), t, "%s: twenty inspections and the clock hasn't moved" % id)
		# whatever the frame times, each event happens exactly once per pass through the minute
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(id))
		var m2 := _minute(str(id))
		m2.events.clear()
		while not m2.over():
			m2.advance(rng.randf_range(0.001, 3.0))
		var counts := {}
		for e in _event_order(m2):
			counts[e] = int(counts.get(e, 0)) + 1
		eq(counts.size(), (m2.def["events"] as Array).size(), "%s: every event happens" % id)
		var once := true
		for k in counts:
			if int(counts[k]) != 1:
				once = false
		ok(once, "%s: and each exactly once" % id)
		# nothing is seen while walking between rooms
		var m3 := _minute(str(id))
		var e: Dictionary = m3.sorted_events()[0]
		m3.advance(maxf(0.0, float(e["t"]) - 0.5))
		var other := (int(e["zone"]) + 1) % 4
		if m3.zone() == other:
			other = (other + 1) % 4
		m3.go(int(e["zone"]) if m3.zone() != int(e["zone"]) else other)
		m3.advance(1.0)
		no((m3.s["seen"] as Array).has(str(e["id"])), "%s: the first event is missed mid-walk" % id)
		no(bool(m3.inspect(str(o["id"]))["ok"]) and m3.walking(), "%s: no inspecting while walking" % id)


# ---- T04 ---------------------------------------------------------------------------------------------------
func test_t04_only_the_exact_solution_solves() -> void:
	for id in _ids():
		var m := _minute(str(id))
		Investigator.investigate(m)
		var sol: Dictionary = m.def["solution"]
		var base: Dictionary = m.s.duplicate(true)
		var right := 0
		var tried := 0
		for who in m.suspect_ids():
			for ev in m.evidence():
				for mo in m.s["seen"]:
					var trial := Minute.new(_db(), m.def, base.duplicate(true))
					var r := trial.accuse(str(who), str(ev), str(mo))
					tried += 1
					var exact := str(who) == str(sol["culprit"]) and str(mo) == str(sol["moment"]) and (sol["evidence"] as Array).has(str(ev))
					if bool(r["correct"]):
						right += 1
					eq(bool(r["correct"]), exact, "%s: %s / %s / %s" % [id, who, ev, mo])
					if not bool(r["correct"]):
						ok(not str(r["text"]).is_empty(), "%s: a wrong accusation teaches something" % id)
						no(bool(trial.s["solved"]), "%s: and the case stays open" % id)
		eq(right, (sol["evidence"] as Array).size(), "%s: exactly the solution's combinations solve (of %d tried)" % [id, tried])
		# accusing with something you haven't got is refused, and costs nothing
		var fresh := _minute(str(id))
		var r2 := fresh.accuse(str(sol["culprit"]), str(sol["evidence"][0]), str(sol["moment"]))
		no(bool(r2["ok"]), "%s: can't accuse with what you haven't found" % id)
		eq(int(fresh.s["wrong"]), 0, "%s: a refused accusation costs nothing" % id)


func test_wrong_accusations_cost_stars_once_each() -> void:
	var m := _minute("c1")
	Investigator.investigate(m)
	var sol: Dictionary = m.def["solution"]
	var wrong_who := ""
	for who in m.suspect_ids():
		if str(who) != str(sol["culprit"]):
			wrong_who = str(who)
	var ev := str(sol["evidence"][0])
	m.accuse(wrong_who, ev, str(sol["moment"]))
	m.accuse(wrong_who, ev, str(sol["moment"]))
	eq(int(m.s["wrong"]), 1, "the same wrong accusation twice costs once")
	eq(m.stars(), 2, "one star lost")
	for who in m.suspect_ids():
		for mo in m.s["seen"]:
			if str(mo) != str(sol["moment"]):
				m.accuse(str(who), ev, str(mo))
	eq(m.stars(), 1, "never below one star")
	ok(bool(m.accuse(str(sol["culprit"]), ev, str(sol["moment"]))["correct"]), "still solvable after many mistakes")
	no(bool(m.accuse(str(sol["culprit"]), ev, str(sol["moment"]))["ok"]), "a closed case takes no more accusations")


# ---- T05 ---------------------------------------------------------------------------------------------------
func test_t05_a_case_left_mid_minute_comes_back_exactly() -> void:
	var data: Dictionary = Progress.DEFAULTS.duplicate(true)
	var b := Bureau.new(_db(), data["bureau"])
	var m := b.open_case("c2")
	m.go(2)
	m.advance(23.4)
	var o: Dictionary = m.def["objects"][0]
	m.go(int(o["zone"]))
	m.advance(3.0)
	m.inspect(str(o["id"]))
	var before: Dictionary = m.s.duplicate(true)
	# through the same text the save file holds
	var back: Variant = JSON.parse_string(JSON.stringify(data))
	var b2 := Bureau.new(_db(), back["bureau"])
	ok(b2.in_progress("c2"), "the case is still in progress")
	var m2 := b2.open_case("c2")
	near(m2.time(), float(before["t"]), 0.0001, "same moment of the minute")
	eq(m2.zone(), int(before["zone"]), "same room")
	eq(m2.s["seen"], before["seen"], "same moments seen")
	eq(m2.s["found"], before["found"], "same things found")
	eq(int(m2.s["wrong"]), int(before["wrong"]), "same mistakes")
	# and it plays on identically
	m.events.clear()
	m2.events.clear()
	while not m.over():
		m.advance(0.5)
		m2.advance(0.5)
	eq(_event_order(m2), _event_order(m), "the rest of the minute plays the same")
	eq(m2.s["seen"], m.s["seen"], "and the same is seen")


# ---- the bureau ------------------------------------------------------------------------------------------
func test_cases_open_in_order_and_pay_once() -> void:
	var b := _bureau()
	eq(b.tokens(), 2, "two hint tokens to start")
	eq(b.next_case(), "c1", "the first case first")
	no(b.is_open("c2"), "the second case waits")
	no(b.has_tool("slow"), "no tools yet")
	var m := b.open_case("c1")
	Investigator.solve(m)
	var r := b.close_case(m)
	ok(bool(r["ok"]) and bool(r["first"]), "closed for the first time")
	eq(int(r["stars"]), 3, "three stars at the first accusation")
	eq(r["tools"], ["slow"], "slow motion earned")
	eq(b.tokens(), 3, "a token for the solve")
	no(bool(b.close_case(m)["ok"]), "can't close it twice")
	eq(b.tokens(), 3, "nor be paid twice")
	ok(b.is_open("c2"), "the next case opens")
	# replaying keeps the best stars and pays no token
	var again := b.open_case("c1")
	Investigator.investigate(again)
	var sol: Dictionary = again.def["solution"]
	for who in again.suspect_ids():
		if str(who) != str(sol["culprit"]):
			again.accuse(str(who), str(sol["evidence"][0]), str(sol["moment"]))
	again.accuse(str(sol["culprit"]), str(sol["evidence"][0]), str(sol["moment"]))
	var r2 := b.close_case(again)
	no(bool(r2["first"]), "a replay")
	eq(b.stars("c1"), 3, "the best stars are kept")
	eq(b.tokens(), 3, "no token for a replay")
	for id in _ids():
		if not b.is_solved(str(id)):
			var mm := b.open_case(str(id))
			Investigator.solve(mm)
			b.close_case(mm)
	ok(b.finished(), "every case closes")
	ok(b.has_tool("slow") and b.has_tool("skip_back") and b.has_tool("board"), "every tool earned")
	eq(b.total_stars(), 18, "full marks for the reference detective")


func test_hints_point_without_naming_the_culprit() -> void:
	for id in _ids():
		var b := _bureau()
		var m := b.open_case(str(id))
		var culprit := m.suspect(str(m.def["solution"]["culprit"]))
		var h := b.hint(m)
		ok(bool(h["ok"]), "%s: a hint" % id)
		eq(b.tokens(), 1, "%s: costs a token" % id)
		ge(int(h["zone"]), 0, "%s: points at a room" % id)
		no(str(h["text"]).contains(str(culprit["name"])), "%s: never names the culprit" % id)
		# following the hint gets you the moment
		if m.zone() != int(h["zone"]):
			m.go(int(h["zone"]))
		while not m.over():
			m.advance(0.25)
		ok((m.s["seen"] as Array).has(str(m.def["solution"]["moment"])), "%s: watching where the hint points shows the moment" % id)
		var h2 := b.hint(m)
		no(str(h2["text"]).contains(str(culprit["name"])), "%s: the second hint doesn't name them either" % id)
		var h3 := b.hint(m)
		no(bool(h3["ok"]), "%s: no tokens, no hint" % id)


# ---- repair and random play -----------------------------------------------------------------------------
func test_a_damaged_save_is_repaired() -> void:
	var bad := {"started": true, "solved": {"c1": 9, "zz": 3, "c2": "x"}, "tokens": -4, "junk": 1,
		"progress": {"c3": {"t": "noon", "zone": 9, "to": 7, "walk_left": 99.0, "seen": ["e1", "e1", "ghost", 4], "found": ["k_pin", "k_nope"], "wrong": -2, "accused": [1, "a|b|c", "a|b|c"], "solved": true, "extra": 1},
			"c4": "broken", "nope": {}}}
	var b := Bureau.new(_db(), bad)
	eq(b.s["solved"], {"c1": 3}, "unknown and broken solves dropped, stars clamped")
	eq(b.tokens(), 0, "tokens can't go negative")
	no(b.s.has("junk"), "unknown keys dropped")
	eq((b.s["progress"] as Dictionary).keys(), ["c3"], "only the real case in progress is kept")
	var m := b.open_case("c3")
	eq(m.time(), 0.0, "a nonsense time starts over")
	eq(m.zone(), 3, "the room is clamped")
	ok(m.walking(), "the walk is kept but within limits")
	le(float(m.s["walk_left"]), float(_db()["tuning"]["walk"]), "walk time within limits")
	eq(m.s["seen"], ["e1"], "seen moments: real ones, once, in order")
	eq(m.s["found"], ["k_pin"], "found clues: real ones")
	eq(int(m.s["wrong"]), 0, "mistakes can't go negative")
	eq(m.s["accused"], ["a|b|c"], "accusations deduplicated")
	no(bool(m.s["solved"]), "can't be solved without having seen the moment")
	no(m.s.has("extra"), "unknown case keys dropped")
	# a repaired save still plays
	m.go(0)
	while not m.over():
		m.advance(0.5)
	ok(m.over(), "the repaired case plays to the end")


func test_random_play_never_breaks_a_case() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1031
	for id in _ids():
		var b := _bureau()
		var m := b.open_case(str(id))
		var sol: Dictionary = m.def["solution"]
		for k in 2500:
			var r := rng.randi() % 10
			if r < 4:
				m.advance(rng.randf_range(0.01, 2.0))
			elif r == 4:
				m.go(rng.randi_range(-1, 4))
			elif r == 5:
				var objs: Array = m.def["objects"]
				m.inspect(str(objs[rng.randi() % objs.size()]["id"]))
			elif r == 6:
				if rng.randf() < 0.3:
					m.rewind()
				else:
					m.skip_back(10.0)
			elif r == 7 and not (m.s["seen"] as Array).is_empty():
				m.revisit(str(m.s["seen"][rng.randi() % (m.s["seen"] as Array).size()]))
			elif r == 8 and not m.evidence().is_empty() and not (m.s["seen"] as Array).is_empty():
				var ids := m.suspect_ids()
				var res := m.accuse(str(ids[rng.randi() % ids.size()]), str(m.evidence()[rng.randi() % m.evidence().size()]), str(m.s["seen"][rng.randi() % (m.s["seen"] as Array).size()]))
				if bool(res.get("correct", false)):
					break
			elif r == 9:
				b.hint(m)
			if m.time() < 0.0 or m.time() > m.minute() or m.zone() < 0 or m.zone() > 3:
				fail("%s: the state left its bounds at step %d" % [id, k])
				break
		var copy: Dictionary = m.s.duplicate(true)
		m.repair()
		eq(m.s, copy, "%s: random play leaves a state that repair doesn't need to touch" % id)
		if bool(m.s["solved"]):
			ok((m.s["seen"] as Array).has(str(sol["moment"])), "%s: only solved having seen the moment" % id)
