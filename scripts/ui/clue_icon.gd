class_name ClueIcon
extends RefCounted
## Each kind of clue has its own colour AND its own symbol (blueprint T06):
## an eye for something seen, a speech bubble for something heard, footsteps
## for a movement, a magnifier for something found.

const COLORS := {"action": Color("D76B72"), "talk": Color("EAA961"), "move": Color("8FB3D9"), "object": Color("6FB58A")}


static func color(kind: String) -> Color:
	return COLORS.get(kind, Pal.CHALK)


## The symbol alone, in `fg` (defaults to the kind's colour), centred on c, radius r.
static func draw(ci: CanvasItem, c: Vector2, r: float, kind: String, a: float = 1.0, fg: Variant = null) -> void:
	var col: Color = Draw.alpha(fg if fg is Color else color(kind), a)
	var lw := maxf(1.5, r * 0.22)
	match kind:
		"action":
			# an eye
			var pts := PackedVector2Array()
			for i in 13:
				var k := float(i) / 12.0
				pts.append(c + Vector2(lerpf(-r, r, k), -sin(k * PI) * r * 0.62))
			for i in 13:
				var k := float(i) / 12.0
				pts.append(c + Vector2(lerpf(r, -r, k), sin(k * PI) * r * 0.62))
			ci.draw_polyline(pts, col, lw, true)
			ci.draw_circle(c, r * 0.32, col)
		"talk":
			Draw.ellipse(ci, c - Vector2(0, r * 0.1), Vector2(r, r * 0.72), col, 18)
			Draw.triangle(ci, c + Vector2(-r * 0.4, r * 0.4), c + Vector2(-r * 0.05, r * 0.55), c + Vector2(-r * 0.7, r * 0.95), col)
			for i in 3:
				ci.draw_circle(c + Vector2((float(i) - 1.0) * r * 0.42, -r * 0.1), r * 0.12, Draw.alpha(Pal.WHITE, a))
		"move":
			for i in 2:
				var f := c + Vector2((float(i) - 0.5) * r * 0.9, (0.5 - float(i)) * r * 0.6)
				Draw.ellipse(ci, f, Vector2(r * 0.28, r * 0.42), col, 12)
				ci.draw_circle(f + Vector2(0, -r * 0.55), r * 0.14, col)
		_:
			Draw.ring(ci, c - Vector2(r * 0.15, r * 0.15), r * 0.55, col, lw)
			ci.draw_line(c + Vector2(r * 0.25, r * 0.25), c + Vector2(r * 0.85, r * 0.85), col, lw * 1.3)


## The badge: the symbol in white on a disc of the kind's colour.
static func badge(ci: CanvasItem, c: Vector2, r: float, kind: String, a: float = 1.0) -> void:
	ci.draw_circle(c, r, Draw.alpha(color(kind), a))
	draw(ci, c, r * 0.62, kind, a, Pal.SLATE_DEEP)
