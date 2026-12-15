shader_type canvas_item;
// Tauscht die drei Kostümfarben eines Sprites aus und kann die Figur
// aufblitzen lassen (Treffer, Unverwundbarkeit, Super).

uniform bool swap = false;
uniform vec3 src_light;
uniform vec3 src_mid;
uniform vec3 src_dark;
uniform vec3 dst_light;
uniform vec3 dst_mid;
uniform vec3 dst_dark;
// rgb = Blitzfarbe, a = Stärke
uniform vec4 flash = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	vec4 c = COLOR;
	if (swap) {
		if (distance(c.rgb, src_light) < 0.02) {
			c.rgb = dst_light;
		} else if (distance(c.rgb, src_mid) < 0.02) {
			c.rgb = dst_mid;
		} else if (distance(c.rgb, src_dark) < 0.02) {
			c.rgb = dst_dark;
		}
	}
	c.rgb = mix(c.rgb, flash.rgb, flash.a);
	COLOR = c;
}
