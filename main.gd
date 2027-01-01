extends Node3D
const CHUNK_LEN := 64.0
const LEN_SEGS := 48
const HALF_WIDTH := 96.0
const CROSS_SEGS := 48
const ROAD_HW := 5.8
const BIOMES := [
{"name": "Leonida Coast", "grass": Color(0.18, 0.48, 0.24), "sand": Color(0.90, 0.80, 0.60), "rock": Color(0.46, 0.45, 0.44), "sky": Color(0.28, 0.58, 0.92), "horizon": Color(0.98, 0.62, 0.54), "water": Color(0.04, 0.46, 0.58), "tree": Color(0.14, 0.42, 0.20)},
{"name": "Vice Sunset", "grass": Color(0.16, 0.36, 0.26), "sand": Color(0.84, 0.68, 0.54), "rock": Color(0.44, 0.36, 0.40), "sky": Color(0.26, 0.22, 0.56), "horizon": Color(0.98, 0.42, 0.58), "water": Color(0.05, 0.32, 0.48), "tree": Color(0.10, 0.30, 0.20)},
{"name": "Emerald Keys", "grass": Color(0.16, 0.44, 0.28), "sand": Color(0.92, 0.84, 0.68), "rock": Color(0.52, 0.54, 0.52), "sky": Color(0.32, 0.70, 0.96), "horizon": Color(0.76, 0.90, 0.96), "water": Color(0.04, 0.62, 0.68), "tree": Color(0.14, 0.46, 0.24)},
{"name": "Midnight Neon", "grass": Color(0.07, 0.14, 0.14), "sand": Color(0.18, 0.18, 0.22), "rock": Color(0.14, 0.14, 0.18), "sky": Color(0.04, 0.04, 0.12), "horizon": Color(0.48, 0.14, 0.46), "water": Color(0.02, 0.10, 0.22), "tree": Color(0.06, 0.18, 0.16)},
]
const WEATHERS := ["Clear", "Mist", "Rain"]
const CAM_MODES := ["Chase", "Hood", "Cinematic"]
var biome_idx := 0
var weather_idx := 0
var cam_idx := 0
var autopilot := true
var time_hours := 17.5
var dist_s := 0.0
var lateral := 0.0
var speed := 24.0
var steer := 0.0
var steer_in := 0.0
var gas_in := 0.0
var brake_in := 0.0
var wheel_spin := 0.0
var shader_time := 0.0
var chunks := {}
var birds := []
var wheels := []
var front_pivots := []
var noise := FastNoiseLite.new()
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var cam: Camera3D
var car_root: Node3D
var car_body: Node3D
var head_l: SpotLight3D
var head_r: SpotLight3D
var brake_mat: StandardMaterial3D
var road_shader_mat: ShaderMaterial
var water_shader_mat: ShaderMaterial
var terrain_shader_mat: ShaderMaterial
var grass_blade_mesh: ArrayMesh
var speed_label: Label
var meta_label: Label
var btn_auto: Button
var btn_cam: Button
var btn_biome: Button
var btn_weather: Button
func _ready() -> void:
noise.seed = 6060
noise.frequency = 0.011
noise.fractal_octaves = 4
_setup_environment()
road_shader_mat = WorldShaders.create_road_material()
water_shader_mat = WorldShaders.create_water_material()
terrain_shader_mat = WorldShaders.create_terrain_material()
grass_blade_mesh = WorldShaders.create_grass_mesh()
_setup_car()
_build_hud()
_update_chunks()
func _setup_environment() -> void:
sky_mat = ProceduralSkyMaterial.new()
sky_mat.sun_angle_max = 22.0
sky_mat.sun_curve = 0.09
var sky := Sky.new()
sky.sky_material = sky_mat
env = Environment.new()
env.background_mode = Environment.BG_SKY
env.sky = sky
env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
env.ambient_light_energy = 0.78
env.tonemap_mode = Environment.TONE_MAPPER_ACES
env.glow_enabled = true
env.glow_intensity = 0.55
env.glow_bloom = 0.20
env.fog_enabled = true
env.fog_density = 0.0032
var we := WorldEnvironment.new()
we.environment = env
add_child(we)
sun = DirectionalLight3D.new()
sun.shadow_enabled = true
sun.directional_shadow_max_distance = 180.0
add_child(sun)
cam = Camera3D.new()
cam.fov = 62.0
cam.far = 480.0
add_child(cam)
func _setup_car() -> void:
car_root = Node3D.new()
car_body = Node3D.new()
car_root.add_child(car_body)
add_child(car_root)
if ResourceLoader.exists("res://assets/car.glb"):
var packed: PackedScene = load("res://assets/car.glb")
car_body.add_child(packed.instantiate())
else:
var parts := CarBuilder.build(car_body)
wheels = parts["wheels"]
front_pivots = parts["front_pivots"]
brake_mat = parts["brake_mat"]
head_l = _make_headlight(Vector3(-0.66, 0.62, -2.42))
head_r = _make_headlight(Vector3(0.66, 0.62, -2.42))
car_body.add_child(head_l)
car_body.add_child(head_r)
func _make_headlight(pos: Vector3) -> SpotLight3D:
var s := SpotLight3D.new()
s.position = pos
s.light_color = Color(0.95, 0.97, 1.0)
s.spot_range = 80.0
s.spot_angle = 40.0
s.light_energy = 4.5
return s
func _sample_road(s: float) -> Dictionary:
var x := sin(s * 0.0080) * 34.0 + sin(s * 0.0185 + 1.1) * 12.0
var y := maxf(0.5, sin(s * 0.0095 + 0.4) * 6.5 + sin(s * 0.022) * 2.2)
var z := -s
var nx := sin((s + 1.0) * 0.0080) * 34.0 + sin((s + 1.0) * 0.0185 + 1.1) * 12.0
var ny := maxf(0.5, sin((s + 1.0) * 0.0095 + 0.4) * 6.5 + sin((s + 1.0) * 0.022) * 2.2)
var tangent := Vector3(nx - x, ny - y, -1.0).normalized()
var right := tangent.cross(Vector3.UP).normalized()
var cyc := fposmod(s, 540.0)
var kind := "normal"
if cyc >= 200.0 and cyc <= 280.0:
kind = "bridge"
elif cyc >= 390.0 and cyc <= 445.0:
kind = "tunnel"
return {"pos": Vector3(x, y, z), "tangent": tangent, "right": right, "kind": kind}
func _terrain_h(wx: float, wz: float, lat: float) -> float:
if lat > 14.0:
var beach := lerpf(0.25, -2.5, clampf((lat - 14.0) / 30.0, 0.0, 1.0))
return beach + noise.get_noise_2d(wx, wz) * 1.2
return noise.get_noise_2d(wx, wz) * 22.0 + 5.8
func _build_chunk(idx: int) -> void:
var root := Node3D.new()
var b: Dictionary = BIOMES[biome_idx]
var samples := []
for i in range(LEN_SEGS + 1):
samples.append(_sample_road(idx * CHUNK_LEN + (float(i) / LEN_SEGS) * CHUNK_LEN))
var st := SurfaceTool.new()
st.begin(Mesh.PRIMITIVE_TRIANGLES)
st.set_smooth_group(0)
var grid := []
for r in range(LEN_SEGS + 1):
var rs: Dictionary = samples[r]
var row := []
for c in range(CROSS_SEGS + 1):
var lat := ((float(c) / CROSS_SEGS) * 2.0 - 1.0) * HALF_WIDTH
var p: Vector3 = rs["pos"] + rs["right"] * lat
var dist := absf(lat)
var nat := _terrain_h(p.x, p.z, lat)
var rh: float = rs["pos"].y - 0.16
if rs["kind"] == "bridge":
rh = -2.0
elif rs["kind"] == "tunnel":
rh = rs["pos"].y - 0.2
var blend := smoothstep(ROAD_HW + 0.7, ROAD_HW + 18.0, dist)
var y := lerpf(rh, nat, blend)
var col: Color
if lat > 10.5:
col = b["grass"].lerp(b["sand"], clampf((lat - 10.5) / 14.0, 0.0, 1.0))
else:
col = b["grass"].lerp(b["rock"], clampf((dist - 24.0) / 38.0, 0.0, 1.0))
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
t_mesh.material_override = terrain_shader_mat
root.add_child(t_mesh)
var mid_s: Dictionary = samples[LEN_SEGS / 2]
var water_mesh := MeshInstance3D.new()
var w_plane := PlaneMesh.new()
w_plane.size = Vector2(200.0, CHUNK_LEN + 4.0)
w_plane.subdivide_width = 24
w_plane.subdivide_depth = 16
water_mesh.mesh = w_plane
water_mesh.material_override = water_shader_mat
water_mesh.position = Vector3(mid_s["pos"].x + 82.0, -0.65, mid_s["pos"].z)
root.add_child(water_mesh)
var rst := SurfaceTool.new()
rst.begin(Mesh.PRIMITIVE_TRIANGLES)
rst.set_smooth_group(0)
for i in range(LEN_SEGS):
var r0: Dictionary = samples[i]
var r1: Dictionary = samples[i + 1]
var l0: Vector3 = r0["pos"] - r0["right"] * ROAD_HW + Vector3(0, 0.04, 0)
var rr0: Vector3 = r0["pos"] + r0["right"] * ROAD_HW + Vector3(0, 0.04, 0)
var l1: Vector3 = r1["pos"] - r1["right"] * ROAD_HW + Vector3(0, 0.04, 0)
var rr1: Vector3 = r1["pos"] + r1["right"] * ROAD_HW + Vector3(0, 0.04, 0)
rst.set_uv(Vector2(0.0, 0.0)); rst.add_vertex(l0)
rst.set_uv(Vector2(0.0, 1.0)); rst.add_vertex(l1)
rst.set_uv(Vector2(1.0, 0.0)); rst.add_vertex(rr0)
rst.set_uv(Vector2(1.0, 0.0)); rst.add_vertex(rr0)
rst.set_uv(Vector2(0.0, 1.0)); rst.add_vertex(l1)
rst.set_uv(Vector2(1.0, 1.0)); rst.add_vertex(rr1)
rst.generate_normals()
var r_mesh := MeshInstance3D.new()
r_mesh.mesh = rst.commit()
r_mesh.material_override = road_shader_mat
root.add_child(r_mesh)
var mm := MultiMesh.new()
mm.transform_format = MultiMesh.TRANSFORM_3D
mm.mesh = grass_blade_mesh
mm.instance_count = 160
var rng := RandomNumberGenerator.new()
rng.seed = idx * 997 + 13
for g in range(160):
var seg_i := clampi(int(rng.randf() * LEN_SEGS), 0, LEN_SEGS - 1)
var rs_g: Dictionary = samples[seg_i]
var side_g := -1.0 if rng.randf() < 0.65 else 1.0
var lat_g := side_g * (ROAD_HW + rng.randf_range(1.2, 16.0))
var gp: Vector3 = rs_g["pos"] + rs_g["right"] * lat_g
gp.y = _terrain_h(gp.x, gp.z, lat_g)
if gp.y > 0.0 and rs_g["kind"] == "normal":
var xform := Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), gp)
mm.set_instance_transform(g, xform)
else:
mm.set_instance_transform(g, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
var grass_mm_inst := MultiMeshInstance3D.new()
grass_mm_inst.multimesh = mm
var g_mat := StandardMaterial3D.new()
g_mat.albedo_color = b["grass"].lightened(0.12)
g_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
grass_mm_inst.material_override = g_mat
root.add_child(grass_mm_inst)
var rail_mat := StandardMaterial3D.new()
rail_mat.albedo_color = Color(0.76, 0.78, 0.82)
rail_mat.metallic = 0.82
rail_mat.roughness = 0.24
var arch_mat := StandardMaterial3D.new()
arch_mat.albedo_color = Color(0.24, 0.26, 0.30)
var lamp_mat := StandardMaterial3D.new()
lamp_mat.albedo_color = Color(1.0, 0.45, 0.78)
lamp_mat.emission_enabled = true
lamp_mat.emission = Color(1.0, 0.38, 0.76)
lamp_mat.emission_energy_multiplier = 3.2
var trunk_mat := StandardMaterial3D.new()
trunk_mat.albedo_color = Color(0.42, 0.31, 0.21)
trunk_mat.roughness = 0.85
var palm_mat := StandardMaterial3D.new()
palm_mat.albedo_color = b["tree"]
palm_mat.roughness = 0.55
for i in range(0, LEN_SEGS, 4):
var rs: Dictionary = samples[i]
var yaw := atan2(-rs["tangent"].x, -rs["tangent"].z)
if rs["kind"] == "bridge":
for side_sign in [-1.0, 1.0]:
var rail := CarBuilder.box(Vector3(0.24, 0.80, 6.0), rail_mat, rs["pos"] + rs["right"] * side_sign * (ROAD_HW + 0.12) + Vector3(0, 0.42, 0))
rail.rotation.y = yaw
root.add_child(rail)
var pillar := CarBuilder.box(Vector3(1.5, 11.0, 1.5), arch_mat, rs["pos"] + Vector3(0, -5.5, 0))
pillar.rotation.y = yaw
root.add_child(pillar)
elif rs["kind"] == "tunnel":
var t_grp := Node3D.new()
t_grp.position = rs["pos"]
t_grp.rotation.y = yaw
t_grp.add_child(CarBuilder.box(Vector3(1.1, 6.4, 2.4), arch_mat, Vector3(-6.3, 3.1, 0)))
t_grp.add_child(CarBuilder.box(Vector3(1.1, 6.4, 2.4), arch_mat, Vector3(6.3, 3.1, 0)))
t_grp.add_child(CarBuilder.box(Vector3(13.8, 1.1, 2.6), arch_mat, Vector3(0, 6.5, 0)))
t_grp.add_child(CarBuilder.box(Vector3(2.4, 0.16, 0.4), lamp_mat, Vector3(0, 5.8, 0)))
root.add_child(t_grp)
elif rs["kind"] == "normal" and i % 8 == 0:
var side := 1.0 if ((idx + i) % 3 != 0) else -1.0
var off := ROAD_HW + 6.5 + float((i * 5 + idx * 3) % 12)
var tp: Vector3 = rs["pos"] + rs["right"] * side * off
tp.y = _terrain_h(tp.x, tp.z, side * off)
if tp.y > -0.2:
WorldShaders.spawn_highpoly_palm(root, tp, trunk_mat, palm_mat, float(idx + i))
var bird := CarBuilder.box(Vector3(1.5, 0.06, 0.28), StandardMaterial3D.new(), mid_s["pos"] + Vector3(8.0, 17.0, 0))
root.add_child(bird)
birds.append({"node": bird, "anchor": mid_s["pos"] + Vector3(8.0, 17.0, 0), "phase": float(idx)})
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
shader_time += dt
time_hours = fposmod(time_hours + dt * 0.05, 24.0)
var eff_gas := gas_in
var eff_brake := brake_in
var target_steer := steer_in
if autopilot:
target_steer = clampf(-lateral * 0.28, -0.55, 0.55)
eff_gas = 0.68 if speed < 25.0 else 0.12
eff_brake = 0.3 if speed > 27.0 else 0.0
steer = lerpf(steer, target_steer, minf(1.0, dt * 7.5))
speed = clampf(speed + (eff_gas * 15.0 - eff_brake * 22.0 - 0.15 * (speed / 12.0)) * dt, 0.0, 56.0)
dist_s += speed * dt
lateral = clampf(lateral + steer * speed * 0.32 * dt, -(ROAD_HW - 1.3), ROAD_HW - 1.3)
_update_chunks()
var rs := _sample_road(dist_s)
var car_pos: Vector3 = rs["pos"] + rs["right"] * lateral
car_root.position = car_pos
car_root.rotation.y = atan2(-rs["tangent"].x, -rs["tangent"].z)
car_body.rotation.x = lerpf(car_body.rotation.x, -eff_gas * 0.022 + eff_brake * 0.038, dt * 7.0)
car_body.rotation.z = lerpf(car_body.rotation.z, -steer * (speed / 56.0) * 0.06, dt * 7.0)
wheel_spin -= (speed / 0.39) * dt
for w in wheels:
w.rotation.x = wheel_spin
for fp in front_pivots:
fp.rotation.y = -steer * 0.42
if brake_mat:
brake_mat.emission_energy_multiplier = 6.0 if eff_brake > 0.1 else 2.4
var angle := ((time_hours - 6.0) / 12.0) * PI
var elev := sin(angle)
var is_night := elev < 0.08 or biome_idx == 3
sun.rotation_degrees = Vector3(-maxf(6.0, rad_to_deg(asin(clampf(elev, -1.0, 1.0)))), 44.0, 0.0)
sun.light_energy = 0.20 if is_night else 0.60 + elev * 1.15
sun.light_color = Color(1.0, 0.78, 0.62) if elev < 0.35 else Color(1.0, 0.96, 0.90)
var b: Dictionary = BIOMES[biome_idx]
sky_mat.sky_top_color = Color(0.04, 0.04, 0.12) if is_night else b["sky"]
sky_mat.sky_horizon_color = b["horizon"]
env.fog_light_color = b["horizon"]
var w_name: String = WEATHERS[weather_idx]
env.fog_density = 0.0090 if w_name == "Mist" else (0.0068 if w_name == "Rain" else 0.0032)
road_shader_mat.set_shader_parameter("wetness", 1.0 if w_name == "Rain" else 0.0)
water_shader_mat.set_shader_parameter("time_sec", shader_time)
water_shader_mat.set_shader_parameter("deep_color", b["water"])
head_l.light_energy = 6.5 if is_night else 1.8
head_r.light_energy = 6.5 if is_night else 1.8
for entry in birds:
if is_instance_valid(entry["node"]):
entry["phase"] += dt * 0.55
var ph: float = entry["phase"]
entry["node"].position = entry["anchor"] + Vector3(cos(ph) * 11.0, sin(ph * 1.6) * 1.4, sin(ph) * 11.0)
entry["node"].rotation.y = -ph
var mode: String = CAM_MODES[cam_idx]
if mode == "Chase":
car_body.visible = true
cam.position = cam.position.lerp(car_pos - rs["tangent"] * 7.6 + Vector3(0, 2.75, 0), minf(1.0, dt * 7.5))
cam.look_at(car_pos + rs["tangent"] * 14.0 + Vector3(0, 0.95, 0), Vector3.UP)
elif mode == "Hood":
car_body.visible = true
cam.position = car_pos + rs["tangent"] * 0.85 + Vector3(0, 1.18, 0)
cam.look_at(car_pos + rs["tangent"] * 26.0 + Vector3(0, 0.85, 0), Vector3.UP)
else:
car_body.visible = true
var orbit := Vector3(sin(shader_time * 0.35) * 6.5, 2.3, cos(shader_time * 0.35) * 6.5)
cam.position = cam.position.lerp(car_pos + orbit, minf(1.0, dt * 3.0))
cam.look_at(car_pos + Vector3(0, 0.85, 0), Vector3.UP)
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
top.offset_left = -540
top.offset_right = -18
top.offset_top = 16
cl.add_child(top)
btn_auto = _mk_btn("Auto: ON", func(): autopilot = !autopilot; btn_auto.text = "Auto: ON" if autopilot else "Auto: OFF")
btn_cam = _mk_btn("Chase", func(): cam_idx = (cam_idx + 1) % CAM_MODES.size(); btn_cam.text = CAM_MODES[cam_idx])
btn_biome = _mk_btn("Leonida Coast", func(): biome_idx = (biome_idx + 1) % BIOMES.size(); btn_biome.text = BIOMES[biome_idx]["name"]; _clear_chunks(); _update_chunks())
btn_weather = _mk_btn("Clear", func(): weather_idx = (weather_idx + 1) % WEATHERS.size(); btn_weather.text = WEATHERS[weather_idx])
for b in [btn_auto, btn_cam, btn_biome, btn_weather]:
top.add_child(b)
var info := VBoxContainer.new()
info.anchor_top = 1.0
info.anchor_bottom = 1.0
info.offset_left = 22
info.offset_top = -82
speed_label = Label.new()
speed_label.add_theme_font_size_override("font_size", 30)
meta_label = Label.new()
info.add_child(speed_label)
info.add_child(meta_label)
cl.add_child(info)
var pad := HBoxContainer.new()
pad.anchor_left = 1.0
pad.anchor_right = 1.0
pad.anchor_top = 1.0
pad.anchor_bottom = 1.0
pad.offset_left = -316
pad.offset_right = -20
pad.offset_top = -86
pad.offset_bottom = -18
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
b.custom_minimum_size = Vector2(66, 60)
b.button_down.connect(func(): cb.call(true))
b.button_up.connect(func(): cb.call(false))
return b