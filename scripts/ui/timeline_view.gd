class_name TimelineView
extends Control
## The minute as a strip: one track per suspect (marked with their shape and
## colour), each moment seen placed on it as a marker with its kind's icon,
## a track for things found, and the playhead. Tap a marker to read it and
## jump back to it.

signal marker_tapped(id: String)

const ROW := 26.0
const LEFT := 40.0

var minute: Minute
var selected: String = ""
var hint_t: float = -1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 4.0 * ROW + 22.0)


func _process(_delta: float) -> void:
	queue_redraw()


func x_of(t: float) -> float:
	return LEFT + (size.x - LEFT - 12.0) * clampf(t / minute.minute(), 0.0, 1.0)


func row_y(i: int) -> float:
	return 8.0 + ROW * (float(i) + 0.5)


func markers() -> Array:
	var out: Array = []
	if minute == null:
		return out
	var ids := minute.suspect_ids()
	for id in minute.s["seen"]:
		var e := minute.event(str(id))
		out.append({"id": str(id), "kind": str(e["kind"]), "pos": Vector2(x_of(float(e["t"])), row_y(ids.find(str(e["actor"]))))})
	for id in minute.s["found"]:
		var at := 0.0
		for o in minute.def["objects"]:
			for st in o["states"]:
				if str(st[2]) == str(id):
					at = float(st[0])
		out.append({"id": str(id), "kind": "object", "pos": Vector2(x_of(at), row_y(ids.size()))})
	return out


func marker_at(p: Vector2) -> String:
	var best := ""
	var best_d := 24.0
	for m in markers():
		var d := p.distance_to(m["pos"])
		if d < best_d:
			best_d = d
			best = str(m["id"])
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var id := marker_at((event as InputEventScreenTouch).position)
		if not id.is_empty():
			marker_tapped.emit(id)
			accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var id := marker_at((event as InputEventMouseButton).position)
		if not id.is_empty():
			marker_tapped.emit(id)
			accept_event()


func _draw() -> void:
	if minute == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	Draw.rounded_rect(self, r, Pal.SLATE_DEEP, 12.0)
	var ids := minute.suspect_ids()
	# tracks
	for i in ids.size() + 1:
		var y := row_y(i)
		draw_line(Vector2(LEFT, y), Vector2(size.x - 12.0, y), Draw.alpha(Pal.CHALK, 0.15), 2.0)
		if i < ids.size():
			var sp := minute.suspect(str(ids[i]))
			Pawn.shape(self, Vector2(20.0, y), 8.0, str(sp["shape"]), Color(str(sp["color"])))
		else:
			ClueIcon.badge(self, Vector2(20.0, y), 9.0, "object")
	# ten-second ticks
	for k in 7:
		var x := x_of(float(k) * 10.0)
		draw_line(Vector2(x, 4.0), Vector2(x, size.y - 14.0), Draw.alpha(Pal.CHALK, 0.08), 1.0)
		if UI.font != null:
			Draw.text(self, UI.font, Vector2(x, size.y - 7.0), "0:%02d" % (k * 10), UI.fs(12), Pal.CHALK_DEEP)
	if hint_t >= 0.0:
		var hx := x_of(hint_t)
		Draw.dashed_line(self, Vector2(hx, 4.0), Vector2(hx, size.y - 16.0), Pal.BRASS, 2.0, 4.0, 3.0)
	for m in markers():
		var p: Vector2 = m["pos"]
		if str(m["id"]) == selected:
			Draw.ring(self, p, 13.0, Pal.CHALK, 2.5)
		ClueIcon.badge(self, p, 10.0, str(m["kind"]))
	# the playhead
	var px := x_of(minute.time())
	draw_line(Vector2(px, 2.0), Vector2(px, size.y - 14.0), Pal.BRASS, 3.0)
	Draw.triangle(self, Vector2(px - 6, 2), Vector2(px + 6, 2), Vector2(px, 10), Pal.BRASS)
