shader_type spatial;

uniform vec4 cord_color : source_color;
uniform vec2 contact;
uniform float impulse;
uniform float elapsed = 1.0;

void vertex() {
	vec2 court = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
	vec2 offset = (court - contact) * vec2(1.5, 2.5);
	float fixed_edges = clamp((3.05 - abs(court.x)) * 4.0, 0.0, 1.0)
		* clamp((1.524 - court.y) * 10.0, 0.0, 1.0);
	float wave = sin(elapsed * 24.0) * exp(-elapsed * 6.0) * (1.0 - elapsed);
	VERTEX.z += impulse * wave * exp(-dot(offset, offset)) * fixed_edges;
}

void fragment() {
	ALBEDO = cord_color.rgb;
}
