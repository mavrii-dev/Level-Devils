class_name TilePainter
extends RefCounted
## BAITFALL's whole look in one place: a warm amber room, flat gold slabs,
## deep-red hazards and ink-dark accents. No brick seams, rivets or gradients --
## Level Devil reads as coloured paper cut-outs, so every surface here is flat.

# --- room ------------------------------------------------------------------
const WALL := Color("cb5026")
const ROOM := Color("ffcf38")        # gameplay field
const ROOM_MENU := Color("ffac32")   # menus sit in a brighter room
const ROOM_DARK := Color("a86a05")   # structural slabs / recessed geometry
const ROOM_DEEP := Color("8a5603")

# --- platforms -------------------------------------------------------------
const BLOCK := Color("ffda66")       # solid platform fill
const BLOCK_HI := Color("fff0ba")    # 2 px lit top edge
const BLOCK_SHADE := Color("d57525") # bottom lip

# --- ink / accents ---------------------------------------------------------
const RED := Color("571505")         # UI + hazard red
const RED_HOT := Color("ad300d")
const RED_DEEP := Color("391308")
const INK := Color("1a0d00")
const CREAM := Color("ffedbd")
const PAPER := Color("ffedbd")
const GOLD := Color("ffe08a")

# Names kept from the previous palette pass so existing scripts keep working.
const INK_SOFT := RED_DEEP
const INK_BG := ROOM
const CREAM_SEAM := Color("e8bf6a")
const CREAM_TOP := BLOCK_HI
const CREAM_SHADE := BLOCK_SHADE
const SLATE := ROOM_DARK
const SLATE_SEAM := ROOM_DEEP
const SLATE_EDGE := Color("c07c08")
const SLATE_DARK := ROOM_DEEP
const ORANGE := Color("b0500f")
const ORANGE_HOT := Color("9c290a")
const ORANGE_PALE := Color("fff0b8")
const TEAL := BLOCK
const TEAL_DARK := BLOCK_SHADE
const TEAL_BRIGHT := CREAM
const SHADE := ROOM_DARK


## Flat solid platform: fill, a 2 px lit top edge, a 4 px shaded foot.
## No outline and no texture -- the silhouette does all the work.
static func draw_cream_block(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, BLOCK, true)
	if rect.size.y >= 6.0:
		ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), BLOCK_HI, true)
	if rect.size.y >= 12.0:
		ci.draw_rect(
			Rect2(rect.position.x, rect.end.y - 4.0, rect.size.x, 4.0),
			BLOCK_SHADE,
			true
		)


## Recessed structural block (ceilings, cliff faces, trapdoors).
## edge: "bottom", "top" or "none"; striped edges get deep-red warning teeth.
static func draw_slate_block(ci: CanvasItem, rect: Rect2, edge := "none") -> void:
	ci.draw_rect(rect, ROOM_DARK, true)
	if rect.size.y >= 10.0:
		ci.draw_rect(
			Rect2(rect.position.x, rect.end.y - 3.0, rect.size.x, 3.0),
			ROOM_DEEP,
			true
		)
	if edge == "bottom" and rect.size.y >= 10.0:
		draw_hazard_stripes(ci, Rect2(rect.position.x, rect.end.y - 7.0, rect.size.x, 7.0))
	elif edge == "top":
		draw_hazard_stripes(ci, Rect2(rect.position.x, rect.position.y, rect.size.x, 7.0))


## Deep-red diagonal warning stripes clipped to a rect.
static func draw_hazard_stripes(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, RED_DEEP, true)
	var top := rect.position.y
	var bottom := rect.end.y
	var h := bottom - top
	if h <= 0.0:
		return
	var left := int(ceil(rect.position.x))
	var right := int(floor(rect.end.x))
	var x := rect.position.x - 14.0
	while x < rect.end.x + 2.0:
		for px in range(maxi(int(ceil(x)), left), mini(int(floor(x + 12.0)) + 1, right)):
			var u_min := clampf((x + 6.0 - px) / 6.0, 0.0, 1.0)
			var u_max := clampf((x + 12.0 - px) / 6.0, 0.0, 1.0)
			if u_max > u_min:
				ci.draw_rect(Rect2(px, top + h * u_min, 1.0, h * (u_max - u_min)), RED, true)
		x += 16.0


## Paper-cut panel used by every menu / overlay box.
static func make_panel_style(
	bg := BLOCK,
	border := RED,
	border_w := 3
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb
