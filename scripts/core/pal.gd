class_name Pal
extends RefCounted
## One-Minute Detective palette. The four blueprint tokens are SLATE (blue-
## gray), BRASS, CHALK (white) and HIGHLIGHT; everything else is derived. Every
## suspect has a shape as well as a colour, and every kind of clue an icon
## (blueprint T06).

const SLATE := Color("253244")
const BRASS := Color("EAA961")
const CHALK := Color("E3E7E6")
const HIGHLIGHT := Color("D76B72")

const SLATE_DEEP := Color("18212E")
const SLATE_SOFT := Color("33445A")
const SLATE_PALE := Color("4B6079")
const BRASS_DEEP := Color("C98A44")
const CHALK_DEEP := Color("C9CFCD")
const INK := Color("16202C")          # text on chalk
const INK_SOFT := Color("4A5868")
const FLOOR := Color("D9CBB2")
const FLOOR_DARK := Color("BFAE92")
const WALL := Color("3A4A5E")
const MINT := Color("6FB58A")
const SKY := Color("8FB3D9")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": SLATE,
		"surface": CHALK,
		"surface_alt": CHALK_DEEP,
		"primary": BRASS,
		"on_primary": INK,
		"accent": SLATE_PALE,
		"on_accent": WHITE,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": HIGHLIGHT,
		"success": MINT,
		"outline": Color(0, 0, 0, 0.14),
	}
