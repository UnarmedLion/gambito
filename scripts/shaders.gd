class_name Shaders
extends RefCounted

# Smooth high-resolution velvet-slate swirl background shader (no pixelation, GL Compatibility safe)
const BG_SWIRL_CODE := """
shader_type canvas_item;

uniform vec4 colour_1 : source_color = vec4(0.10, 0.14, 0.24, 1.0);
uniform vec4 colour_2 : source_color = vec4(0.06, 0.09, 0.16, 1.0);
uniform vec4 colour_3 : source_color = vec4(0.03, 0.04, 0.09, 1.0);
uniform float spin_speed = 0.20;
uniform float contrast = 1.45;

void fragment() {
	vec2 centered = (UV - 0.5) * vec2(1.78, 1.0);
	float len = length(centered);
	float angle = atan(centered.y, centered.x);
	float t = TIME * spin_speed;
	float swirl = angle + len * 2.8 - t * 0.55;

	vec2 p = vec2(cos(swirl), sin(swirl)) * len * 2.0;
	vec2 p2 = p;
	for (int i = 0; i < 3; i++) {
		p2 += sin(max(p.x, p.y)) + p * 0.85;
		p += 0.42 * vec2(cos(4.2 + 0.30 * p2.y + t * 0.24), sin(p2.x - t * 0.20));
		p -= 0.72 * cos(p.x + p.y) - 0.72 * sin(p.x * 0.65 - p.y);
	}

	float cm = (0.25 * contrast + 0.5 + 1.1);
	float paint = min(2.0, max(0.0, length(p) * 0.045 * cm));
	float c1p = max(0.0, 1.0 - cm * abs(1.0 - paint));
	float c2p = max(0.0, 1.0 - cm * abs(paint));
	float c3p = 1.0 - min(1.0, c1p + c2p);

	vec4 col = (0.30 / contrast) * colour_1 + (1.0 - 0.30 / contrast) * (colour_1 * c1p + colour_2 * c2p + vec4(c3p * colour_3.rgb, 1.0));
	float vig = smoothstep(1.45, 0.28, len);
	col.rgb *= mix(0.60, 1.08, vig);
	COLOR = vec4(col.rgb, 1.0);
}
"""

# Subtle diagonal silk sheen shader for rare/legendary Gambit cards
const CARD_SHEEN_CODE := """
shader_type canvas_item;

uniform float speed = 0.85;
uniform float intensity = 0.20;
uniform vec4 tint : source_color = vec4(1.0, 0.92, 0.68, 1.0);

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01) {
		discard;
	}
	float band = sin((UV.x * 3.0 + UV.y * 2.0) * 3.14159 - TIME * speed * 2.4);
	float glint = smoothstep(0.72, 1.0, band);
	base.rgb = mix(base.rgb, tint.rgb, glint * intensity);
	COLOR = base;
}
"""

static var _bg_shader: Shader
static var _sheen_shader: Shader

static func make_bg_material() -> ShaderMaterial:
	if _bg_shader == null:
		_bg_shader = Shader.new()
		_bg_shader.code = BG_SWIRL_CODE
	var m := ShaderMaterial.new()
	m.shader = _bg_shader
	return m

static func make_sheen_material(tint: Color = Color(1.0, 0.92, 0.68, 1.0), intensity: float = 0.18) -> ShaderMaterial:
	if _sheen_shader == null:
		_sheen_shader = Shader.new()
		_sheen_shader.code = CARD_SHEEN_CODE
	var m := ShaderMaterial.new()
	m.shader = _sheen_shader
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("intensity", intensity)
	return m
