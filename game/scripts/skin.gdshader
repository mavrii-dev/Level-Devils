shader_type canvas_item;
uniform vec4 cloth : source_color;
uniform int style;

// Paint on the sprite sheet's original pixel grid so the trim stays crisp
// at both wardrobe and gameplay scale. Keep the original silhouette.
void fragment() {
	vec2 p = floor(vec2(fract(UV.x * 5.0) * 40.0, UV.y * 64.0));
	float x = p.x - 20.0;
	float y = p.y;
	vec3 dye = cloth.rgb;
	vec3 cream = vec3(1.0,0.91,0.68);
	vec3 gold = vec3(1.0,0.68,0.19);
	vec3 ice = vec3(0.52,0.96,1.0);
	if (style == 1) {
		if (y >= 21.0 && y < 26.0) dye = vec3(1.0,0.55,0.67);
	} else if (style == 2) {
		if (y >= 29.0 && y < 43.0 && mod(y,8.0) < 3.0) dye = ice;
	} else if (style == 3) {
		if (y < 9.0 || abs(x+y-32.0) < 3.0) dye = vec3(0.67,0.87,0.32);
	} else if (style == 4) {
		if (y < 7.0 || (y > 20.0 && y < 27.0)) dye = gold;
		if (abs(x)+abs(y-34.0) <= 4.0) dye = cream;
	} else if (style == 5) {
		if (y < 10.0 || y > 40.0) dye *= 0.46;
		if (abs(y-32.0+abs(x)*0.65) < 3.0) dye = cream;
	} else if (style == 6) {
		if (y >= 10.0 && y <= 13.0 && x < 4.0) dye = ice;
		if (y > 20.0 && y < 26.0) dye = vec3(0.86,0.21,0.19);
	} else if (style == 7) {
		if (y < 8.0 || (y >= 38.0 && y < 43.0)) dye = ice;
		if (y > 22.0 && y < 38.0 && abs(x-4.0) < 3.0) dye = gold;
	} else if (style == 8) {
		if (y > 20.0 && y < 44.0 && abs(abs(x)-abs(y-32.0)) < 2.5) dye = vec3(0.97,0.53,0.78);
		if (y >= 39.0 && y < 43.0) dye = gold;
	} else if (style == 9) {
		if (y < 10.0 || y > 56.0) dye = gold;
		if (y > 23.0 && y < 43.0 && y > 31.0+mod(floor(p.x/4.0)*5.0,9.0)) dye = vec3(1.0,0.43,0.06);
	} else if (style == 10) {
		if (y < 10.0 || (y > 20.0 && y < 40.0 && mod(floor(p.x/5.0)+floor(y/5.0),2.0) < 1.0)) dye = vec3(0.61,1.0,0.78);
	} else if (style == 11) {
		if (y < 7.0 || (abs(x)+abs(y-31.0) < 8.0 && y > 25.0-abs(x))) dye = vec3(1.0,0.65,0.72);
		if (y >= 40.0 && y <= 43.0) dye = cream;
	} else if (style == 12) {
		if (y < 10.0 || (y > 21.0 && y < 30.0+abs(x)*0.65)) dye = ice;
		if (abs(x)+abs(y-35.0) < 4.0 || y > 56.0) dye = cream;
	}
	if (x > 6.0 || y >= 60.0) dye *= 0.76;
	COLOR = vec4(dye,COLOR.a);
}
