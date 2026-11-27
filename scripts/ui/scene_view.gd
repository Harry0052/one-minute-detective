class_name SceneView
extends Control
## The diorama: four rooms seen from above, the detective in one of them.
## The room the detective stands in is lit, with everyone in it and its
## objects to inspect; the other rooms are dark, because the detective can
## only see where they are. Suspects are pawns with their own colour AND
## shape and an initial; seen events pop a bubble with their kind's icon.
## Answers "what is under this finger?" from the same positions it draws.

var minute: Minute
var area: Rect2 = Rect2(0, 0, 390, 470)
var show_all: bool = false        # the freeze-frame: every room lit
var spotlight: String = ""        # a suspect to ring (the freeze-frame)
var hint_zone: int = -1
var calm: bool = false
var fit_self: bool = false        # draw into its own rectangle (inside a panel) rather than a given area

var _t: float = 0.0
var _bubbles: Array[Dictionary] = []   # {"actor", "kind", "age"}


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if fit_self:
		area = Rect2(Vector2.ZERO, size)
	for b in _bubbles:
		b["age"] = float(b["age"]) + delta
	_bubbles = _bubbles.filter(func(b: Dictionary) -> bool: return float(b["age"]) < 3.0)
	queue_redraw()


func bubble(actor: String, kind: String) -> void:
	_bubbles.append({"actor": actor, "kind": kind, "age": 0.0})


# ---- scene units <-> screen ----------------------------------------------------------------------
func scale_factor() -> float:
	return minf(area.size.x / Minute.WORLD.x, area.size.y / Minute.WORLD.y)


func origin() -> Vector2:
	var s := scale_factor()
	return area.position + (area.size - Minute.WORLD * s) * 0.5


func to_screen(p: Vector2) -> Vector2:
	return origin() + p * scale_factor()


func zone_screen(i: int) -> Rect2:
	var r := Minute.zone_rect(i)
	return Rect2(to_screen(r.position), r.size * scale_factor()).grow(-3.0)


func zone_at(p: Vector2) -> int:
	for i in 4:
		if zone_screen(i).has_point(p):
			return i
	return -1


func object_at(p: Vector2) -> String:
	if minute == null:
		return ""
	for o in minute.def["objects"]:
		if int(o["zone"]) != minute.zone() or minute.walking():
			continue
		if p.distance_to(to_screen(Minute.spot_pos(int(o["zone"]), int(o["spot"])))) <= 30.0:
			return str(o["id"])
	return ""


func agent_screen() -> Vector2:
	var here := to_screen(Minute.spot_pos(minute.zone(), 4)) + Vector2(0, 22)
	if minute.walking():
		var there := to_screen(Minute.spot_pos(int(minute.s["to"]), 4)) + Vector2(0, 22)
		var k := 1.0 - float(minute.s["walk_left"]) / float(minute.db["tuning"]["walk"])
		return here.lerp(there, clampf(k, 0.0, 1.0))
	return here


func actor_screen(id: String) -> Vector2:
	return to_screen(minute.actor_pos(id, minute.time()))


# ---- drawing ----------------------------------------------------------------------------------------
func _draw() -> void:
	if minute == null:
		return
	var board := Rect2(to_screen(Vector2.ZERO), Minute.WORLD * scale_factor())
	Draw.shadow(self, board, 14.0, Vector2(0, 6), 10.0, 0.35)
	Draw.rounded_rect(self, board.grow(6.0), Pal.WALL, 14.0)
	for i in 4:
		_draw_room(i)
	# objects in the lit room
	for o in minute.def["objects"]:
		if _lit(int(o["zone"])):
			_draw_object(o)
	# suspects: only where the detective can see
	for sp in minute.def["suspects"]:
		var id := str(sp["id"])
		var z := minute.actor_zone(id, minute.time())
		if z >= 0 and _lit(z):
			Pawn.draw(self, actor_screen(id), 14.0, sp, id == spotlight, _t, calm)
	if not show_all:
		Pawn.detective(self, agent_screen(), 13.0, _t, minute.walking(), calm)
	for b in _bubbles:
		_draw_bubble(b)
	# the room names on top
	if UI.font_bold != null:
		for i in 4:
			var zr := zone_screen(i)
			var lit := _lit(i)
			Draw.text(self, UI.font_bold, Vector2(zr.get_center().x, zr.position.y + 13.0), minute.zone_name(i).to_upper(), UI.fs(12), Pal.INK if lit else Pal.CHALK_DEEP)


func _lit(i: int) -> bool:
	return show_all or (i == minute.zone() and not minute.walking())


func _draw_room(i: int) -> void:
	var r := zone_screen(i)
	var kind := str(minute.def["zones"][i]["kind"])
	Draw.rounded_rect(self, r, Pal.FLOOR, 6.0)
	# floor boards or tiles
	if kind in ["hall", "gallery", "stage", "yard"]:
		var tile := 14.0
		var y := r.position.y
		var row := 0
		while y < r.end.y:
			var x := r.position.x + (tile * 0.5 if row % 2 == 1 else 0.0)
			while x < r.end.x:
				var cell := Rect2(Vector2(x, y), Vector2(tile, tile)).intersection(r)
				if (int(x / tile) + row) % 2 == 0 and cell.size.x > 0.0:
					draw_rect(cell, Pal.FLOOR_DARK)
				x += tile
			y += tile
			row += 1
	else:
		var y := r.position.y + 10.0
		while y < r.end.y:
			draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y), Pal.FLOOR_DARK, 1.0)
			y += 10.0
	RoomArt.furniture(self, r, kind)
	if i == hint_zone:
		Draw.rounded_outline(self, r.grow(2.0), Draw.alpha(Pal.BRASS, 0.6 + (0.0 if calm else 0.4 * sin(_t * 5.0))), 7.0, 3.0)
	if not _lit(i):
		Draw.rounded_rect(self, r, Draw.alpha(Pal.SLATE_DEEP, 0.78), 6.0)
		# a door glyph: tap to walk here
		Draw.ring(self, r.get_center(), 16.0, Draw.alpha(Pal.CHALK, 0.35), 2.0)
		Draw.triangle(self, r.get_center() + Vector2(-5, -7), r.get_center() + Vector2(-5, 7), r.get_center() + Vector2(7, 0), Draw.alpha(Pal.CHALK, 0.5))
	if minute.walking() and int(minute.s["to"]) == i:
		Draw.rounded_outline(self, r, Draw.alpha(Pal.BRASS, 0.8), 6.0, 2.5)


func _draw_object(o: Dictionary) -> void:
	var p := to_screen(Minute.spot_pos(int(o["zone"]), int(o["spot"])))
	var st := minute.object_state(str(o["id"]), minute.time())
	RoomArt.object(self, p, 15.0, str(o["id"]))
	# a magnifier badge: this can be inspected (brighter while it holds a clue not yet found)
	var fresh := not str(st["clue"]).is_empty() and not (minute.s["found"] as Array).has(str(st["clue"]))
	var c := p + Vector2(13, -13)
	draw_circle(c, 9.0, Pal.BRASS if fresh else Pal.CHALK)
	Draw.ring(self, c + Vector2(-1.5, -1.5), 4.0, Pal.INK, 2.0)
	draw_line(c + Vector2(1.5, 1.5), c + Vector2(5, 5), Pal.INK, 2.0)
	if fresh and not calm:
		Draw.ring(self, p, 22.0 + 3.0 * sin(_t * 4.0), Draw.alpha(Pal.BRASS, 0.7), 2.0)


func _draw_bubble(b: Dictionary) -> void:
	var id := str(b["actor"])
	var z := minute.actor_zone(id, minute.time())
	if z < 0 or not _lit(z):
		return
	var p := actor_screen(id) + Vector2(0, -34.0 - float(b["age"]) * 4.0)
	var a := clampf(1.0 - (float(b["age"]) - 2.2) / 0.8, 0.0, 1.0)
	draw_circle(p, 15.0, Draw.alpha(Pal.CHALK, a))
	Draw.triangle(self, p + Vector2(-5, 12), p + Vector2(5, 12), p + Vector2(0, 20), Draw.alpha(Pal.CHALK, a))
	ClueIcon.draw(self, p, 9.0, str(b["kind"]), a)
