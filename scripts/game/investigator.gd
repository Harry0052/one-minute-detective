class_name Investigator
extends RefCounted
## The reference detective: spends one minute standing in each room, seeing
## everything that happens there and inspecting every object as the minute
## ends; then accuses with the case's solution. Used by the tests, the content
## report and the screenshot bot. It only does what a player could.


## Watches the whole minute from each room in turn (four loops), inspecting objects at the given moments.
static func investigate(m: Minute, step: float = 1.0 / 60.0) -> void:
	for z in 4:
		m.rewind()
		if m.zone() != z:
			m.go(z)
		var looks: Array = []
		for o in m.def["objects"]:
			if int(o["zone"]) == z:
				for st in o["states"]:
					looks.append(maxf(float(st[0]), float(m.db["tuning"]["walk"])) + 0.5)
		looks.sort()
		while not m.over():
			var before := m.time()
			m.advance(step)
			for t in looks:
				if before < float(t) and m.time() >= float(t) and not m.walking():
					for o in m.def["objects"]:
						if int(o["zone"]) == z:
							m.inspect(str(o["id"]))


static func solve(m: Minute) -> Dictionary:
	investigate(m)
	var sol: Dictionary = m.def["solution"]
	var ev := ""
	for e in sol["evidence"]:
		if m.evidence().has(str(e)):
			ev = str(e)
			break
	return m.accuse(str(sol["culprit"]), ev, str(sol["moment"]))
