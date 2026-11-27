class_name Minute
extends RefCounted
## One case's minute. Everything the suspects do and every object's state is
## a pure function of the time, so rewinding to any moment restores exactly
## what was there (blueprint T01) and the same minute always plays out in the
## same order (T02). The detective is the only thing that changes: where they
## stand decides what they see. What has been seen and found is kept across
## rewinds and saved with the case (T05).

const WORLD := Vector2(100.0, 120.0)
const SPOTS := [Vector2(0.28, 0.32), Vector2(0.72, 0.32), Vector2(0.28, 0.72), Vector2(0.72, 0.72), Vector2(0.5, 0.52)]

var db: Dictionary
var def: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []

var _sorted: Array = []


func _init(p_db: Dictionary, case_def: Dictionary, state: Dictionary) -> void:
	db = p_db
	def = case_def
	s = state
	_sorted = (def["events"] as Array).duplicate()
	# the order things happen in is fixed: by time, then by the order they were written (T02)
	var idx := {}
	for i in _sorted.size():
		idx[str(_sorted[i]["id"])] = i
	_sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["t"]) < float(b["t"]) or (float(a["t"]) == float(b["t"]) and int(idx[str(a["id"])]) < int(idx[str(b["id"])])))
	repair()
	events.clear()


static func fresh_state(case_def: Dictionary) -> Dictionary:
	return {"id": str(case_def["id"]), "t": 0.0, "zone": int(case_def["start_zone"]), "to": -1, "walk_left": 0.0,
		"seen": [], "found": [], "wrong": 0, "hints": 0, "solved": false, "accused": []}


# ---- the place ------------------------------------------------------------------------------------
func minute() -> float:
	return float(db["tuning"]["minute"])


static func zone_rect(i: int) -> Rect2:
	return Rect2(Vector2(float(i % 2) * WORLD.x * 0.5, float(i / 2) * WORLD.y * 0.5), WORLD * 0.5)


static func spot_pos(zone: int, spot: int) -> Vector2:
	var r := zone_rect(zone)
	return r.position + r.size * (SPOTS[clampi(spot, 0, SPOTS.size() - 1)] as Vector2)


func zone_name(i: int) -> String:
	return str(def["zones"][i]["name"])


func suspect(id: String) -> Dictionary:
	for sp in def["suspects"]:
		if str(sp["id"]) == id:
			return sp
	return {}


func suspect_ids() -> Array:
	var out: Array = []
	for sp in def["suspects"]:
		out.append(str(sp["id"]))
	return out


func event(id: String) -> Dictionary:
	for e in def["events"]:
		if str(e["id"]) == id:
			return e
	return {}


func object_def(id: String) -> Dictionary:
	for o in def["objects"]:
		if str(o["id"]) == id:
			return o
	return {}


func sorted_events() -> Array:
	return _sorted


# ---- a moment in the minute: pure functions of the time ---------------------------------------------
## Where a suspect is at time t (between keyframes they walk in a straight line).
func actor_pos(id: String, t: float) -> Vector2:
	var path: Array = suspect(id)["path"]
	var prev: Array = path[0]
	for k in path:
		if float(k[0]) >= t:
			if float(k[0]) == float(prev[0]):
				return spot_pos(int(k[1]), int(k[2]))
			var f := (t - float(prev[0])) / (float(k[0]) - float(prev[0]))
			return spot_pos(int(prev[1]), int(prev[2])).lerp(spot_pos(int(k[1]), int(k[2])), clampf(f, 0.0, 1.0))
		prev = k
	return spot_pos(int(prev[1]), int(prev[2]))


func actor_zone(id: String, t: float) -> int:
	var p := actor_pos(id, t)
	for i in 4:
		if zone_rect(i).has_point(p):
			return i
	return -1


## What an object shows at time t: {"text", "clue"}.
func object_state(id: String, t: float) -> Dictionary:
	var out := {"text": "", "clue": ""}
	for st in object_def(id)["states"]:
		if float(st[0]) <= t:
			out = {"text": str(st[1]), "clue": str(st[2])}
	return out


# ---- the detective ---------------------------------------------------------------------------------------
func time() -> float:
	return float(s["t"])


func zone() -> int:
	return int(s["zone"])


func walking() -> bool:
	return int(s["to"]) >= 0


func over() -> bool:
	return time() >= minute() - 0.0001


## Walks to another room; on the way the detective sees nothing.
func go(to_zone: int) -> Dictionary:
	if to_zone < 0 or to_zone > 3:
		return _no("unknown", "There is no such room.")
	if to_zone == zone() and not walking():
		return _no("here", "You are already in the %s." % zone_name(to_zone))
	s["to"] = to_zone
	s["walk_left"] = float(db["tuning"]["walk"])
	events.append({"type": "walk", "to": to_zone})
	return {"ok": true}


## Moves time on by dt: the walk goes on, and every event in that stretch happens, in order (T03:
## nothing is ever skipped). An event is seen only if the detective is standing in its room then.
func advance(dt: float) -> void:
	if over() or dt <= 0.0:
		return
	var t0 := time()
	var t1 := minf(minute(), t0 + dt)
	var arrive_at := t0 + float(s["walk_left"]) if walking() else -1.0
	for e in _sorted:
		var et := float(e["t"])
		if et <= t0 or et > t1:
			continue
		# where is the detective at the moment of this event?
		var here := zone()
		var moving := walking()
		if moving and arrive_at <= et:
			here = int(s["to"])
			moving = false
		if not moving and here == int(e["zone"]):
			_see(str(e["id"]))
		events.append({"type": "event", "id": str(e["id"]), "seen": not moving and here == int(e["zone"])})
	if walking():
		s["walk_left"] = float(s["walk_left"]) - (t1 - t0)
		if float(s["walk_left"]) <= 0.0:
			s["zone"] = int(s["to"])
			s["to"] = -1
			s["walk_left"] = 0.0
			events.append({"type": "arrived", "zone": zone()})
	s["t"] = t1
	if over():
		events.append({"type": "minute_over"})


func _see(id: String) -> void:
	if not (s["seen"] as Array).has(id):
		(s["seen"] as Array).append(id)
		events.append({"type": "seen", "id": id})


## Back to the start of the minute. Everyone is back where they were; what you know, you keep (T01).
func rewind() -> void:
	s["t"] = 0.0
	s["to"] = -1
	s["walk_left"] = 0.0
	events.append({"type": "rewind"})


## Jumps back a few seconds (a tool). The world at the earlier time is exactly as it was.
func skip_back(secs: float) -> void:
	s["t"] = maxf(0.0, time() - secs)
	s["to"] = -1
	s["walk_left"] = 0.0
	events.append({"type": "rewind"})


## Returns to a moment already seen, standing where it was seen from.
func revisit(event_id: String) -> Dictionary:
	if not (s["seen"] as Array).has(event_id):
		return _no("unseen", "You haven't seen that moment yet.")
	var e := event(event_id)
	s["t"] = maxf(0.0, float(e["t"]) - 1.5)
	s["zone"] = int(e["zone"])
	s["to"] = -1
	s["walk_left"] = 0.0
	events.append({"type": "rewind"})
	return {"ok": true}


## Looks closely at an object in this room, at this moment. Time does not move while inspecting (T03).
func inspect(object_id: String) -> Dictionary:
	var o := object_def(object_id)
	if o.is_empty():
		return _no("unknown", "There is nothing like that here.")
	if walking():
		return _no("walking", "Stop walking first.")
	if int(o["zone"]) != zone():
		return _no("away", "That's in the %s. Go there first." % zone_name(int(o["zone"])))
	var st := object_state(object_id, time())
	var clue := str(st["clue"])
	var new := false
	if not clue.is_empty() and not (s["found"] as Array).has(clue):
		(s["found"] as Array).append(clue)
		new = true
		events.append({"type": "found", "clue": clue})
	return {"ok": true, "text": "%s: %s" % [str(o["name"]), str(st["text"])], "clue": clue, "new": new}


# ---- what is known ------------------------------------------------------------------------------------
## Everything usable as evidence: moments seen and things found.
func evidence() -> Array:
	return (s["seen"] as Array) + (s["found"] as Array)


func clue_text(id: String) -> String:
	var e := event(id)
	if not e.is_empty():
		return "%d:%02d - %s" % [int(float(e["t"])) / 60, int(float(e["t"])) % 60, str(e["text"])]
	return str(def["clues"].get(id, {}).get("text", id))


func clue_kind(id: String) -> String:
	var e := event(id)
	if not e.is_empty():
		return str(e["kind"])
	return str(def["clues"].get(id, {}).get("kind", "object"))


## Which suspect a clue points at (for the board's links).
func clue_suspect(id: String) -> String:
	var e := event(id)
	if not e.is_empty():
		return str(e["actor"])
	var sol: Dictionary = def["solution"]
	return str(sol["culprit"]) if (sol["evidence"] as Array).has(id) else ""


# ---- the accusation -------------------------------------------------------------------------------------
## Names a culprit, with one piece of evidence and the decisive moment. Only the exact solution solves the
## case (T04). A wrong one teaches, costs a star, and the investigation goes on with everything kept.
func accuse(culprit: String, evidence_id: String, moment_id: String) -> Dictionary:
	if bool(s["solved"]):
		return _no("solved", "This case is closed.")
	if suspect(culprit).is_empty():
		return _no("unknown", "Choose who did it.")
	if not evidence().has(evidence_id):
		return _no("evidence", "Choose a clue you have actually found.")
	if not (s["seen"] as Array).has(moment_id):
		return _no("moment", "Choose a moment you have actually seen.")
	var sol: Dictionary = def["solution"]
	var key := "%s|%s|%s" % [culprit, evidence_id, moment_id]
	if culprit == str(sol["culprit"]) and moment_id == str(sol["moment"]) and (sol["evidence"] as Array).has(evidence_id):
		s["solved"] = true
		events.append({"type": "solved"})
		return {"ok": true, "correct": true, "stars": stars()}
	if not (s["accused"] as Array).has(key):
		(s["accused"] as Array).append(key)
		s["wrong"] = int(s["wrong"]) + 1
	var text := ""
	if culprit != str(sol["culprit"]):
		text = str(def["wrong"].get(culprit, "That doesn't add up. Watch the minute again."))
	elif moment_id != str(sol["moment"]):
		text = "You have the right person - but that moment isn't the crime. Find the moment it happened."
	else:
		text = "Right person, right moment - but that clue doesn't prove it. Look for something that ties them to it."
	events.append({"type": "wrong"})
	return {"ok": true, "correct": false, "text": text}


func stars() -> int:
	var st: Dictionary = db["tuning"]["stars"]
	return clampi(int(st["best"]) - int(s["wrong"]) * int(st["per_wrong"]), int(st["lowest"]), int(st["best"]))


## Where to be, and when, for the next thing still needed. Never names the culprit.
func hint_target() -> Dictionary:
	var sol: Dictionary = def["solution"]
	var m := event(str(sol["moment"]))
	if not (s["seen"] as Array).has(str(sol["moment"])):
		return {"zone": int(m["zone"]), "t": float(m["t"]), "text": "Something important happens in the %s at about 0:%02d." % [zone_name(int(m["zone"])), int(float(m["t"]))]}
	for ev in sol["evidence"]:
		if evidence().has(str(ev)):
			return {"zone": -1, "t": -1.0, "text": "You have what you need. Who, which clue, and which moment?"}
	var first := str((sol["evidence"] as Array)[0])
	var e := event(first)
	if not e.is_empty():
		return {"zone": int(e["zone"]), "t": float(e["t"]), "text": "Listen in the %s at about 0:%02d." % [zone_name(int(e["zone"])), int(float(e["t"]))]}
	for o in def["objects"]:
		for st in o["states"]:
			if str(st[2]) == first:
				return {"zone": int(o["zone"]), "t": float(st[0]), "text": "Inspect the %s in the %s after 0:%02d." % [str(o["name"]).to_lower(), zone_name(int(o["zone"])), int(float(st[0]))]}
	return {"zone": -1, "t": -1.0, "text": "Watch the whole minute again."}


# ---- repair --------------------------------------------------------------------------------------------
func repair() -> void:
	s["id"] = str(def["id"])
	s["t"] = clampf(_num(s.get("t"), 0.0), 0.0, minute())
	s["zone"] = clampi(int(_num(s.get("zone"), float(def["start_zone"]))), 0, 3)
	s["to"] = clampi(int(_num(s.get("to"), -1.0)), -1, 3)
	s["walk_left"] = clampf(_num(s.get("walk_left"), 0.0), 0.0, float(db["tuning"]["walk"])) if int(s["to"]) >= 0 else 0.0
	var ev_ids: Array = []
	for e in def["events"]:
		ev_ids.append(str(e["id"]))
	s["seen"] = _clean(s.get("seen"), ev_ids)
	s["found"] = _clean(s.get("found"), (def["clues"] as Dictionary).keys())
	s["wrong"] = maxi(0, int(_num(s.get("wrong"), 0.0)))
	s["hints"] = maxi(0, int(_num(s.get("hints"), 0.0)))
	var acc: Array = s["accused"] if typeof(s.get("accused")) == TYPE_ARRAY else []
	for a in acc.duplicate():
		if typeof(a) != TYPE_STRING or acc.count(a) > 1:
			acc.erase(a)
	s["accused"] = acc
	s["solved"] = typeof(s.get("solved")) == TYPE_BOOL and bool(s["solved"]) and (s["seen"] as Array).has(str(def["solution"]["moment"]))
	for k in s.keys():
		if not ["id", "t", "zone", "to", "walk_left", "seen", "found", "wrong", "hints", "solved", "accused"].has(k):
			s.erase(k)


static func _clean(v: Variant, known: Array) -> Array:
	var out: Array = v if typeof(v) == TYPE_ARRAY else []
	var seen := {}
	for item in out.duplicate():
		if typeof(item) != TYPE_STRING or not known.has(str(item)) or seen.has(str(item)):
			out.erase(item)
		else:
			seen[str(item)] = true
	return out


static func _num(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v) if is_finite(float(v)) else fallback
	return fallback


func _no(why: String, text: String) -> Dictionary:
	return {"ok": false, "why": why, "text": text}
