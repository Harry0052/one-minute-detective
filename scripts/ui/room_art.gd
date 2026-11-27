class_name RoomArt
extends RefCounted
## Furniture for each kind of room, and a little picture for every
## inspectable object - simple shapes, miniature-diorama style.


static func furniture(ci: CanvasItem, r: Rect2, kind: String) -> void:
	var wood := Color("8C6A4F")
	var dark := Color("5B4636")
	match kind:
		"gallery":
			for i in 3:
				var fr := Rect2(r.position + Vector2(r.size.x * (0.12 + 0.3 * float(i)), 4.0), Vector2(r.size.x * 0.18, 8.0))
				Draw.rounded_rect(ci, fr, Color("C9A14A"), 2.0)
			Draw.rounded_rect(ci, Rect2(r.position + Vector2(8, r.size.y - 14), Vector2(r.size.x - 16, 6)), Color("B54E4E"), 3.0)
		"office":
			Draw.rounded_rect(ci, Rect2(r.position + r.size * Vector2(0.12, 0.55), r.size * Vector2(0.45, 0.25)), wood, 4.0)
			ci.draw_circle(r.position + r.size * Vector2(0.75, 0.25), r.size.x * 0.07, Color("4F7D57"))
		"store":
			for i in 3:
				Draw.rounded_rect(ci, Rect2(r.position + Vector2(r.size.x * 0.08 + float(i) * r.size.x * 0.12, r.size.y * 0.12), Vector2(r.size.x * 0.1, r.size.y * 0.14)), dark, 2.0)
		"kitchen":
			Draw.rounded_rect(ci, Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, r.size.y * 0.14)), Color("A9B4B8"), 3.0)
		"hall":
			Draw.rounded_rect(ci, Rect2(r.position + r.size * Vector2(0.2, 0.86), r.size * Vector2(0.6, 0.06)), Color("7A3B3B"), 2.0)
		"lounge":
			Draw.rounded_rect(ci, Rect2(r.position + r.size * Vector2(0.08, 0.18), r.size * Vector2(0.84, 0.12)), Color("6B5B8C"), 5.0)
		"yard":
			for i in 4:
				ci.draw_circle(r.position + r.size * Vector2(0.15 + 0.23 * float(i), 0.9), r.size.x * 0.05, Color("6E9A5A"))
		"stage":
			Draw.rounded_rect(ci, Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, r.size.y * 0.1)), Color("8E2F3A"), 3.0)
		"tower":
			ci.draw_circle(r.get_center(), r.size.x * 0.22, Color("D7D2C3"))
			Draw.ring(ci, r.get_center(), r.size.x * 0.22, dark, 2.0)


static func object(ci: CanvasItem, c: Vector2, s: float, id: String) -> void:
	match id:
		"case", "table", "shelf":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s, s * 0.6), Vector2(s * 2.0, s * 1.2)), Color("8C6A4F"), 3.0)
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.8, s * 0.45), Vector2(s * 1.6, s * 0.9)), Color(0.8, 0.9, 0.95, 0.7), 2.0)
		"drawer", "returns", "log", "ticket":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.9, s * 0.6), Vector2(s * 1.8, s * 1.2)), Color("A27B5C"), 3.0)
			ci.draw_line(c + Vector2(-s * 0.3, 0), c + Vector2(s * 0.3, 0), Color("3B2A1E"), 2.0)
		"coat", "bag":
			Draw.ellipse(ci, c, Vector2(s * 0.8, s), Color("4F5D73"), 16)
		"sacks":
			for i in 2:
				Draw.ellipse(ci, c + Vector2((float(i) - 0.5) * s, 0), Vector2(s * 0.6, s * 0.8), Color("E4D3B0"), 14)
		"oven":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s, s * 0.8), Vector2(s * 2.0, s * 1.6)), Color("6B6F73"), 3.0)
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.6, s * 0.3), Vector2(s * 1.2, s * 0.7)), Color("F0A050"), 2.0)
		"gears":
			Draw.ring(ci, c, s * 0.8, Color("8A8070"), s * 0.3)
			ci.draw_circle(c, s * 0.25, Color("8A8070"))
		"bench":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 1.1, s * 0.35), Vector2(s * 2.2, s * 0.7)), Color("8C6A4F"), 3.0)
		"fuse":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.6, s * 0.9), Vector2(s * 1.2, s * 1.8)), Color("6B6F73"), 3.0)
			ci.draw_line(c + Vector2(0, -s * 0.5), c + Vector2(0, s * 0.4), Color("F0C040"), 3.0)
		"phone":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.7, s * 0.9), Vector2(s * 1.4, s * 1.8)), Color("F0EADC"), 2.0)
			for i in 3:
				ci.draw_line(c + Vector2(-s * 0.45, -s * 0.4 + float(i) * s * 0.35), c + Vector2(s * 0.45, -s * 0.4 + float(i) * s * 0.35), Color("7A8696"), 1.5)
		"bin":
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.7, s * 0.8), Vector2(s * 1.4, s * 1.6)), Color("4B4B4B"), 4.0)
			Draw.glow(ci, c - Vector2(0, s * 0.6), s * 0.7, Color(1.0, 0.55, 0.2, 0.45), 8)
		_:
			Draw.rounded_rect(ci, Rect2(c - Vector2(s * 0.8, s * 0.8), Vector2(s * 1.6, s * 1.6)), Color("A27B5C"), 3.0)
