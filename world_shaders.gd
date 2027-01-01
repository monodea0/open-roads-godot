class_name WorldShaders
extends RefCounted

static func create_road_material() -> ShaderMaterial:
	var road_sh := Shader.new()
	road_sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float grain = noise(wp.xz * 28.0) * 0.6 + noise(wp.xz * 95.0) * 0.4;
	float macro = noise(wp.xz * 0.35);
	float u = UV.x;
	float track_l = smoothstep(0.18, 0.0, abs(u - 0.28));
	float track_r = smoothstep(0.18, 0.0, abs(u - 0.72));
	float tracks = max(track_l, track_r);

	vec3 base_col = vec3(0.09, 0.095, 0.11) + (grain - 0.5) * 0.035 + (macro - 0.5) * 0.025;
	base_col -= tracks * 0.018;

	float center_gap = abs(u - 0.5);
	float yellow_line = smoothstep(0.014, 0.008, abs(center_gap - 0.016));
	float edge_line = smoothstep(0.016, 0.009, abs(u - 0.045)) + smoothstep(0.016, 0.009, abs(u - 0.955));

	base_col = mix(base_col, vec3(0.95, 0.74, 0.18), yellow_line);
	base_col = mix(base_col, vec3(0.92, 0.94, 0.96), clamp(edge_line, 0.0, 1.0));

	float puddle = smoothstep(0.45, 0.75, macro) * wetness;
	ALBEDO = mix(base_col, base_col * 0.55, puddle);
	ROUGHNESS = mix(0.76 - tracks * 0.12, 0.08, puddle);
	METALLIC = mix(0.05, 0.55, puddle);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = road_sh
	return mat

static func create_water_material() -> ShaderMaterial:
	var water_sh := Shader.new()
	water_sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep_color : source_color = vec3(0.03, 0.32, 0.46);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.65, 0.72);
uniform float time_sec = 0.0;

float wave(vec2 p, float t) {
	return sin(p.x * 0.35 + t * 1.6) * 0.16 + cos(p.y * 0.28 + t * 1.2) * 0.14 + sin((p.x + p.y) * 0.65 - t * 2.1) * 0.07;
}
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(wp.xz, time_sec);
}
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float e = 0.25;
	float h0 = wave(wp.xz, time_sec);
	float hx = wave(wp.xz + vec2(e, 0.0), time_sec);
	float hz = wave(wp.xz + vec2(0.0, e), time_sec);
	vec3 n = normalize(vec3(h0 - hx, e * 1.6, h0 - hz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float crest = smoothstep(0.18, 0.34, h0);
	vec3 col = mix(deep_color, shallow_color, clamp(0.4 + h0, 0.0, 1.0));
	col = mix(col, vec3(0.88, 0.96, 0.98), crest * 0.35);
	ALBEDO = col;
	ROUGHNESS = 0.09;
	METALLIC = 0.72;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = water_sh
	return mat

static func create_terrain_material() -> ShaderMaterial:
	var terr_sh := Shader.new()
	terr_sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.1, 289.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float detail = noise(wp.xz * 2.5) * 0.6 + noise(wp.xz * 12.0) * 0.4;
	float patch_n = noise(wp.xz * 0.15);
	ALBEDO = COLOR.rgb * (0.86 + detail * 0.28 + (patch_n - 0.5) * 0.14);
	ROUGHNESS = 0.88;
	METALLIC = 0.02;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = terr_sh
	return mat

static func create_grass_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(5):
		var ang := (float(b) / 5.0) * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-dir.z, 0.0, dir.x) * 0.08
		var base := dir * 0.12
		var mid := dir * 0.26 + Vector3(0, 0.35, 0)
		var tip := dir * 0.44 + Vector3(0, 0.68, 0)
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.add_vertex(mid + side * 0.6)
		st.add_vertex(base - side)
		st.add_vertex(mid + side * 0.6)
		st.add_vertex(mid - side * 0.6)
		st.add_vertex(mid - side * 0.6)
		st.add_vertex(mid + side * 0.6)
		st.add_vertex(tip)
	st.generate_normals()
	return st.commit()

static func spawn_highpoly_palm(parent: Node3D, pos: Vector3, trunk_mat: Material, leaf_mat: Material, seed_v: float) -> void:
	var palm := Node3D.new()
	palm.position = pos
	palm.rotation.y = seed_v * 1.7
	var h := 6.4 + fmod(seed_v, 2.2)
	var segs := 6
	var cur := Vector3.ZERO
	var bend := 0.22
	for s in range(segs):
		var t := float(s) / float(segs)
		var seg_h := h / float(segs)
		var cyl := CylinderMesh.new()
		cyl.top_radius = lerpf(0.24, 0.13, t + 1.0 / segs)
		cyl.bottom_radius = lerpf(0.24, 0.13, t)
		cyl.height = seg_h + 0.06
		cyl.radial_segments = 12
		var m := MeshInstance3D.new()
		m.mesh = cyl
		m.material_override = trunk_mat
		var ang := t * bend
		var step := Vector3(sin(ang) * seg_h, cos(ang) * seg_h, 0.0)
		m.position = cur + step * 0.5
		m.rotation.z = -ang
		palm.add_child(m)
		cur += step

	for f in range(9):
		var frond_root := Node3D.new()
		frond_root.position = cur
		frond_root.rotation.y = (float(f) / 9.0) * TAU + (f % 2) * 0.2
		frond_root.rotation.x = 0.25 if (f % 2 == 0) else 0.52
		var f_cur := Vector3.ZERO
		for fs in range(4):
			var ft := float(fs) / 4.0
			var blade := CarBuilder.box(Vector3(lerpf(0.62, 0.16, ft), 0.05, 0.85), leaf_mat, f_cur + Vector3(0, -ft * 0.18, 0.42))
			blade.rotation.x = ft * 0.45
			frond_root.add_child(blade)
			f_cur += Vector3(0, -ft * 0.26, 0.78)
		palm.add_child(frond_root)
	parent.add_child(palm)
