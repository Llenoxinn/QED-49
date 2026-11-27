class_name UWPalette
extends RefCounted

# Studio & Monolith Tokens (Calibrated Matte Studio Physicality)
const STUDIO_PLASTER := Color("#E5E8EE")
const STUDIO_FLOOR := Color("#DFE3EA")
const INK_PRIMARY := Color("#12151C")
const INK_TECHNICAL := Color("#4A5162")
const PAPER_WHITE := Color("#FAFBFD")

const SLAB_TOP := Color("#13161E")
const SLAB_HOVER := Color("#1E2330")
const SLAB_SIDE := Color("#080A0E")
const SLAB_RIM := Color("#282E3D")
const ICON_CHALK := Color("#F4F6FA")

# Calibrated University War Lacquered Studio Cube Colors (Rich, Non-Neon)
const FACE_ROCK := Color("#6EC028")
const FACE_PAPER := Color("#E6A817")
const FACE_SCISSORS := Color("#D83728")

# Anodized Blind-Mode Fleet Finishes
const FLEET_CRIMSON := Color("#B81D3A")
const FLEET_CRIMSON_DARK := Color("#881329")
const FLEET_COBALT := Color("#1E47A8")
const FLEET_COBALT_DARK := Color("#173278")

# Brushed Champagne Gold & Surgical Broadcast Accents
const CHALLENGE_GOLD := Color("#D4A024")
const CHALLENGE_GOLD_DIM := Color("#785C1A")
const LEGAL_MINT := Color("#18A96B")
const LEGAL_SLAB_FILL := Color("#11261F")
const PATH_SLAB_FILL := Color("#2B131C")
const PATH_ROSE := Color("#E11D48")

static var _cached_fine_noise: ImageTexture = null
static var _cached_coarse_noise: ImageTexture = null
static var _font_display: Font = null
static var _font_mono: Font = null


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


static func font_display() -> Font:
	if _font_display == null:
		_font_display = load("res://assets/fonts/Archivo-Bold.ttf")
	return _font_display


static func font_mono() -> Font:
	if _font_mono == null:
		_font_mono = load("res://assets/fonts/JetBrainsMono-Bold.ttf")
	return _font_mono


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
