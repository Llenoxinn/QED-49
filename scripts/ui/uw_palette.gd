class_name UWPalette
extends RefCounted

# Studio & Monolith Tokens (DESIGN.md §2)
const STUDIO_PLASTER := Color("#E6E8EC")
const STUDIO_FLOOR := Color("#E1E4EA")
const INK_PRIMARY := Color("#111318")
const INK_TECHNICAL := Color("#525866")
const PAPER_WHITE := Color("#FFFFFF")

const SLAB_TOP := Color("#0F1219")
const SLAB_HOVER := Color("#1E2330")
const SLAB_SIDE := Color("#07090D")
const SLAB_RIM := Color("#252B3B")
const ICON_CHALK := Color("#F8FAFC")

# University War Reference Cube Face Colors
const FACE_ROCK := Color("#7CCF35")
const FACE_PAPER := Color("#F4B41A")
const FACE_SCISSORS := Color("#E53935")

# Fleet & State Accents
const FLEET_CRIMSON := Color("#D91E41")
const FLEET_CRIMSON_DARK := Color("#9F1239")
const FLEET_COBALT := Color("#2563EB")
const FLEET_COBALT_DARK := Color("#1E40AF")

const CHALLENGE_GOLD := Color("#F59E0B")
const CHALLENGE_GOLD_DIM := Color("#92400E")
const LEGAL_MINT := Color("#10B981")
const LEGAL_SLAB_FILL := Color("#12352B")
const PATH_SLAB_FILL := Color("#3B1726")
const PATH_ROSE := Color("#FB7185")


static func face_color(sym: int) -> Color:
	match sym:
		DiceState.Symbol.ROCK:
			return FACE_ROCK
		DiceState.Symbol.PAPER:
			return FACE_PAPER
		DiceState.Symbol.SCISSORS:
			return FACE_SCISSORS
		_:
			return STUDIO_PLASTER


static func make_box(
	bg: Color,
	border_col: Color,
	border_w: int = 2,
	radius: int = 8,
	pad_h: int = 12,
	pad_v: int = 8
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb
