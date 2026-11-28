class_name UWPalette
extends RefCounted

# Q.E.D. exam-paper art direction (DESIGN.md §2): a slate puzzle board on a
# graph-paper exam desk, graphite and pen ink on paper, chalk on slate.

# Paper & graphite (desk, HUD answer sheet)
const DESK_PAPER := Color("#E9ECE6") # graph-paper desk, window clear colour
const GRAPH_RULE := Color("#AFC0D3") # graph-paper rules
const PAPER_WHITE := Color("#F5F6F2") # answer-sheet cards
const INK_PRIMARY := Color("#2E3237") # graphite: text, rules, cube outlines, glyph ink
const INK_TECHNICAL := Color("#5E636B") # light graphite: secondary text (5.7:1 on PAPER_WHITE)

# Slate board & chalk
const SLAB_TOP := Color("#27332E")
const SLAB_SIDE := Color("#1B2420")
const ICON_CHALK := Color("#E6E9E1") # white chalk: RPS glyphs, legal-step marks
const CHALLENGE_GOLD := Color("#E8C95A") # yellow chalk: Challenge cells only

# Plaster cubes; each symbol also gets its own pencil pattern so faces never rely on colour.
const PLASTER := Color("#EEEDE6")
const PENCIL_ROCK := Color("#4F6278") # stipple
const PENCIL_PAPER := Color("#6E95BC") # ruled lines
const PENCIL_SCISSORS := Color("#B8432F") # dashed cut line
enum FacePattern { ROCK_STIPPLE = 0, PAPER_RULED = 1, SCISSORS_CUT = 2, BLIND_SCRIBBLE = 3 }

# Team inks (paper) and their chalk versions (slate)
const FLEET_CRIMSON := Color("#C8372A") # 4.9:1 on PAPER_WHITE
const FLEET_COBALT := Color("#2849A0")
const FLEET_CRIMSON_CHALK := Color("#EE8A78")
const FLEET_COBALT_CHALK := Color("#93B3EC")

static var _cached_fine_noise: ImageTexture = null
static var _cached_coarse_noise: ImageTexture = null
static var _font_print: Font = null
static var _font_print_bold: Font = null
static var _font_hand: Font = null


static func get_fine_noise() -> ImageTexture:
	if _cached_fine_noise == null:
		var fnl := FastNoiseLite.new()
		fnl.seed = 4911
		fnl.noise_type = FastNoiseLite.TYPE_CELLULAR
		fnl.frequency = 0.14
		fnl.fractal_octaves = 2
		var img := fnl.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_cached_fine_noise = ImageTexture.create_from_image(img)
	return _cached_fine_noise


static func get_coarse_noise() -> ImageTexture:
	if _cached_coarse_noise == null:
		var fnl := FastNoiseLite.new()
		fnl.seed = 4907
		fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fnl.frequency = 0.018
		fnl.fractal_type = FastNoiseLite.FRACTAL_FBM
		fnl.fractal_octaves = 4
		var img := fnl.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_cached_coarse_noise = ImageTexture.create_from_image(img)
	return _cached_coarse_noise


## Printed exam type (명조 serif): questions, labels, keys.
static func font_print() -> Font:
	if _font_print == null:
		_font_print = _with_fallback("QEDMyeongjo-Regular.ttf", "QEDMinchoJP-Regular.ttf")
	return _font_print


static func font_print_bold() -> Font:
	if _font_print_bold == null:
		_font_print_bold = _with_fallback("QEDMyeongjo-Bold.ttf", "QEDMinchoJP-Bold.ttf")
	return _font_print_bold


## Handwriting: what the players and the grader write (names, scores, margin notes).
static func font_hand() -> Font:
	if _font_hand == null:
		_font_hand = _with_fallback("QEDHand-Bold.ttf", "QEDHandJP-Regular.ttf")
	return _font_hand


## Korean face first (it also carries Latin and the 출발 / 칸 이동 Hangul), Japanese face for kana and kanji.
static func _with_fallback(primary: String, fallback: String) -> Font:
	var font: FontFile = load("res://assets/fonts/" + primary)
	var chain: Array[Font] = [load("res://assets/fonts/" + fallback)]
	font.fallbacks = chain
	return font


static func team_ink(p: int) -> Color:
	return FLEET_CRIMSON if p == 0 else FLEET_COBALT


static func team_chalk(p: int) -> Color:
	return FLEET_CRIMSON_CHALK if p == 0 else FLEET_COBALT_CHALK


static func face_pencil(sym: int) -> Color:
	match sym:
		DiceState.Symbol.ROCK:
			return PENCIL_ROCK
		DiceState.Symbol.PAPER:
			return PENCIL_PAPER
		_:
			return PENCIL_SCISSORS


static func face_pattern(sym: int) -> int:
	match sym:
		DiceState.Symbol.ROCK:
			return FacePattern.ROCK_STIPPLE
		DiceState.Symbol.PAPER:
			return FacePattern.PAPER_RULED
		_:
			return FacePattern.SCISSORS_CUT


static func make_box(
	bg: Color,
	border_col: Color,
	border_w: int = 2,
	radius: int = 6,
	pad_h: int = 12,
	pad_v: int = 7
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
