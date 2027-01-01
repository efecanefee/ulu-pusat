shader_type spatial;
// Rüzgârda dalgalanan sancak: üst kenar direkte durur, alta indikçe dalga büyür.
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 renk = vec3(1.0);
uniform vec2 olcek = vec2(1.0);
uniform float guc = 1.0;
instance uniform float ust = 0.0;             // parçanın sancağın tepesinden uzaklığı
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float d = ust - VERTEX.y;
	float p = TIME * 2.6 + w.x * 1.3 + w.z * 0.7;
	float k = guc * d * d * 0.055;
	float a = d * 3.4 - p + VERTEX.x * 1.6;
	VERTEX.z += k * (sin(a) + 0.45 * sin(a * 2.3 + 1.0) + 0.9);
	VERTEX.x += k * 0.35 * sin(a * 0.7 + 2.0);
	NORMAL = normalize(NORMAL + vec3(-k * 1.6 * cos(a), -k * 3.4 * cos(a), 0.0));
}
void fragment() {
	ALBEDO = texture(doku, UV * olcek).rgb * renk;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.45;
}
