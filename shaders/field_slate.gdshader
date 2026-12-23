shader_type canvas_item;
render_mode unshaded;
uniform sampler2D brush : filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform vec2 cell;
uniform float strength;
uniform float light;

varying float opacity;
void vertex(){ opacity = COLOR.a; }
void fragment(){
	vec4 rock = texture(TEXTURE,(cell+UV)/vec2(3.,2.));
	vec2 d = UV-vec2(.49,.26);
	vec2 mask = vec2(.125+.25*mod(cell.x+cell.y,3.),.141);
	float wash = texture(brush,mask+clamp(d,-.49,.49)*.249).a;
	float fade = 1.-smoothstep(.36,.87,length(d));
	vec3 tint = dye * (rock.rgb*1.32+.19);
	COLOR.rgb = rock.rgb*(vec3(.75,.67,.61)+light)+strength*wash*fade*tint;
	COLOR.a = rock.a * opacity;
}
