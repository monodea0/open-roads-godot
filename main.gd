extends Node3D

# --- World & driving state ---
const CHUNK_LEN := 64.0
const LEN_SEGS := 20
const HALF_WIDTH := 76.0
const CROSS_SEGS := 20
const ROAD_HW := 5.4

const BIOMES := [
	{"name": "Meadow", "grass": Color(0.28, 0.50, 0.24), "rock": Color(0.48, 0.49, 0.46), "sky": Color(0.56, 0.75, 0.92), "tree": Color(0.18, 0.36, 0.19)},
	{"name": "Alpine", "grass": Color(0.24, 0.38, 0.28), "rock": Color(0.68, 0.72, 0.78), "sky": Color(0.70, 0.82, 0.93), "tree": Color(0.14, 0.28, 0.20)},
	{"name": "Desert", "grass": Color(0.76, 0.54, 0.34), "rock": Color(0.58, 0.32, 0.20), "sky": Color(0.90, 0.76, 0.58), "tree": Color(0.35, 0.46, 0.22)},
	{"name": "Autumn", "grass": Color(0.48, 0.39, 0.20), "rock": Color(0.42, 0.38, 0.35), "sky": Color(0.78, 0.81, 0.85), "tree": Color(0.76, 0.36, 0.16)},
]
const WEATHERS := ["Clear", "Mist", "Rain", "Snow"]
const CAM_MODES := ["Chase", "Hood", "Cockpit"]

var biome_idx := 0
var weather_idx := 0
var cam_idx := 0
var autopilot := true
var time_hours := 16.5

var dist_s := 0.0
var lateral := 0.0
var speed := 18.0
var steer := 0.0
var steer_in := 0.0
var gas_in := 0.0
var brake_in := 0.0
var anim_t := 0.0

var chunks := {}
var birds := []
var noise := FastNoiseLite.new()

var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var cam: Camera3D
var car_root: Node3D
var car_body: Node3D
var head_l: SpotLight3D
var head_r: SpotLight3D
var road_mat: StandardMaterial3D
var speed_label: Label
var meta_label: Label
var btn_auto: Button
var btn_cam: Button
var btn_biome: Button
var btn_weather: Button

func _ready() -> void:
	noise.seed = 2027
	noise.frequency = 0.012
	_setup_environment()
	_setup_road_material()
	_build_car()
	_build_hud()
	_update_chunks()

func _setup_environment() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.0045
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)

	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 420.0
	add_child(cam)

func _setup_road_material() -> void:
	road_mat = StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.16, 0.17, 0.20)
	road_mat.roughness = 0.78
	road_mat.metallic = 0.08

func _build_car() -> void:
	car_root = Node3D.new()
	car_body = Node3D.new()
	car_root.add_child(car_body)
	add_child(car_root)

	# Drop a real Blender .glb model at res://assets/car.glb to replace the starter mesh:
	if ResourceLoader.exists("res://assets/car.glb"):
		var packed: PackedScene = load("res://assets/car.glb")
		car_body.add_child(packed.instantiate())
	else:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.80, 0.24, 0.20)
		paint.metallic = 0.55
		paint.roughness = 0.26

		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.12, 0.18, 0.26)
		glass.metallic = 0.85
		glass.roughness = 0.12

		var chassis := _box(Vector3(2.0, 0.52, 4.4), paint, Vector3(0, 0.78, 0))
		car_body.add_child(chassis)
		var cabin := _box(Vector3(1.68, 0.48, 2.0), paint, Vector3(0, 1.24, 0.25))
		car_body.add_child(cabin)
		var shield := _box(Vector3(1.56, 0.40, 0.12), glass, Vector3(0, 1.22, -0.78))
		shield.rotation_degrees.x = -24.0
		car_body.add_child(shield)

		var tire_mat := StandardMaterial3D.new()
		tire_mat.albedo_color = Color(0.09, 0.10, 0.12)
		tire_mat.roughness = 0.85
		for p in [Vector3(-1.02, 0.40, -1.35), Vector3(1.02, 0.40, -1.35), Vector3(-1.02, 0.40, 1.35), Vector3(1.02, 0.40, 1.35)]:
			var w := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.40
			cyl.bottom_radius = 0.40
			cyl.height = 0.30
			w.mesh = cyl
			w.material_override = tire_mat
			w.rotation_degrees.z = 90.0
			w.position = p
			car_body.add_child(w)

	head_l = _make_headlight(Vector3(-0.68, 0.82, -2.25))
	head_r = _make_headlight(Vector3(0.68, 0.82, -2.25))
	car_body.add_child(head_l)
	car_body.add_child(head_r)

func _make_headlight(pos: Vector3) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.position = pos
	s.light_color = Color(1.0, 0.94, 0.80)
	s.spot_range = 65.0
	s.spot_angle = 36.0
	s.light_energy = 4.0
	return s

func _box(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	return m

func _sample_road(s: float) -> Dictionary:
	var x := sin(s * 0.0085) * 30.0 + sin(s * 0.021 + 1.2) * 11.0
	var y := maxf(-1.0, sin(s * 0.011 + 0.5) * 7.5 + sin(s * 0.025) * 2.5)
	var z := -s
	var nx := sin((s + 1.0) * 0.0085) * 30.0 + sin((s + 1.0) * 0.021 + 1.2) * 11.0
	var ny := maxf(-1.0, sin((s + 1.0) * 0.011 + 0.5) * 7.5 + sin((s + 1.0) * 0.025) * 2.5)
	var tangent := Vector3(nx - x, ny - y, -1.0).normalized()
	var right := tangent.cross(Vector3.UP).normalized()
	var cyc := fposmod(s, 480.0)
	var kind := "normal"
	if cyc >= 180.0 and cyc <= 240.0:
		kind = "bridge"
	elif cyc >= 340.0 and cyc <= 395.0:
		kind = "tunnel"
	return {"pos": Vector3(x, y, z), "tangent": tangent, "right": right, "kind": kind}

func _terrain_h(wx: float, wz: float) -> float:
	return noise.get_noise_2d(wx, wz) * 22.0 + 6.0

func _build_chunk(idx: int) -> void:
	var root := Node3D.new()
	var b: Dictionary = BIOMES[biome_idx]
	var samples := []
	for i in range(LEN_SEGS + 1):
		samples.append(_sample_road(idx * CHUNK_LEN + (float(i) / LEN_SEGS) * CHUNK_LEN))

	# Terrain with smooth generated normals
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid := []
	for r in range(LEN_SEGS + 1):
		var rs: Dictionary = samples[r]
		var row := []
		for c in range(CROSS_SEGS + 1):
			var lat := ((float(c) / CROSS_SEGS) * 2.0 - 1.0) * HALF_WIDTH
			var p: Vector3 = rs["pos"] + rs["right"] * lat
			var dist := absf(lat)
			var nat := _terrain_h(p.x, p.z)
			var rh: float = rs["pos"].y - 0.16
			if rs["kind"] == "bridge":
				rh = rs["pos"].y - 8.5
			elif rs["kind"] == "tunnel":
				rh = rs["pos"].y - 0.2
			var blend := smoothstep(ROAD_HW + 1.0, ROAD_HW + 22.0, dist)
			var y := lerpf(rh, nat, blend)
			var col: Color = b["grass"].lerp(b["rock"], clampf((dist - 24.0) / 36.0, 0.0, 1.0))
			row.append({"pos": Vector3(p.x, y, p.z), "col": col})
		grid.append(row)
	for r in range(LEN_SEGS):
		for c in range(CROSS_SEGS):
			var a: Dictionary = grid[r][c]
			var b1: Dictionary = grid[r][c + 1]
			var d1: Dictionary = grid[r + 1][c]
			var e: Dictionary = grid[r + 1][c + 1]
			for v in [a, d1, b1, b1, d1, e]:
				st.set_color(v["col"])
				st.add_vertex(v["pos"])
	st.generate_normals()
	var t_mesh := MeshInstance3D.new()
	t_mesh.mesh = st.commit()
	var t_mat := StandardMaterial3D.new()
	t_mat.vertex_color_use_as_albedo = true
	t_mat.roughness = 0.94
	t_mesh.material_override = t_mat
	root.add_child(t_mesh)

	# Road ribbon
	var rst := SurfaceTool.new()
	rst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(LEN_SEGS):
		var r0: Dictionary = samples[i]
		var r1: Dictionary = samples[i + 1]
		var l0: Vector3 = r0["pos"] - r0["right"] * ROAD_HW + Vector3(0, 0.04, 0)
		var rr0: Vector3 = r0["pos"] + r0["right"] * ROAD_HW + Vector3(0, 0.04, 0)
		var l1: Vector3 = r1["pos"] - r1["right"] * ROAD_HW + Vector3(0, 0.04, 0)
		var rr1: Vector3 = r1["pos"] + r1["right"] * ROAD_HW + Vector3(0, 0.04, 0)
		for v in [l0, l1, rr0, rr0, l1, rr1]:
			rst.add_vertex(v)
	rst.generate_normals()
	var r_mesh := MeshInstance3D.new()
	r_mesh.mesh = rst.commit()
	r_mesh.material_override = road_mat
	root.add_child(r_mesh)

	# Center dashes, lit tunnel arches, trees, and subtle birds
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.95, 0.82, 0.35)
	dash_mat.emission_enabled = true
	dash_mat.emission = Color(0.95, 0.82, 0.35)
	dash_mat.emission_energy_multiplier = 0.35
	var arch_mat := StandardMaterial3D.new()
	arch_mat.albedo_color = Color(0.34, 0.36, 0.40)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.88, 0.65)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.84, 0.52)
	lamp_mat.emission_energy_multiplier = 2.6
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.34, 0.23, 0.15)
	var tree_mat := StandardMaterial3D.new()
	tree_mat.albedo_color = b["tree"]

	for i in range(0, LEN_SEGS, 2):
		var rs: Dictionary = samples[i]
		var yaw := atan2(-rs["tangent"].x, -rs["tangent"].z)
		var dash := _box(Vector3(0.20, 0.04, 2.2), dash_mat, rs["pos"] + Vector3(0, 0.08, 0))
		dash.rotation.y = yaw
		root.add_child(dash)

		if rs["kind"] == "tunnel":
			var t_grp := Node3D.new()
			t_grp.position = rs["pos"]
			t_grp.rotation.y = yaw
			t_grp.add_child(_box(Vector3(1.1, 6.2, 1.8), arch_mat, Vector3(-5.9, 3.0, 0)))
			t_grp.add_child(_box(Vector3(1.1, 6.2, 1.8), arch_mat, Vector3(5.9, 3.0, 0)))
			t_grp.add_child(_box(Vector3(13.0, 1.1, 2.0), arch_mat, Vector3(0, 6.3, 0)))
			t_grp.add_child(_box(Vector3(1.8, 0.18, 0.5), lamp_mat, Vector3(0, 5.65, 0)))
			if i % 4 == 0:
				var tl := OmniLight3D.new()
				tl.position = Vector3(0, 5.2, 0)
				tl.light_color = Color(1.0, 0.86, 0.62)
				tl.omni_range = 18.0
				tl.light_energy = 2.0
				t_grp.add_child(tl)
			root.add_child(t_grp)
		elif rs["kind"] == "normal" and i % 4 == 0:
			var side := -1.0 if ((idx + i) % 2 == 0) else 1.0
			var off := ROAD_HW + 10.0 + float((i * 7 + idx * 5) % 18)
			var tp: Vector3 = rs["pos"] + rs["right"] * side * off
			tp.y = _terrain_h(tp.x, tp.z)
			root.add_child(_box(Vector3(0.35, 2.2, 0.35), trunk_mat, tp + Vector3(0, 1.1, 0)))
			var foliage := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 1.9
			cone.height = 4.2
			foliage.mesh = cone
			foliage.material_override = tree_mat
			foliage.position = tp + Vector3(0, 3.6, 0)
			root.add_child(foliage)

	# Subtle soaring bird (zero other cars!)
	var mid: Dictionary = samples[LEN_SEGS / 2]
	var bird := _box(Vector3(1.6, 0.08, 0.3), StandardMaterial3D.new(), mid["pos"] + Vector3(0, 18.0, 0))
	root.add_child(bird)
	birds.append({"node": bird, "anchor": mid["pos"] + Vector3(0, 18.0, 0), "phase": float(idx)})

	add_child(root)
	chunks[idx] = root

func _update_chunks() -> void:
	var cur := int(floor(dist_s / CHUNK_LEN))
	for i in range(cur - 1, cur + 5):
		if not chunks.has(i):
			_build_chunk(i)
	for k in chunks.keys():
		if k < cur - 2 or k > cur + 6:
			chunks[k].queue_free()
			chunks.erase(k)

func _clear_chunks() -> void:
	for k in chunks.keys():
		chunks[k].queue_free()
	chunks.clear()
	birds.clear()

func _process(delta: float) -> void:
	var dt := clampf(delta, 0.001, 0.05)
	anim_t += dt
	time_hours = fposmod(time_hours + dt * 0.08, 24.0)

	var eff_gas := gas_in
	var eff_brake := brake_in
	var target_steer := steer_in
	if autopilot:
		target_steer = clampf(-lateral * 0.28, -0.55, 0.55)
		eff_gas = 0.6 if speed < 22.0 else 0.1
		eff_brake = 0.3 if speed > 24.0 else 0.0

	steer = lerpf(steer, target_steer, minf(1.0, dt * 7.0))
	speed = clampf(speed + (eff_gas * 12.0 - eff_brake * 18.0 - 0.18 * (speed / 12.0)) * dt, 0.0, 46.0)
	dist_s += speed * dt
	lateral = clampf(lateral + steer * speed * 0.32 * dt, -(ROAD_HW - 1.2), ROAD_HW - 1.2)
	_update_chunks()

	var rs := _sample_road(dist_s)
	var car_pos: Vector3 = rs["pos"] + rs["right"] * lateral
	car_root.position = car_pos
	car_root.rotation.y = atan2(-rs["tangent"].x, -rs["tangent"].z)
	car_body.rotation.x = lerpf(car_body.rotation.x, -eff_gas * 0.03 + eff_brake * 0.045, dt * 6.0)
	car_body.rotation.z = lerpf(car_body.rotation.z, -steer * (speed / 46.0) * 0.07, dt * 6.0)

	# Atmosphere & lighting
	var angle := ((time_hours - 6.0) / 12.0) * PI
	var elev := sin(angle)
	var is_night := elev < 0.08
	sun.rotation_degrees = Vector3(-maxf(8.0, rad_to_deg(asin(clampf(elev, -1.0, 1.0)))), 35.0, 0.0)
	sun.light_energy = 0.15 if is_night else 0.4 + elev * 1.1
	var b: Dictionary = BIOMES[biome_idx]
	var sky_col: Color = Color(0.05, 0.08, 0.16) if is_night else b["sky"]
	sky_mat.sky_top_color = sky_col
	sky_mat.sky_horizon_color = sky_col.lerp(Color(0.95, 0.72, 0.52), 0.35 if (elev > -0.1 and elev < 0.25) else 0.05)
	env.fog_light_color = sky_mat.sky_horizon_color
	var w_name: String = WEATHERS[weather_idx]
	env.fog_density = 0.011 if w_name == "Mist" else (0.008 if w_name == "Rain" else 0.0045)
	road_mat.roughness = 0.18 if w_name == "Rain" else 0.78
	road_mat.metallic = 0.55 if w_name == "Rain" else 0.08
	head_l.light_energy = 6.0 if is_night else 1.5
	head_r.light_energy = 6.0 if is_night else 1.5

	# Birds
	for entry in birds:
		if is_instance_valid(entry["node"]):
			entry["phase"] += dt * 0.5
			var ph: float = entry["phase"]
			entry["node"].position = entry["anchor"] + Vector3(cos(ph) * 10.0, sin(ph * 1.6) * 1.2, sin(ph) * 10.0)
			entry["node"].rotation.y = -ph

	# Camera
	var mode: String = CAM_MODES[cam_idx]
	if mode == "Chase":
		car_body.visible = true
		cam.position = cam.position.lerp(car_pos - rs["tangent"] * 8.4 + Vector3(0, 3.2, 0), minf(1.0, dt * 6.5))
		cam.look_at(car_pos + rs["tangent"] * 12.0 + Vector3(0, 1.0, 0), Vector3.UP)
	elif mode == "Hood":
		car_body.visible = true
		cam.position = car_pos + rs["tangent"] * 1.2 + Vector3(0, 1.25, 0)
		cam.look_at(car_pos + rs["tangent"] * 24.0 + Vector3(0, 0.9, 0), Vector3.UP)
	else:
		car_body.visible = false
		cam.position = car_pos + Vector3(0, 1.18, 0)
		cam.look_at(car_pos + rs["tangent"] * 22.0 + Vector3(0, 0.95, 0), Vector3.UP)

	var hh := int(time_hours) % 24
	var mm := int((time_hours - floor(time_hours)) * 60.0)
	speed_label.text = "%d km/h" % int(speed * 3.6)
	meta_label.text = "%.1f km · %02d:%02d · %s" % [dist_s / 1000.0, hh, mm, rs["kind"].capitalize()]

func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var top := HBoxContainer.new()
	top.anchor_left = 1.0
	top.anchor_right = 1.0
	top.offset_left = -520
	top.offset_right = -16
	top.offset_top = 14
	cl.add_child(top)

	btn_auto = _mk_btn("Auto: ON", func(): autopilot = !autopilot; btn_auto.text = "Auto: ON" if autopilot else "Auto: OFF")
	btn_cam = _mk_btn("Chase", func(): cam_idx = (cam_idx + 1) % CAM_MODES.size(); btn_cam.text = CAM_MODES[cam_idx])
	btn_biome = _mk_btn("Meadow", func(): biome_idx = (biome_idx + 1) % BIOMES.size(); btn_biome.text = BIOMES[biome_idx]["name"]; _clear_chunks(); _update_chunks())
	btn_weather = _mk_btn("Clear", func(): weather_idx = (weather_idx + 1) % WEATHERS.size(); btn_weather.text = WEATHERS[weather_idx])
	for b in [btn_auto, btn_cam, btn_biome, btn_weather]:
		top.add_child(b)

	var info := VBoxContainer.new()
	info.anchor_top = 1.0
	info.anchor_bottom = 1.0
	info.offset_left = 20
	info.offset_top = -78
	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 28)
	meta_label = Label.new()
	info.add_child(speed_label)
	info.add_child(meta_label)
	cl.add_child(info)

	var pad := HBoxContainer.new()
	pad.anchor_left = 1.0
	pad.anchor_right = 1.0
	pad.anchor_top = 1.0
	pad.anchor_bottom = 1.0
	pad.offset_left = -310
	pad.offset_right = -18
	pad.offset_top = -82
	pad.offset_bottom = -16
	pad.add_child(_mk_hold("◀", func(d): steer_in = -1.0 if d else 0.0; if d: autopilot = false; btn_auto.text = "Auto: OFF"))
	pad.add_child(_mk_hold("▼", func(d): brake_in = 1.0 if d else 0.0))
	pad.add_child(_mk_hold("▲", func(d): gas_in = 1.0 if d else 0.0; if d: autopilot = false; btn_auto.text = "Auto: OFF"))
	pad.add_child(_mk_hold("▶", func(d): steer_in = 1.0 if d else 0.0; if d: autopilot = false; btn_auto.text = "Auto: OFF"))
	cl.add_child(pad)

func _mk_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.pressed.connect(cb)
	return b

func _mk_hold(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(64, 58)
	b.button_down.connect(func(): cb.call(true))
	b.button_up.connect(func(): cb.call(false))
	return b
