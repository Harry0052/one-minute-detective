class_name Pawn
extends RefCounted
## The miniature figures: each suspect a pawn in their own colour AND shape
## (circle, square, triangle) with their initial, and the detective in a
## brass hat. Never colour alone (blueprint T06).


static func draw(ci: CanvasItem, p: Vector2, r: float, sp: Dictionary, ring: bool, t: float, calm: bool) -> void:
	var col := Color(str(sp["color"]))
	var bob := 0.0 if calm else sin(t * 3.0 + p.x * 0.05) * 1.2
	var c := p + Vector2(0, bob)
	Draw.ellipse(ci, p + Vector2(0, r * 0.95), Vector2(r * 0.9, r * 0.3), Color(0, 0, 0, 0.25), 16)
	if ring:
		Draw.ring(ci, c, r * 1.7, Pal.HIGHLIGHT, 3.0)
		Draw.glow(ci, c, r * 2.4, Draw.alpha(Pal.HIGHLIGHT, 0.3), 12)
	shape(ci, c, r, str(sp["shape"]), col)
	if UI.font_bold != null:
		Draw.text(ci, UI.font_bold, c + Vector2(0, 1), str(sp["name"]).replace("Ms ", "").replace("Mr ", "").replace("Miss ", "").replace("Prof. ", "").replace("Judge ", "").left(1), int(r * 1.1), Pal.WHITE)


## A filled shape outlined in white: the suspect's mark wherever they appear.
static func shape(ci: CanvasItem, c: Vector2, r: float, kind: String, col: Color) -> void:
	match kind:
		"square":
			Draw.rounded_rect(ci, Rect2(c - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), Pal.WHITE, r * 0.3)
			Draw.rounded_rect(ci, Rect2(c - Vector2(r, r) * 0.75, Vector2(r, r) * 1.5), col, r * 0.25)
		"triangle":
			Draw.regular_polygon(ci, c + Vector2(0, r * 0.15), r * 1.25, 3, Pal.WHITE)
			Draw.regular_polygon(ci, c + Vector2(0, r * 0.15), r * 1.0, 3, col)
		_:
			ci.draw_circle(c, r, Pal.WHITE)
			ci.draw_circle(c, r * 0.82, col)


static func detective(ci: CanvasItem, p: Vector2, r: float, t: float, walking: bool, calm: bool) -> void:
	var bob := 0.0 if calm or not walking else absf(sin(t * 10.0)) * 2.5
	var c := p - Vector2(0, bob)
	Draw.ellipse(ci, p + Vector2(0, r * 0.95), Vector2(r * 0.9, r * 0.3), Color(0, 0, 0, 0.25), 16)
	# a long coat and a brass hat
	Draw.regular_polygon(ci, c + Vector2(0, r * 0.3), r * 1.0, 3, Pal.SLATE_SOFT, -PI / 2.0)
	ci.draw_circle(c - Vector2(0, r * 0.3), r * 0.5, Color("E7C9A9"))
	Draw.ellipse(ci, c - Vector2(0, r * 0.65), Vector2(r * 0.85, r * 0.22), Pal.BRASS_DEEP, 14)
	Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.45, -r * 1.15), Vector2(r * 0.9, r * 0.5)), Pal.BRASS, r * 0.15)
	Draw.ring(ci, c, r * 1.45, Draw.alpha(Pal.BRASS, 0.7), 2.0)
