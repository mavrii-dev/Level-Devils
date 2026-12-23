extends Control
## A fitting room carved into the island. Selection never changes the save.
signal closed

const SHEET := preload("res://assets/sprites/levil_devil/player.png")
const COIN := preload("res://assets/sprites/original/crumb.png")
const CREAM := Color("fff0bc")
const GOLD := Color("ffc053")
const INK := Color("2c0e16")
const STONE := Color("75251d")

var cards: Array[Button] = []
var preview := Sprite2D.new()
var confirm: Button
var selected := 0
var clock := 0.0
var background: ImageTexture

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.texture = SHEET
	preview.hframes = 5
	preview.flip_h = true
	add_child(preview)
	for id in GameManager.SKINS.size():
		var card: Button
		if id == 0:
			card = _button(Rect2(55,302,144,32),"INK")
		else:
			var foot := _foot(id)
			card = _button(Rect2(foot-Vector2(41,57),Vector2(82,89)),GameManager.SKINS[id])
			var model := Sprite2D.new()
			model.texture = SHEET
			model.hframes = 5
			model.scale = Vector2.ONE*0.625
			model.position = Vector2(41,37)
			model.material = GameManager.dress(id)
			card.add_child(model)
		card.focus_entered.connect(_try_on.bind(id))
		card.pressed.connect(_try_on.bind(id))
		cards.append(card)
	confirm = _button(Rect2(55,258,144,34),"EQUIP")
	confirm.pressed.connect(_purchase)
	for id in [1,5,9]:
		cards[id].focus_neighbor_left = cards[id].get_path_to(confirm)
	var back := _button(Rect2(20,12,88,34),"BACK")
	back.pressed.connect(close)
	hide()

func _button(rect: Rect2, label: String) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.accessibility_name = label
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for event in [button.focus_entered,button.focus_exited,button.mouse_entered,button.mouse_exited]:
		event.connect(queue_redraw)
	add_child(button)
	UiStyle.wire_buttons([button])
	return button

func open() -> void:
	if background == null:
		background = ImageTexture.create_from_image(_cavern())
	show()
	_try_on(GameManager.skin)
	cards[selected].grab_focus()

func _try_on(id: int) -> void:
	selected = id
	preview.material = GameManager.dress(id)
	confirm.disabled = id == GameManager.skin or (id not in GameManager.owned and GameManager.wallet < GameManager.PRICES[id])
	confirm.accessibility_name = _action()
	confirm.focus_neighbor_right = confirm.get_path_to(cards[selected])
	queue_redraw()

func _action() -> String:
	if selected == GameManager.skin: return "EQUIPPED"
	if selected in GameManager.owned: return "EQUIP"
	var price: int = GameManager.PRICES[selected]
	if price > GameManager.wallet: return "NEED %d MORE" % (price-GameManager.wallet)
	return "BUY FOR %d" % price

func _purchase() -> void:
	if not confirm.disabled and GameManager.equip(selected):
		AudioManager.play_sfx("ui_select")
		_try_on(selected)
		cards[selected].grab_focus()

func close() -> void:
	hide()
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()

func _process(delta: float) -> void:
	if not visible: return
	clock += delta
	var height := 96 + roundi(2*sin(clock*3))
	preview.scale = Vector2(1.5,height/64.0)
	preview.position = Vector2(127,201-height*0.5)
	queue_redraw()

func _foot(id: int) -> Vector2:
	return Vector2(292+91*((id-1)%4),116+93*floori((id-1)/4.0))

func _text(value: String, x: float, y: float, px: int, color: Color) -> void:
	draw_string(UiStyle.bold(),Vector2(x-128,y),value,HORIZONTAL_ALIGNMENT_CENTER,256,px,color)

func _draw() -> void:
	if not background: return
	draw_texture(background,Vector2.ZERO)
	_text("WARDROBE",320,38,24,INK)
	_text("WARDROBE",320,35,24,GOLD)
	_text(Locale.t("BACK"),70,33,12,CREAM)
	for i in 5:
		draw_rect(Rect2(29+2*i,28-i,2,2+i*2),GOLD)
	draw_texture_rect(COIN,Rect2(538,16,24,24),false)
	_text(str(GameManager.wallet),584,34,16,CREAM)
	for x in [48,206]:
		var flicker := roundi(sin(clock*11+x)*2)
		draw_rect(Rect2(x-5,147,10,10),Color("f4551c"))
		draw_rect(Rect2(x-3,139+flicker,6,16-flicker),GOLD)
		draw_rect(Rect2(x-2,149,4,8),CREAM)
	for id in range(1,cards.size()):
		var p := _foot(id)
		var active := selected == id
		if active or cards[id].is_hovered():
			var tint := CREAM if active else GOLD
			for side in [-1,1]:
				for k in 4:
					draw_rect(Rect2(p.x+side*(34-k*2)-1,p.y-24+k,2,8-2*k),tint)
		_text(GameManager.SKINS[id],p.x,p.y+15,8,CREAM if active else Color("ffca86"))
		if id in GameManager.owned:
			_text("ON" if id == GameManager.skin else "OWNED",p.x,p.y+27,8,Color("a3e6ae"))
		else:
			draw_texture_rect(COIN,Rect2(p.x-14,p.y+16,14,14),false)
			_text(str(GameManager.PRICES[id]),p.x+6,p.y+27,8,CREAM)
	_text(GameManager.SKINS[selected],127,242,16,CREAM)
	draw_rect(Rect2(55,262,144,34),INK)
	draw_rect(confirm.get_rect(),STONE if confirm.disabled else GOLD)
	_text(_action(),127,280,12,CREAM if confirm.disabled else INK)
	_text("INK  /  DEFAULT",127,322,8,CREAM if selected == 0 else GOLD)
	for child in get_children():
		if child is Button and (child.has_focus() or child.is_hovered()) and not child.disabled:
			var rect: Rect2 = child.get_rect()
			if child in cards and child != cards[0]: continue
			draw_rect(Rect2(rect.position.x+8,rect.end.y-3,rect.size.x-16,2),CREAM)

# Stepped arch and ledge silhouettes share the map's two-pixel grid.
func _arch(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for i in range(0,w,2):
		var rise := 2*roundi(sqrt(w*w-(w-i)*(w-i))*0.5)
		img.fill_rect(Rect2i(x-w+i,y-h-rise,2*(w-i),h+rise),color)

func _cavern() -> Image:
	var img := Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("48131a"))
	for i in 80:
		var top := 5+(i*13)%11
		var bottom := 8+(i*7)%17
		img.fill_rect(Rect2i(i*8,0,8,top),INK)
		img.fill_rect(Rect2i(i*8,360-bottom,8,bottom),INK)
	for side in [0,1]:
		for y in range(0,360,8):
			var span := 6+roundi(6*(1+sin(y*0.075+side)))
			img.fill_rect(Rect2i(0 if side==0 else 640-span,y,span,8),INK)
	_arch(img,127,201,76,68,INK)
	_arch(img,127,201,70,68,Color("b34220"))
	_arch(img,127,201,64,68,Color("ff9034"))
	_arch(img,127,201,56,68,Color("ffcb61"))
	for x in [48,206]:
		img.fill_rect(Rect2i(x-3,157,6,22),INK)
		img.fill_rect(Rect2i(x-7,157,14,6),Color("a83a1a"))
		img.fill_rect(Rect2i(x-7,157,14,2),GOLD)
	for i in 4:
		img.fill_rect(Rect2i(39+8*i,201+4*i,176-i*16,4),[GOLD,Color("d46a23"),STONE,INK][i])
	for id in range(1,GameManager.SKINS.size()):
		var p := Vector2i(_foot(id))
		_arch(img,p.x,p.y,27,29,INK)
		_arch(img,p.x,p.y,24,28,Color("ad4822"))
		_arch(img,p.x,p.y,21,27,Color("ffb94f"))
		img.fill_rect(Rect2i(p.x-30,p.y,60,5),STONE)
		img.fill_rect(Rect2i(p.x-30,p.y,60,2),GOLD)
	return img
