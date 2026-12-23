extends RefCounted
## Chunky hand-set lettering with a dropped final L.
const LETTERS := {
	"B":["11110","11001","11001","11110","11001","11001","11110"],
	"A":["01110","11011","11011","11111","11011","11011","11011"],
	"I":["1111","0110","0110","0110","0110","0110","1111"],
	"T":["111111","111111","001100","001100","001100","001100","001100"],
	"F":["11111","11000","11000","11110","11000","11000","11000"],
	"L":["11000","11000","11000","11000","11000","11111","11111"]
}

# Draw directly into the header at native pixel resolution.
static func paint(img: Image) -> void:
	for layer in 3:
		var x := 198
		for i in 8:
			var glyph: Array = LETTERS["BAITFALL"[i]]
			if i == 4: x += 10
			var top := 14 + (5 if i == 7 else 0)
			for row in 7:
				for col in glyph[row].length():
					if glyph[row][col] == "0": continue
					var px: int = x+col*5
					var py := top+row*5
					match layer:
						0: img.fill_rect(Rect2i(px-2,py-2,9,14),Color("2a090c"))
						1: img.fill_rect(Rect2i(px,py,5,9),Color("a53319"))
						2:
							var color := Color("ffdc82") if i < 4 else Color("ff7442")
							img.fill_rect(Rect2i(px,py,5,5),color)
							if row == 0 or glyph[row-1][col] == "0":
								img.fill_rect(Rect2i(px,py,5,1),Color("fff6bc") if i < 4 else Color("ffb359"))
			x += (glyph[0].length()+1)*5
