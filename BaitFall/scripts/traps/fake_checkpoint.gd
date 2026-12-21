class_name FakeCheckpoint
extends Trap
## The mimic lantern: from a distance it is pixel-for-pixel a checkpoint lantern.
## Walk up to it and the lamp flashes red while a pair of hidden fangs bursts out
## of its base (a PopSpikes child, so the telegraph, hitbox and reset are shared
## with every other spike trap). It can be jumped like any floor-spike trap and
## never moves the respawn point. It is not in the "checkpoints" group.
##
## Origin = ground position at the foot of the pole.

const SPIKES := preload("res://scenes/traps/pop_spikes.tscn")
## Seconds between the approach click and the fangs. Shared with the child spikes.
const WARN_TIME := 0.24
## Players trigger the trap this far from the lantern (relative strip).
const TRIGGER_ZONE := Rect2(-116.0, -92.0, 232.0, 92.0)

var _spikes: PopSpikes
var _arming := false
var _revealed := false
var _t := 0.0


func _ready() -> void:
	super._ready()
	_spikes = SPIKES.instantiate() as PopSpikes
	_spikes.name = "Fangs"
	_spikes.position = Vector2.ZERO
	_spikes.spike_count = 2
	_spikes.arming_delay = WARN_TIME
	_spikes.auto_trigger = true
	_spikes.trigger_zone = TRIGGER_ZONE
	add_child(_spikes)
	_spikes.triggered.connect(_on_fangs_triggered)
	reset_trap()


func _on_fangs_triggered(_world_pos: Vector2, _shake: float) -> void:
	if not _arming and not _revealed:
		_arming = true
		_t = 0.0
		queue_redraw()


func is_revealed() -> bool:
	return _revealed


func _process(delta: float) -> void:
	if _arming:
		_t += delta
		if _spikes.is_up():
			_arming = false
			_revealed = true
		queue_redraw()


func reset_trap() -> void:
	_arming = false
	_revealed = false
	_t = 0.0
	if is_node_ready():
		queue_redraw()


func _draw() -> void:
	var offset := Vector2.ZERO
	if _arming:
		offset.x = roundf(sin(_t * 96.0) * 2.0)
	draw_set_transform(offset)
	Checkpoint.draw_lantern(self, false)
	if _arming:
		# lamp flickers between lit cream and alarm red, like a faulty checkpoint
		var on := int(_t * 34.0) % 2 == 0
		draw_rect(Rect2(-7.0, -61.0, 14.0, 12.0), TilePainter.CREAM if on else TilePainter.RED_HOT, true)
		draw_rect(Rect2(-5.0, -59.0, 3.0, 3.0), TilePainter.RED if on else TilePainter.GOLD, true)
		draw_rect(Rect2(-1.0, -56.0, 4.0, 2.0), TilePainter.RED_HOT if on else TilePainter.RED, true)
	elif _revealed:
		# disguise off: dark glass, two bright eyes and a jagged grin
		draw_rect(Rect2(-7.0, -61.0, 14.0, 12.0), TilePainter.RED_DEEP, true)
		draw_rect(Rect2(-5.0, -59.0, 3.0, 2.0), TilePainter.ORANGE_HOT, true)
		draw_rect(Rect2(2.0, -59.0, 3.0, 2.0), TilePainter.ORANGE_HOT, true)
		draw_rect(Rect2(-4.0, -55.0, 2.0, 2.0), TilePainter.ORANGE_HOT, true)
		draw_rect(Rect2(-1.0, -54.0, 2.0, 2.0), TilePainter.ORANGE_HOT, true)
		draw_rect(Rect2(2.0, -55.0, 2.0, 2.0), TilePainter.ORANGE_HOT, true)
	draw_set_transform(Vector2.ZERO)
