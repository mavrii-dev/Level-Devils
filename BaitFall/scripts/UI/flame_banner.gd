extends Control
## Chunky hand-set lettering with a dropped final L.
const LETTERS := {
	"B":["11110","11001","11001","11110","11001","11001","11110"],
	"A":["01110","11011","11011","11111","11011","11011","11011"],
	"I":["1111","0110","0110","0110","0110","0110","1111"],
	"T":["111111","111111","001100","001100","001100","001100","001100"],
	"F":["11111","11000","11000","11110","11000","11000","11000"],
	"L":["11000","11000","11000","11000","11000","11111","11111"]
}
var t := 0.0

func _process(delta:float) -> void:
	t+=delta
	queue_redraw()

func _draw() -> void:
	for layer in [0,1]:
		var x := 124
		for i in 8:
			var letter:String = "BAITFALL"[i]
			var glyph:Array = LETTERS[letter]
			if i==4: x+=16
			var y := 46 + (6+roundi(sin(t*2.7)*4) if i==7 else 0)
			for j in 7:
				for k in glyph[j].length():
					if glyph[j][k]=="0": continue
					var pt := Vector2(x+k*8,y+j*8)
					if layer==0:
						draw_rect(Rect2(pt-Vector2(4,4),Vector2(16,21)),Color("400b03"))
					else:
						draw_rect(Rect2(pt,Vector2(8,8)),Color("e6562b") if i<4 else Color("ff7935"))
			x+=(glyph[0].length()+1)*8
