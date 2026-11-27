class_name Bureau
extends RefCounted
## The detective bureau between cases: cases solved (best stars kept), every
## case in progress exactly as it was left, hint tokens, and the tools earned.

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()
	events.clear()


func cases() -> Array:
	return db["cases"]["cases"]


func case_def(id: String) -> Dictionary:
	for c in cases():
		if str(c["id"]) == id:
			return c
	return {}


func index_of(id: String) -> int:
	for i in cases().size():
		if str(cases()[i]["id"]) == id:
			return i
	return -1


func is_solved(id: String) -> bool:
	return (s["solved"] as Dictionary).has(id)


func stars(id: String) -> int:
	return int((s["solved"] as Dictionary).get(id, 0))


func total_stars() -> int:
	var n := 0
	for k in s["solved"]:
		n += int(s["solved"][k])
	return n


func is_open(id: String) -> bool:
	var i := index_of(id)
	return i == 0 or (i > 0 and is_solved(str(cases()[i - 1]["id"])))


func next_case() -> String:
	for c in cases():
		if not is_solved(str(c["id"])) and is_open(str(c["id"])):
			return str(c["id"])
	return ""


func finished() -> bool:
	return next_case().is_empty()


func in_progress(id: String) -> bool:
	return (s["progress"] as Dictionary).has(id)


func open_case(id: String) -> Minute:
	var prog: Dictionary = s["progress"]
	if not prog.has(id):
		prog[id] = Minute.fresh_state(case_def(id))
	return Minute.new(db, case_def(id), prog[id])


func has_tool(tool_id: String) -> bool:
	for t in db["tuning"]["tools"]:
		if str(t["id"]) == tool_id:
			return is_solved(str(t["after"]))
	return false


func tokens() -> int:
	return int(s["tokens"])


## Spends a hint token on this case: where to be, and when, for the next thing needed.
func hint(m: Minute) -> Dictionary:
	if tokens() <= 0:
		return {"ok": false, "why": "tokens", "text": "No hint tokens left. Solving a case earns another."}
	if bool(m.s["solved"]):
		return {"ok": false, "why": "solved", "text": "This case is closed."}
	s["tokens"] = tokens() - 1
	m.s["hints"] = int(m.s["hints"]) + 1
	var h := m.hint_target()
	h["ok"] = true
	events.append({"type": "hint"})
	return h


## Closes a solved case, once: the stars (best kept), a hint token on the first solve, any new tool.
func close_case(m: Minute) -> Dictionary:
	var id := str(m.def["id"])
	var out := {"ok": false, "first": false, "stars": 0, "tools": []}
	if not bool(m.s["solved"]) or not in_progress(id):
		return out
	var tools_before: Array = []
	for t in db["tuning"]["tools"]:
		if has_tool(str(t["id"])):
			tools_before.append(str(t["id"]))
	out["ok"] = true
	out["first"] = not is_solved(id)
	out["stars"] = m.stars()
	s["solved"][id] = maxi(stars(id), m.stars())
	(s["progress"] as Dictionary).erase(id)
	if bool(out["first"]):
		s["tokens"] = tokens() + int(db["tuning"]["hint_tokens"]["per_case"])
	for t in db["tuning"]["tools"]:
		if has_tool(str(t["id"])) and not tools_before.has(str(t["id"])):
			(out["tools"] as Array).append(str(t["id"]))
	events.append({"type": "closed", "case": id})
	return out


func repair() -> void:
	var fresh := not (typeof(s.get("started")) == TYPE_BOOL and bool(s["started"]))
	s["started"] = true
	var ids: Array = []
	for c in cases():
		ids.append(str(c["id"]))
	var solved: Dictionary = s["solved"] if typeof(s.get("solved")) == TYPE_DICTIONARY else {}
	for k in solved.keys():
		if not ids.has(str(k)) or typeof(solved[k]) not in [TYPE_INT, TYPE_FLOAT]:
			solved.erase(k)
		else:
			var v := clampi(int(solved[k]), 1, 3)
			if typeof(solved[k]) != TYPE_INT or int(solved[k]) != v:
				solved[k] = v
	s["solved"] = solved
	var prog: Dictionary = s["progress"] if typeof(s.get("progress")) == TYPE_DICTIONARY else {}
	for k in prog.keys():
		if not ids.has(str(k)) or typeof(prog[k]) != TYPE_DICTIONARY:
			prog.erase(k)
			continue
		Minute.new(db, case_def(str(k)), prog[k])
		if bool(prog[k]["solved"]):
			prog.erase(k)
	s["progress"] = prog
	s["tokens"] = int(db["tuning"]["hint_tokens"]["start"]) if fresh else clampi(int(Minute._num(s.get("tokens"), 0.0)), 0, 99)
	for k in s.keys():
		if not ["started", "solved", "progress", "tokens"].has(k):
			s.erase(k)
