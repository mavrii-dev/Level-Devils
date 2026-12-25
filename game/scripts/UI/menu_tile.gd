class_name MenuTile
extends Button
## Pixel icons use a generous transparent hit area for touch.
@export var kind := "play"
@export var tile_label := "PLAY"
const ICONS := {
	"rooms": ["000000000","111101111","100101001","100101001","111101111","000000000","111101111","100101001","111101111"],
	"wardrobe": ["011000110","111101111","111111111","111111111","101111101","001111100","001111100","001111100","001111100"],
	"settings": ["000111000","010111010","111111111","011000110","111000111","011000110","111111111","010111010","000111000"],
	"credits": ["000111000","000111000","000000000","001111000","000111000","000111000","000111000","000111000","001111100"],
	"quit": ["111110000","100010000","100000100","100000110","100111111","100000110","100000100","100010000","111110000"],
	"portal": ["001111100","011111110","111000111","110000011","110010011","110111011","110010011","110000011","110000011"]
}

func _ready() -> void:
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up,resized,Locale.changed]:
		event.connect(queue_redraw)

func _draw() -> void:
	var lit := is_hovered() or has_focus()
	var ink := Color("fff5b2") if lit else Color("f3a550")
	var center := (size/2).round()
	if kind == "play":
		# Frame the selected room name, leaving the map itself unobstructed.
		var width: float = get_node("../../RoomTitle").get_minimum_size().x
		var left := center.x - width/2 - 19
		for i in 5:
			draw_rect(Rect2(left+i*2,22+i,2,10-i*2),ink)
		return
	var origin := center - Vector2(9,9)
	if kind == "wardrobe" or kind == "portal":
		origin.x = 9
	if button_pressed: origin.y += 2
	elif lit: origin.y -= 1
	var glyph: Array = ICONS[kind]
	for layer in 2:
		for y in glyph.size():
			for x in glyph[y].length():
				if glyph[y][x] == "1":
					draw_rect(Rect2(origin+Vector2(x*2,y*2+2-layer*2),Vector2(2,2)),
						ink if layer else Color("310a0c"))
	if kind == "wardrobe":
		draw_texture_rect(preload("res://assets/sprites/original/crumb.png"),Rect2(31,center.y-10,20,20),false)
		draw_string(UiStyle.bold(),Vector2(51,center.y+4),str(GameManager.wallet),HORIZONTAL_ALIGNMENT_LEFT,32,12,ink)
	elif kind == "portal":
		draw_string(UiStyle.bold(),Vector2(33,center.y+3),tile_label,HORIZONTAL_ALIGNMENT_LEFT,72,8,ink)
