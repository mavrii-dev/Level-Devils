class_name LevelComplete
extends CanvasLayer
## "ROOM CLEAR" overlay shown after the exit-door sequence.

signal restart_requested
signal next_requested
signal menu_requested

@onready var root: Control = $Root
@onready var box: PanelContainer = $Root/Box
@onready var title_label: Label = $Root/Box/Margin/Layout/Title
@onready var sub_label: Label = $Root/Box/Margin/Layout/Sub
@onready var rank_label: Label = $Root/Box/Margin/Layout/Rank
@onready var stats_label: Label = $Root/Box/Margin/Layout/Stats
@onready var best_label: Label = $Root/Box/Margin/Layout/Best
@onready var next_button: Button = $Root/Box/Margin/Layout/Buttons/NextRoomButton
@onready var play_again_button: Button = $Root/Box/Margin/Layout/Buttons/PlayAgainButton
@onready var menu_button: Button = $Root/Box/Margin/Layout/Buttons/MenuButton

var _shown := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root.theme = UiStyle.theme()
	UiStyle.wire_buttons([next_button, play_again_button, menu_button])
	next_button.pressed.connect(_on_next)
	play_again_button.pressed.connect(_on_play_again)
	menu_button.pressed.connect(_on_menu)


static func rank_for(deaths: int) -> String:
	if deaths <= 0:
		return "RANK  //  FLAWLESS"
	if deaths <= 3:
		return "RANK  //  QUICK LEARNER"
	if deaths <= 8:
		return "RANK  //  RESILIENT"
	if deaths <= 16:
		return "RANK  //  STUBBORN"
	return "RANK  //  UNBREAKABLE"


## Fill in results and animate the overlay in.
func present(stats: Dictionary) -> void:
	if _shown:
		return
	_shown = true
	var deaths: int = int(stats.get("deaths", 0))
	var seconds: float = float(stats.get("time", 0.0))
	var coins: int = int(stats.get("coins", 0))
	var total_coins: int = int(stats.get("total_coins", 0))
	rank_label.text = Locale.t(rank_for(deaths))
	var lines: Array[String] = []
	lines.append(Locale.fmt("TIME      %s", [HUD.format_time(seconds)]))
	lines.append(Locale.fmt("DEATHS    %d", [deaths]))
	if total_coins > 0:
		lines.append(Locale.fmt("CRUMBS    %d / %d", [coins, total_coins]))
	stats_label.text = "\n".join(lines)
	if bool(stats.get("new_best", false)):
		best_label.text = Locale.t("NEW BEST RUN")
		best_label.visible = true
	else:
		best_label.visible = false
	var has_next := bool(stats.get("has_next", false))
	next_button.visible = has_next
	if not has_next:
		question = true
		title_label.text = "YOU DID IT!"
		rank_label.text = "WAS IT WORTH IT?"
		stats_label.text = "TOTAL DEATHS  %d" % GameManager.lifetime_deaths
		play_again_button.text = "YES"
		menu_button.text = "NO"
	sub_label.text = Locale.t("ANOTHER ROOM IS WAITING. IT HEARD YOU." if has_next else "THE HOUSE LETS YOU GO. FOR NOW.")
	visible = true
	root.modulate.a = 0.0
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(0.9, 0.9)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.25)
	tw.tween_property(box, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().process_frame
	if has_next:
		next_button.grab_focus()
	else:
		play_again_button.grab_focus()


func _on_next() -> void:
	AudioManager.play_sfx("ui_select", 0.0)
	next_requested.emit()


func _on_play_again() -> void:
	if question:
		answer(true)
		return
	AudioManager.play_sfx("ui_select", 0.0)
	restart_requested.emit()


func _on_menu() -> void:
	if question:
		answer(false)
		return
	AudioManager.play_sfx("ui_back", 0.0)
	menu_requested.emit()

var question := false

func answer(yes:bool) -> void:
	question = false
	AudioManager.play_sfx("ui_select")
	rank_label.text = "GET SOME HELP." if yes else "UNDERSTANDABLE."
	best_label.hide()
	play_again_button.hide()
	menu_button.hide()
	await get_tree().create_timer(1.5).timeout
	title_label.text = "BAIT FALL"
	sub_label.text = "MADE BY MAVRII"
	rank_label.text = "%d / %d" % [GameManager.level_count(), GameManager.level_count()]
	menu_button.text = "MAIN MENU"
	menu_button.show()
	menu_button.grab_focus()
