shader_type canvas_item;
render_mode unshaded;
#include "res://ui/margins.gdshaderinc"
void fragment(){
	COLOR = vec4(tide_margin(UV),1.);
}
