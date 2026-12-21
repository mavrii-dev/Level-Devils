extends Node
## Locale (autoload): translation table, language switching and the CJK font fallback.
##
## Why a table in code instead of Godot's .translation import: every string in the
## game is short, the table stays reviewable in one file, and it needs no import
## pipeline, so a fresh `git clone` behaves exactly like the editor.
##
## Two mechanisms work together:
##   * static text lives in .tscn files with its English source as the label text;
##     TranslationServer auto-translates every Control, so those need no code.
##   * text composed in code calls Locale.t("ENGLISH SOURCE") or Locale.fmt(template, args).
##
## Chinese glyphs need a font the Silkscreen TTF does not have, so a 12 px pixel
## CJK typeface is attached as a *fallback* to both Silkscreen faces. Those glyphs
## also need a bigger pixel size to stay legible (8 px CJK is mush), so any Control
## showing CJK gets its font size raised to CJK_MIN_SIZE while Chinese is active.

signal changed

const LANGS: Array[String] = ["en", "zh"]
const NATIVE_NAMES := {"en": "ENGLISH", "zh": "中文"}

const CJK_FONT_PATH := "res://assets/fonts/FusionPixel12-zh_hans.ttf"
## Pixel CJK faces are drawn on a 12 px grid; below that they collapse into mush.
const CJK_MIN_SIZE := 12

## key (the English source string) -> Chinese. Add new screens here and run
## `python3 tools/fonts/build_cjk_font.py` so the subset font keeps the glyphs.
const ZH := {
	# ------------------------------------------------------------------ menu ----
	"THE FLOOR IS LYING TO YOU.": "地板在骗你。",
	"PRESS ANY KEY TO SKIP": "按任意键跳过",
	"PLAY": "开始",
	"OPTIONS": "设置",
	"CREDITS": "制作",
	"QUIT": "退出",
	"NO RECORD YET  //  THE FLOOR IS WAITING": "暂无记录  //  地板正等着你",
	"BEST RUN  //  %d DEATHS  //  %s": "最佳记录  //  死亡 %d 次  //  %s",
	"V2.0  //  19 ROOMS. NO MERCY.": "V2.0  //  19个房间。毫不留情。",
	"LOCKED": "未开",
	"CONTINUE": "继续",
	"A Normal Day": "平地而已",
	"Trust Issues": "信任危机",
	"Look Up": "小心垮下",
	"Keep Moving": "别停下",
	"Almost There": "就差一点",
	"Don't Jump": "别跳",
	"The Floor Is Listening": "地板在听着",
	"Wrong Direction": "方向错了",
	"Impatience": "等一等",
	"Muscle Memory": "肌肉记忆",
	"Domino Effect": "一动全动",
	"No Safe Place": "地面不可信",
	"One Last Thing": "还有一个",
	"Bait Fall": "地板的谎言",
	"Off Beat": "跳错了",
	"Echo": "还有一个你",
	"Counterweight": "地板机关",
	"Last Call": "再跳一次",
	"%d ROOMS  //  ONE WAY OUT": "%d个房间  //  一个出口",
	"ROOMS": "房间",
	"EVERY DOOR REMEMBERS YOU.": "每一扇门都记得你。",
	"ENTER": "进入",
	"ROOM %02d  //  %s": "房间 %02d  //  %s",
	"BEST  //  %d DEATHS  //  %s": "最佳  //  死亡 %d 次  //  %s",
	"NO RECORD YET": "暂无记录",
	"ROOMS CLEARED  //  %d / %d": "已通过房间  //  %d / %d",

	# -------------------------------------------------------------- settings ----
	"SETTINGS": "设置",
	"TUNED FOR MAXIMUM SUSPICION.": "专为多疑者调校。",
	"LANGUAGE": "语言",
	"MUSIC": "音乐",
	"SOUND FX": "音效",
	"SCREEN SHAKE": "画面震动",
	"FULLSCREEN": "全屏",
	"ON": "开",
	"OFF": "关",
	"BACK": "返回",

	# --------------------------------------------------------------- credits ----
	"MADE FOR THE SUSPICIOUS.": "献给所有多疑的人。",
	"GAME": "游戏",
	"SPRITE PACK": "素材包",
	"FONT": "字体",
	"AUDIO": "音频",
	"THANKS": "致谢",
	"BAITFALL - an original 19-room trap platformer. Design, code, art direction and sound by the BAITFALL project. Built with Godot Engine 4.7.2 (MIT licence).":
		"《BAITFALL》是一款原创的19房间陷阱平台游戏。设计、程序、美术方向与音效均由 BAITFALL 项目完成。使用 Godot Engine 4.7.2（MIT 许可）构建。",
	"\"Levil Devil Assets\" by Eyoel Issayas. Free download from the author's official itch.io page: joel-tilet.itch.io/levil-devil-assets. That page does not publish explicit licence terms, so the pack is used with credit and gratitude. BAITFALL's logo, backgrounds, level layout and title are original and do not reuse the pack's scenes.":
		"《Levil Devil Assets》由 Eyoel Issayas 制作，可从作者官方 itch.io 页面（joel-tilet.itch.io/levil-devil-assets）免费下载。该页面未公布明确的许可条款，因此本作在使用时注明作者并致以谢意。BAITFALL 的标志、背景、关卡布局与标题均为原创，未沿用素材包中的场景。",
	"Silkscreen by Jason Kottke and Fusion Pixel by TakWolf - both SIL Open Font License 1.1. Full licence texts ship in game/assets/fonts/.":
		"Silkscreen（作者 Jason Kottke）与 Fusion Pixel（作者 TakWolf）均采用 SIL Open Font License 1.1，完整许可文本见 game/assets/fonts/。",
	"All music and sound effects were synthesised for this project with Python and ffmpeg (see game/tools/audio).":
		"全部音乐与音效均使用 Python 与 ffmpeg 为本项目合成（见 game/tools/audio）。",
	"Everyone who kept walking into the obvious trap.": "献给每一个明知是坑还往前走的人。",

	# ----------------------------------------------------------------- pause ----
	"PAUSED": "已暂停",
	"THE FLOOR WILL WAIT.": "地板会等你。",
	"RESUME": "继续",
	"RESTART ROOM": "重开房间",
	"MAIN MENU": "主菜单",
	"ESC  RESUME": "ESC  继续",
	"TAP  RESUME": "点按继续",

	# ------------------------------------------------------------------- hud ----
	"ROOM %02d": "房间 %02d",
	"ROOM 01": "房间 01",
	"HOUSE RULES": "这里的规矩",
	"House Rules": "这里的规矩",
	"Second Thoughts": "三思而行",
	"Bad Habits": "积习难改",
	"The House Always Wins": "庄家通吃",
	"No Way Out": "无路可逃",
	"CHECKPOINT": "存档点",
	"JUMP": "跳",
	"CONTROLS REVERSED": "方向错了",
	"GRAVITY FLIPPED": "方向错了",
	"ROOM CLEAR": "房间通过",
	"CRUMBS  %d/%d": "碎屑  %d/%d",
	"TAP  <  >  TO MOVE      TAP  JUMP": "点按 < > 移动      点按 跳",

	# ----------------------------------------------------------------- traps ----
	"EXIT": "出口",
	"NOT TODAY >>": "想得美 >>",

	# ------------------------------------------------------------------ death ----
	"OUCH.": "哎哟。",
	"THE FLOOR LIED.": "地板说谎了。",
	"AGAIN?": "又来？",
	"HOW ORIGINAL.": "真有创意。",
	"TRUST NOTHING.": "别信任何东西。",
	"WATCH YOUR STEP.": "小心脚下。",
	"SO CLOSE.": "就差一点。",
	"IT'S NOT PERSONAL.": "这不是针对你。",
	"HAVE YOU TRIED JUMPING?": "你试过跳吗？",
	"THAT LANTERN WAS A LIAR.": "那盏灯在撒谎。",
	"CHECKPOINTS HAVE TRUST ISSUES TOO.": "存档点也有信任危机。",
	"THE SECOND ROOM IS RUDER.": "第二个房间更没礼貌。",
	"YOU SAW IT COMING. DIDN'T YOU?": "你早就看到了，对吧？",
	"THE FLOOR TOOK NOTES.": "地板做了笔记。",
	"PERSISTENCE IS A TRAP TOO.": "坚持也是一种陷阱。",
	"ONE MORE ROOM WOULD BE WORSE.": "再来一个房间会更糟。",
	"ALMOST. AGAIN.": "差一点。再来。",
	"IT'S STILL NOT PERSONAL.": "依然不是针对你。",
	"YOU CALLED THAT A SHORTCUT.": "你管那叫捷径。",
	"THE HOUSE DOESN'T LOSE.": "庄家从不输。",
	"THE EXIT WATCHED YOU DIE.": "出口看着你死。",
	"MUSCLE MEMORY. WRONG MEMORY.": "肌肉记忆。记错了。",
	"ONE MORE ROOM. ONE MORE LIE.": "再来一个房间。再来一个谎言。",
	"THE FLOOR HAS FLOOR PLANS.": "地板也有平面图。",

	# --------------------------------------------------------------- results ----
	"THE HOUSE LETS YOU GO. FOR NOW.": "房子放你走了。暂时。",
	"RANK  //  FLAWLESS": "评级  //  完美",
	"RANK  //  QUICK LEARNER": "评级  //  学得很快",
	"RANK  //  RESILIENT": "评级  //  百折不挠",
	"RANK  //  STUBBORN": "评级  //  死磕到底",
	"RANK  //  UNBREAKABLE": "评级  //  无法击垮",
	"TIME      %s": "用时：%s",
	"DEATHS    %d": "死亡：%d",
	"CRUMBS    %d / %d": "碎屑：%d / %d",
	"NEW BEST RUN": "新的最佳记录",
	"NEXT ROOM": "下一个房间",
	"PLAY AGAIN": "再来一次",
	"ANOTHER ROOM IS WAITING. IT HEARD YOU.": "另一个房间在等你。它听见了。",
}

var _sizes_ready := false


func _ready() -> void:
	_install_fallback_font()
	_register_translations()
	_sizes_ready = true
	set_locale(GameManager.locale, false)
	get_tree().node_added.connect(_on_node_added)


# ------------------------------------------------------------------ public ----
func code() -> String:
	return TranslationServer.get_locale()


func is_chinese() -> bool:
	return code().begins_with("zh")


## Native name of the active language, e.g. "ENGLISH" / "中文".
func native_name() -> String:
	return NATIVE_NAMES.get(code(), code().to_upper())


func set_locale(new_code: String, announce := true) -> void:
	if not LANGS.has(new_code):
		new_code = "en"
	if TranslationServer.get_locale() != new_code:
		TranslationServer.set_locale(new_code)
	GameManager.locale = new_code
	# Controls re-translate themselves from NOTIFICATION_TRANSLATION_CHANGED;
	# the glyph-size pass has to be redone by hand.
	if _sizes_ready:
		_fix_sizes(get_tree().root)
	if announce:
		changed.emit()


func cycle_locale() -> void:
	var i := LANGS.find(code())
	set_locale(LANGS[(i + 1) % LANGS.size()])


## Translate an English source string. Falls back to the source when the locale has
## no entry, so a typo shows English rather than an empty label.
func t(key: String) -> String:
	if key.is_empty():
		return key
	var out := TranslationServer.translate(key)
	if out == key and is_chinese():
		push_warning("Locale: missing zh string for \"%s\"" % key)
	return out


## Translate a template ("TIME      %s") and apply format arguments.
func fmt(key: String, args: Array) -> String:
	return t(key) % args


## Pixel size for text drawn by hand (draw_string) or built at runtime: Chinese
## needs the CJK face's native 12 px grid, Latin is happy at the original size.
func label_size(base: int) -> int:
	return maxi(base, CJK_MIN_SIZE) if is_chinese() else base


func has_cjk(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0x2E80 and c <= 0x9FFF:
			return true
		if c >= 0xFF00 and c <= 0xFFEF:
			return true
	return false


# --------------------------------------------------------------- internals ----
func _register_translations() -> void:
	var tr := Translation.new()
	tr.locale = "zh"
	for key in ZH.keys():
		tr.add_message(key, ZH[key])
	TranslationServer.add_translation(tr)


## Attach the CJK pixel face to both Silkscreen fonts as a fallback, so any label
## can mix Latin and Chinese without swapping fonts.
func _install_fallback_font() -> void:
	var cjk: Font = load(CJK_FONT_PATH)
	if cjk == null:
		push_warning("Locale: CJK font missing at %s" % CJK_FONT_PATH)
		return
	for path in ["res://assets/fonts/Silkscreen-Regular.ttf", "res://assets/fonts/Silkscreen-Bold.ttf"]:
		var face := load(path) as FontFile
		if face == null:
			continue
		var chain: Array[Font] = []
		for f in face.fallbacks:
			chain.append(f)
		chain.append(cjk)
		face.fallbacks = chain


func _on_node_added(node: Node) -> void:
	if _sizes_ready and node is Control:
		_fix_size.call_deferred(node)


## Walk the UI and make sure anything rendering Chinese is at least CJK_MIN_SIZE.
func _fix_sizes(root: Node) -> void:
	if root == null:
		return
	_fix_size(root)
	for child in root.get_children():
		_fix_sizes(child)


func _fix_size(node: Node) -> void:
	if not (node is Control) or not is_instance_valid(node):
		return
	var raw: Variant = node.get("text")
	if not (raw is String):
		return
	var shown := TranslationServer.translate(raw as String)
	if not node.has_meta("_loc_base_size"):
		node.set_meta("_loc_base_size", node.get_theme_font_size("font_size"))
	var base := int(node.get_meta("_loc_base_size"))
	if has_cjk(shown) and base < CJK_MIN_SIZE:
		node.add_theme_font_size_override("font_size", CJK_MIN_SIZE)
	elif node.has_theme_font_size_override("font_size"):
		node.add_theme_font_size_override("font_size", base)
