class_name CarBuilder
extends RefCounted

static func build(car_body: Node3D) -> Dictionary:
	var wheels := []
	var front_pivots := []

	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.86, 0.14, 0.22)
	paint.metallic = 0.78
	paint.roughness = 0.14
	paint.clearcoat_enabled = true
	paint.clearcoat = 1.0
	paint.clearcoat_roughness = 0.08

	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.07, 0.08, 0.10)
	carbon.metallic = 0.35
	carbon.roughness = 0.35

	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.08, 0.14)
	glass.metallic = 0.95
	glass.roughness = 0.05

	var head_lens := StandardMaterial3D.new()
	head_lens.albedo_color = Color(1.0, 0.98, 0.92)
	head_lens.emission_enabled = true
	head_lens.emission = Color(0.95, 0.98, 1.0)
	head_lens.emission_energy_multiplier = 4.0

	var brake_mat := StandardMaterial3D.new()
	brake_mat.albedo_color = Color(1.0, 0.10, 0.16)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(1.0, 0.08, 0.12)
	brake_mat.emission_energy_multiplier = 3.5

	var body_sections := [
		{"z": -2.42, "wb": 1.64, "wt": 1.54, "yb": 0.28, "yt": 0.54},
		{"z": -2.25, "wb": 1.84, "wt": 1.72, "yb": 0.26, "yt": 0.64},
		{"z": -1.95, "wb": 1.96, "wt": 1.84, "yb": 0.26, "yt": 0.74},
		{"z": -1.42, "wb": 2.04, "wt": 1.92, "yb": 0.26, "yt": 0.82},
		{"z": -0.95, "wb": 1.98, "wt": 1.86, "yb": 0.26, "yt": 0.86},
		{"z": -0.65, "wb": 1.96, "wt": 1.76, "yb": 0.26, "yt": 0.96},
		{"z": -0.25, "wb": 1.96, "wt": 1.48, "yb": 0.26, "yt": 1.22},
		{"z":  0.20, "wb": 1.98, "wt": 1.44, "yb": 0.26, "yt": 1.25},
		{"z":  0.68, "wb": 2.00, "wt": 1.46, "yb": 0.26, "yt": 1.21},
		{"z":  1.15, "wb": 2.04, "wt": 1.72, "yb": 0.26, "yt": 1.06},
		{"z":  1.45, "wb": 2.08, "wt": 1.88, "yb": 0.26, "yt": 0.98},
		{"z":  1.92, "wb": 2.02, "wt": 1.84, "yb": 0.28, "yt": 0.94},
		{"z":  2.28, "wb": 1.90, "wt": 1.74, "yb": 0.34, "yt": 0.90},
		{"z":  2.40, "wb": 1.78, "wt": 1.66, "yb": 0.40, "yt": 0.86},
	]
	car_body.add_child(_smooth_loft(body_sections, paint))

	var glass_sections := [
		{"z": -0.88, "wb": 1.76, "wt": 1.72, "yb": 0.85, "yt": 0.87},
		{"z": -0.55, "wb": 1.74, "wt": 1.60, "yb": 0.86, "yt": 1.04},
		{"z": -0.22, "wb": 1.74, "wt": 1.40, "yb": 0.86, "yt": 1.22},
		{"z":  0.20, "wb": 1.76, "wt": 1.36, "yb": 0.86, "yt": 1.24},
		{"z":  0.65, "wb": 1.76, "wt": 1.38, "yb": 0.86, "yt": 1.20},
		{"z":  1.18, "wb": 1.70, "wt": 1.54, "yb": 0.88, "yt": 1.04},
		{"z":  1.65, "wb": 1.62, "wt": 1.54, "yb": 0.92, "yt": 0.94},
	]
	car_body.add_child(_smooth_loft(glass_sections, glass))

	car_body.add_child(box(Vector3(1.94, 0.06, 0.38), carbon, Vector3(0, 0.25, -2.32)))
	car_body.add_child(box(Vector3(2.08, 0.08, 2.55), carbon, Vector3(0, 0.25, 0.0)))
	car_body.add_child(box(Vector3(1.82, 0.16, 0.28), carbon, Vector3(0, 0.34, 2.30)))
	car_body.add_child(box(Vector3(1.84, 0.06, 0.26), carbon, Vector3(0, 1.04, 2.22)))
	car_body.add_child(box(Vector3(0.08, 0.16, 0.20), carbon, Vector3(-0.66, 0.96, 2.20)))
	car_body.add_child(box(Vector3(0.08, 0.16, 0.20), carbon, Vector3(0.66, 0.96, 2.20)))
	car_body.add_child(box(Vector3(0.24, 0.10, 0.16), paint, Vector3(-1.04, 0.92, -0.52)))
	car_body.add_child(box(Vector3(0.24, 0.10, 0.16), paint, Vector3(1.04, 0.92, -0.52)))

	car_body.add_child(box(Vector3(1.68, 0.07, 0.08), brake_mat, Vector3(0, 0.78, 2.38)))
	car_body.add_child(box(Vector3(0.46, 0.06, 0.08), head_lens, Vector3(-0.66, 0.60, -2.38)))
	car_body.add_child(box(Vector3(0.46, 0.06, 0.08), head_lens, Vector3(0.66, 0.60, -2.38)))

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.07, 0.075, 0.09)
	tire_mat.roughness = 0.82

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.84, 0.86, 0.90)
	rim_mat.metallic = 0.92
	rim_mat.roughness = 0.16

	var caliper_mat := StandardMaterial3D.new()
	caliper_mat.albedo_color = Color(0.90, 0.15, 0.18)
	caliper_mat.metallic = 0.5

	var wheel_positions := [
		{"pos": Vector3(-0.98, 0.39, -1.42), "front": true},
		{"pos": Vector3( 0.98, 0.39, -1.42), "front": true},
		{"pos": Vector3(-1.02, 0.39,  1.45), "front": false},
		{"pos": Vector3( 1.02, 0.39,  1.45), "front": false},
	]
	for wp in wheel_positions:
		var pivot := Node3D.new()
		pivot.position = wp["pos"]
		car_body.add_child(pivot)
		if wp["front"]:
			front_pivots.append(pivot)

		pivot.add_child(box(Vector3(0.18, 0.18, 0.14), caliper_mat, Vector3(0, 0.08, -0.14)))

		var spin_node := Node3D.new()
		pivot.add_child(spin_node)
		wheels.append(spin_node)

		var tire := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.39
		cyl.bottom_radius = 0.39
		cyl.height = 0.30
		cyl.radial_segments = 32
		tire.mesh = cyl
		tire.material_override = tire_mat
		tire.rotation_degrees.z = 90.0
		spin_node.add_child(tire)

		var rim := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.27
		rcyl.bottom_radius = 0.27
		rcyl.height = 0.31
		rcyl.radial_segments = 24
		rim.mesh = rcyl
		rim.material_override = rim_mat
		rim.rotation_degrees.z = 90.0
		spin_node.add_child(rim)

		for sp in range(5):
			var spoke := box(Vector3(0.32, 0.04, 0.48), carbon, Vector3.ZERO)
			spoke.rotation.x = (float(sp) / 5.0) * PI
			spin_node.add_child(spoke)

	return {"wheels": wheels, "front_pivots": front_pivots, "brake_mat": brake_mat}

static func _smooth_loft(sections: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in range(sections.size() - 1):
		var a: Dictionary = sections[i]
		var b: Dictionary = sections[i + 1]
		var a_bl := Vector3(-a["wb"] * 0.5, a["yb"], a["z"])
		var a_br := Vector3( a["wb"] * 0.5, a["yb"], a["z"])
		var a_tl := Vector3(-a["wt"] * 0.5, a["yt"], a["z"])
		var a_tr := Vector3( a["wt"] * 0.5, a["yt"], a["z"])

		var b_bl := Vector3(-b["wb"] * 0.5, b["yb"], b["z"])
		var b_br := Vector3( b["wb"] * 0.5, b["yb"], b["z"])
		var b_tl := Vector3(-b["wt"] * 0.5, b["yt"], b["z"])
		var b_tr := Vector3( b["wt"] * 0.5, b["yt"], b["z"])

		for v in [a_tl, b_tl, a_tr, a_tr, b_tl, b_tr]: st.add_vertex(v)
		for v in [a_bl, b_bl, a_tl, a_tl, b_bl, b_tl]: st.add_vertex(v)
		for v in [a_tr, b_tr, a_br, a_br, b_tr, b_br]: st.add_vertex(v)
		for v in [a_br, b_br, a_bl, a_bl, b_br, b_bl]: st.add_vertex(v)

	var f: Dictionary = sections[0]
	var f_bl := Vector3(-f["wb"] * 0.5, f["yb"], f["z"])
	var f_br := Vector3( f["wb"] * 0.5, f["yb"], f["z"])
	var f_tl := Vector3(-f["wt"] * 0.5, f["yt"], f["z"])
	var f_tr := Vector3( f["wt"] * 0.5, f["yt"], f["z"])
	for v in [f_tl, f_tr, f_bl, f_bl, f_tr, f_br]: st.add_vertex(v)

	var r: Dictionary = sections[sections.size() - 1]
	var r_bl := Vector3(-r["wb"] * 0.5, r["yb"], r["z"])
	var r_br := Vector3( r["wb"] * 0.5, r["yb"], r["z"])
	var r_tl := Vector3(-r["wt"] * 0.5, r["yt"], r["z"])
	var r_tr := Vector3( r["wt"] * 0.5, r["yt"], r["z"])
	for v in [r_tr, r_tl, r_br, r_br, r_tl, r_bl]: st.add_vertex(v)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi

static func box(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	return m
