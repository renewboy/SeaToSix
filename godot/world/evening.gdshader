shader_type canvas_item;
render_mode unshaded;

// The perspective pass is sampled one-to-one. Keep the colour transform local:
// no edge displacement or borrowing the colour of an adjacent garment.
#include "res://world/grade.gdshaderinc"
void fragment() {
	COLOR=vec4(evening(texture(TEXTURE,UV).rgb),1.);
}
