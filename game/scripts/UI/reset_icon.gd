class_name ResetIcon
extends Control
## The little circular-arrow restart glyph in the top-left corner, drawn flat in
## the same deep red as the rest of the HUD. Kept as a Control so it lines up
## with the pause bars and stays crisp at any scale.

var color := TilePainter.RED


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r: float = minf(size.x, size.y) * 0.40
	if r < 2.0:
		return
	# open ring, gap at the top-right where the arrow head sits
	var pts := PackedVector2Array()
	var steps := 22
	for i in steps + 1:
		var a: float = deg_to_rad(300.0 + 300.0 * float(i) / float(steps))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_polyline(pts, color, 2.0, true)
	# arrow head at the end of the ring
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 3]).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	draw_colored_polygon(
		PackedVector2Array([tip + dir * 3.5, tip - dir * 1.0 + nrm * 3.0, tip - dir * 1.0 - nrm * 3.0]),
		color
	)
