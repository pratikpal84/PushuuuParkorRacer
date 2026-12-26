extends Node3D
# Buttons sent by the Pushuuu Pad Racing layout (press F1 in game to check)
const GAS := 7
const BRAKE := 6
const DRIFT := 0
const NITRO := 2
const RESET := 3
const G := 18.0
var CARS := [
	{"n": "Rookie", "p": 0, "acc": 55.0, "drag": 1.15, "grip": 7.0, "nit": 1.0, "col": Color(0.9, 0.15, 0.2), "len": 4.2},
	{"n": "Sprint", "p": 500, "acc": 58.0, "drag": 1.1, "grip": 7.5, "nit": 1.1, "col": Color(0.1, 0.6, 1.0), "len": 4.3},
	{"n": "Racer", "p": 1400, "acc": 62.0, "drag": 1.05, "grip": 8.0, "nit": 1.25, "col": Color(1.0, 0.8, 0.1), "len": 4.4},
	{"n": "Phantom", "p": 3000, "acc": 66.0, "drag": 1.0, "grip": 8.5, "nit": 1.4, "col": Color(0.7, 0.2, 1.0), "len": 4.6},
	{"n": "Titan", "p": 6000, "acc": 70.0, "drag": 0.95, "grip": 9.0, "nit": 1.6, "col": Color(0.1, 1.0, 0.5), "len": 4.8}]
const LEVELS := ["Neon Rooftops", "Sky Zigzag", "Mega Jump"]
var coins := 0
var owned: Array = [0]
var sel := 0
var unlocked := 0
var best := {}
var hq := false
var state := "menu"
var level := 0
var test := false
var frames := 0
var pieces: Array = []
var coin_nodes: Array = []
var checks: Array = []
var cp := 0
var finish_at := Vector2.ZERO
var min_y := 0.0
var tp := Vector2.ZERO
var th := 0.0
var ty := 0.0
var tw := 14.0
var world: Node3D
var menu_root: Node3D
var car: Node3D
var body: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var blob: MeshInstance3D
var flame: MeshInstance3D
var fronts: Array = []
var skids: Array = []
var skid_i := 0
var ui: CanvasLayer
var screen: Control
var hud_root: Control
var hud: Label
var popup: Label
var bar: ProgressBar
var pos := Vector3.ZERO
var vel := Vector2.ZERO
var vy := 0.0
var last_vy := 0.0
var ang := 0.0
var cam_ang := 0.0
var cam_y := 0.0
var pitch := 0.0
var grounded := true
var nitro := 1.0
var boosting := false
var speed := 0.0
var slip := 0.0
var t_run := 0.0
var count_t := 0.0
var coins_run := 0
var air_t := 0.0
var stunt := 0
var chain := 0.0
var bank := 0.0
var quiet := 0.0
var pop_t := 0.0
var gprev := 0
var shown := -1
var spin := 0.0
var debug := false
var env: Environment
var smoke: CPUParticles3D
var haze: MeshInstance3D
var probe: ReflectionProbe
var shafts: Node3D
var post_rect: ColorRect
var post_mat: ShaderMaterial
var wmat: ShaderMaterial
var noise_tex: NoiseTexture2D
var noise_n: NoiseTexture2D
var water_age := 99.0
var fol: Array = []

# ---------- setup ----------
func _ready() -> void:
	test = OS.get_cmdline_user_args().has("--selftest")
	make_noise()
	if not test:
		load_game()
	build_env()
	build_city()
	car = Node3D.new()
	add_child(car)
	cam = Camera3D.new()
	cam.far = 3000
	cam.fov = 68
	add_child(cam)
	blob = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.6
	bm.bottom_radius = 1.6
	bm.height = 0.01
	blob.mesh = bm
	blob.material_override = mat(Color(0, 0, 0))
	add_child(blob)
	for i in 120:
		skids.append(box(self, Vector3(0.35, 0.01, 0.9), Vector3(0, -50, 0), Color(0.02, 0.02, 0.03)))
	menu_root = Node3D.new()
	add_child(menu_root)
	var plat := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 6.0
	pc.bottom_radius = 6.0
	pc.height = 0.6
	plat.mesh = pc
	plat.material_override = mat(Color(0.08, 0.09, 0.14))
	plat.position.y = -0.3
	menu_root.add_child(plat)
	var ring := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 6.2
	rc.bottom_radius = 6.2
	rc.height = 0.5
	ring.mesh = rc
	ring.material_override = mat(Color(0.1, 0.9, 1.0), true)
	ring.position.y = -0.35
	menu_root.add_child(ring)
	build_ui()
	build_fx()
	apply_quality()
	go_home()
	if test:
		coins = 99999
		show_levels()
		show_garage()
		start_level(0)

func mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.6
	return m

func box(parent: Node3D, size: Vector3, at: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c, glow)
	mi.position = at
	parent.add_child(mi)
	return mi

func yaw(a: float) -> float:
	return atan2(-cos(a), -sin(a))

func build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.04, 0.03, 0.2)
	sm.sky_horizon_color = Color(0.95, 0.4, 0.55)
	sm.ground_horizon_color = Color(0.95, 0.4, 0.55)
	sm.ground_bottom_color = Color(0.05, 0.03, 0.12)
	var sky := Sky.new()
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.5, 0.22, 0.42)
	env.fog_density = 0.0022
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.2
	env.glow_intensity = 0.8
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, -60, 0)
	sun.light_color = Color(1.0, 0.78, 0.7)
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

func apply_quality() -> void:
	sun.shadow_enabled = hq
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if hq else DirectionalLight3D.SHADOW_ORTHOGONAL
	get_viewport().msaa_3d = Viewport.MSAA_2X if hq else Viewport.MSAA_DISABLED
	env.glow_enabled = hq
	post_rect.visible = hq
	shafts.visible = hq
	if probe:
		probe.visible = hq
		probe.update_mode = ReflectionProbe.UPDATE_ALWAYS if hq else ReflectionProbe.UPDATE_ONCE

func make_noise() -> void:
	noise_tex = NoiseTexture2D.new()
	noise_tex.noise = FastNoiseLite.new()
	noise_tex.seamless = true
	noise_tex.width = 256
	noise_tex.height = 256
	noise_n = NoiseTexture2D.new()
	noise_n.noise = FastNoiseLite.new()
	noise_n.seamless = true
	noise_n.as_normal_map = true
	noise_n.bump_strength = 4.0
	noise_n.width = 256
	noise_n.height = 256

func paint_mat(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://paint.gdshader")
	m.set_shader_parameter("base_color", c)
	return m

func pbox(parent: Node3D, size: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var mi := box(parent, size, at, c)
	mi.material_override = paint_mat(c)
	return mi

func road_mat(hw: float, Ls: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.21, 0.27)
	m.albedo_texture = noise_tex
	m.roughness = 0.55
	m.metallic = 0.25
	m.normal_enabled = true
	m.normal_texture = noise_n
	m.normal_scale = 0.6
	m.heightmap_enabled = true
	m.heightmap_texture = noise_tex
	m.heightmap_scale = 0.6
	m.uv1_scale = Vector3(hw / 3.0, Ls / 6.0, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func build_fx() -> void:
	var pl := CanvasLayer.new()
	pl.layer = 1
	add_child(pl)
	ui.layer = 2
	post_rect = ColorRect.new()
	post_rect.size = Vector2(1280, 720)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://post.gdshader")
	post_rect.material = post_mat
	pl.add_child(post_rect)
	shafts = Node3D.new()
	add_child(shafts)
	for i in 6:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(36, 520)
		qm.center_offset = Vector3(0, -260, 0)
		q.mesh = qm
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shafts.gdshader")
		q.material_override = sm
		q.rotation_degrees.z = -35 + i * 14
		q.position.x = (i - 2.5) * 20
		shafts.add_child(q)

func make_foliage() -> void:
	if fol.is_empty():
		return
	var tm := CylinderMesh.new()
	tm.top_radius = 0.15
	tm.bottom_radius = 0.25
	tm.height = 2.4
	var cm := SphereMesh.new()
	cm.radius = 1.9
	cm.height = 3.8
	var pm := CylinderMesh.new()
	pm.top_radius = 1.4
	pm.bottom_radius = 1.2
	pm.height = 0.3
	var leaf := mat(Color(0.12, 0.55, 0.2))
	leaf.backlight_enabled = true
	leaf.backlight = Color(0.6, 0.8, 0.25)
	leaf.roughness = 0.9
	for part in [[tm, 1.2, mat(Color(0.3, 0.18, 0.1))], [cm, 3.6, leaf], [pm, 0.0, mat(Color(0.1, 0.9, 1.0), true)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = fol.size()
		for i in fol.size():
			var sc: float = fol[i].s
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), fol[i].p + Vector3(0, part[1] * sc, 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = part[2]
		world.add_child(mmi)

func splash() -> void:
	water_age = 0.0
	wmat.set_shader_parameter("rip_c", Vector2(pos.x, pos.z))
	puff(Vector3(pos.x, -23.0, pos.z))

func build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = 450
	for i in 450:
		var w := rng.randf_range(12, 34)
		var top := -14.0 - rng.randf() * 28.0
		var h := top + 90.0
		var p := Vector3(rng.randf_range(-250, 1100), top - h / 2.0, rng.randf_range(-700, 700))
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(w, h, w)), p))
		mm.set_instance_color(i, Color.from_hsv(rng.randf_range(0.55, 0.85), 0.6, rng.randf_range(0.15, 0.4)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	add_child(mi)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	floor_mi.mesh = pm
	floor_mi.material_override = mat(Color(0.03, 0.02, 0.08))
	floor_mi.position = Vector3(400, -90, 0)
	add_child(floor_mi)
	var wm := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(1800, 1800)
	wpm.subdivide_width = 180
	wpm.subdivide_depth = 180
	wm.mesh = wpm
	wmat = ShaderMaterial.new()
	wmat.shader = load("res://water.gdshader")
	wmat.set_shader_parameter("noise_tex", noise_tex)
	wm.material_override = wmat
	wm.position = Vector3(400, -24, 0)
	add_child(wm)

func build_car(id: int) -> void:
	shown = id
	for c in car.get_children():
		c.queue_free()
	fronts.clear()
	body = Node3D.new()
	car.add_child(body)
	var d: Dictionary = CARS[id]
	var col: Color = d.col
	var L: float = d.len
	var dark := Color(0.06, 0.08, 0.14)
	pbox(body, Vector3(1.9, 0.5, L), Vector3(0, 0.55, 0), col)
	pbox(body, Vector3(1.7, 0.25, L * 0.35), Vector3(0, 0.85, -L * 0.2), col)
	box(body, Vector3(1.5, 0.45, L * 0.42), Vector3(0, 1.0, L * 0.08), dark)
	box(body, Vector3(2.0, 0.08, 0.6), Vector3(0, 1.2 + id * 0.03, L / 2.0 - 0.2), dark)
	box(body, Vector3(0.1, 0.35, 0.1), Vector3(0.6, 0.95, L / 2.0 - 0.2), dark)
	box(body, Vector3(0.1, 0.35, 0.1), Vector3(-0.6, 0.95, L / 2.0 - 0.2), dark)
	for s in [-1.0, 1.0]:
		box(body, Vector3(0.45, 0.16, 0.1), Vector3(s * 0.65, 0.65, -L / 2.0), Color(1, 1, 0.9), true)
		box(body, Vector3(0.45, 0.14, 0.1), Vector3(s * 0.65, 0.65, L / 2.0), Color(1, 0.1, 0.1), true)
	box(body, Vector3(1.75, 0.05, L * 0.85), Vector3(0, 0.2, 0), col, true)
	flame = box(body, Vector3(0.5, 0.4, 1.6), Vector3(0, 0.6, L / 2.0 + 0.8), Color(1, 0.6, 0.1), true)
	for sx in [-1.0, 1.0]:
		for sz in [-L * 0.33, L * 0.33]:
			var pivot := Node3D.new()
			pivot.position = Vector3(sx * 1.05, 0.38, sz)
			car.add_child(pivot)
			for k in 2:
				var w := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.38 - k * 0.14
				cm.bottom_radius = cm.top_radius
				cm.height = 0.36 + k * 0.04
				w.mesh = cm
				w.rotation_degrees.z = 90
				w.material_override = mat(Color(0.04, 0.04, 0.05) if k == 0 else Color(0.8, 0.8, 0.9))
				pivot.add_child(w)
			if sz < 0:
				fronts.append(pivot)
	smoke = CPUParticles3D.new()
	smoke.amount = 36
	smoke.lifetime = 1.1
	smoke.emitting = false
	smoke.position = Vector3(0, 0.5, L / 2.0 + 0.3)
	smoke.direction = Vector3(0, 0.25, 1)
	smoke.spread = 18.0
	smoke.initial_velocity_min = 3.0
	smoke.initial_velocity_max = 6.0
	smoke.gravity = Vector3(0, 1.5, 0)
	smoke.scale_amount_min = 1.6
	smoke.scale_amount_max = 3.4
	var qm := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	sm.albedo_texture = gt
	qm.material = sm
	smoke.mesh = qm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.85, 0.9, 0.6))
	ramp.set_color(1, Color(0.6, 0.6, 0.7, 0.0))
	smoke.color_ramp = ramp
	car.add_child(smoke)
	haze = MeshInstance3D.new()
	var hq_mesh := QuadMesh.new()
	hq_mesh.size = Vector2(6, 6)
	haze.mesh = hq_mesh
	var hm := ShaderMaterial.new()
	hm.shader = load("res://haze.gdshader")
	hm.set_shader_parameter("noise_tex", noise_tex)
	haze.material_override = hm
	haze.position = Vector3(0, 1.0, L / 2.0 + 3.5)
	haze.visible = false
	car.add_child(haze)
	probe = ReflectionProbe.new()
	probe.size = Vector3(80, 50, 80)
	probe.position = Vector3(0, 2.0, 0)
	probe.visible = hq
	probe.update_mode = ReflectionProbe.UPDATE_ALWAYS if hq else ReflectionProbe.UPDATE_ONCE
	car.add_child(probe)

# ---------- save ----------
func load_game() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		coins = cf.get_value("g", "coins", 0)
		owned = cf.get_value("g", "owned", [0])
		sel = cf.get_value("g", "sel", 0)
		unlocked = cf.get_value("g", "unlocked", 0)
		best = cf.get_value("g", "best", {})
		hq = cf.get_value("g", "hq", false)

func save_game() -> void:
	if test:
		return
	var cf := ConfigFile.new()
	cf.set_value("g", "coins", coins)
	cf.set_value("g", "owned", owned)
	cf.set_value("g", "sel", sel)
	cf.set_value("g", "unlocked", unlocked)
	cf.set_value("g", "best", best)
	cf.set_value("g", "hq", hq)
	cf.save("user://save.cfg")

# ---------- level building ----------
func add_piece(c: Vector2, a: float, hl: float, hw: float, h0: float, h1: float, kind: int) -> void:
	pieces.append({"c": c, "a": a, "hl": hl, "hw": hw, "h0": h0, "h1": h1, "k": kind})
	var L := hl * 2.0
	var dh := h1 - h0
	var piv := Node3D.new()
	piv.position = Vector3(c.x, (h0 + h1) / 2.0, c.y)
	piv.rotation = Vector3(atan2(dh, L), yaw(a), 0)
	world.add_child(piv)
	var Ls := sqrt(L * L + dh * dh)
	var ec: Color = [Color(0.1, 0.9, 1.0), Color(1.0, 0.5, 0.1), Color(0.2, 1.0, 0.5), Color(0.1, 0.9, 1.0), Color(1.0, 1.0, 1.0)][kind]
	box(piv, Vector3(hw * 2.0, 1.2, Ls), Vector3(0, -0.6, 0), Color(0.09, 0.1, 0.16)).material_override = road_mat(hw, Ls)
	for s in [-1.0, 1.0]:
		box(piv, Vector3(0.35, 0.14, Ls), Vector3(s * (hw - 0.2), 0.03, 0), ec, true)
	if kind == 0:
		box(piv, Vector3(0.25, 0.04, Ls), Vector3(0, 0.02, 0), Color(0.5, 0.5, 0.6))
	if kind == 1:
		box(piv, Vector3(hw * 2.0 - 1.0, 0.04, Ls), Vector3(0, 0.02, 0), Color(0.25, 0.14, 0.08))
	if kind == 2:
		box(piv, Vector3(hw * 1.4, 0.06, Ls * 0.9), Vector3(0, 0.03, 0), ec, true)
	if kind == 4:
		box(piv, Vector3(hw * 2.0 - 0.6, 0.05, Ls), Vector3(0, 0.03, 0), Color(0.15, 0.7, 0.3), true)
	min_y = minf(min_y, minf(h0, h1))

func dirv() -> Vector2:
	return Vector2(cos(th), sin(th))

func add_coin(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 0.7
	cm.height = 0.12
	mi.mesh = cm
	mi.rotation_degrees.x = 90
	mi.material_override = mat(Color(1.0, 0.8, 0.1), true)
	n.add_child(mi)
	world.add_child(n)
	coin_nodes.append({"n": n})

func straight(len: float, dh := 0.0, kind := 0) -> void:
	var d := dirv()
	add_piece(tp + d * len / 2.0, th, len / 2.0, tw / 2.0, ty, ty + dh, kind)
	if kind == 0:
		for k in range(1, int(len / 7.0)):
			var f := k * 7.0 / len
			add_coin(Vector3(tp.x + d.x * k * 7.0, ty + dh * f + 1.4, tp.y + d.y * k * 7.0))
	if kind == 0 and len >= 24.0:
		for k in range(1, int(len / 14.0)):
			var sd := 1.0 if k % 2 == 0 else -1.0
			var cpt := tp + d * (k * 14.0)
			var nv := Vector2(-d.y, d.x) * sd * (tw / 2.0 + 3.2)
			fol.append({"p": Vector3(cpt.x + nv.x, ty + dh * (k * 14.0 / len), cpt.y + nv.y), "s": 0.9 + 0.15 * (k % 4)})
	tp += d * len
	ty += dh

func ramp(len: float, dh: float) -> void:
	straight(len, dh, 1)

func boost(len: float) -> void:
	straight(len, 0.0, 2)

func gap(len: float) -> void:
	var d := dirv()
	for k in range(1, 4):
		var f := k / 4.0
		add_coin(Vector3(tp.x + d.x * len * f, ty + 2.5 + 3.0 * sin(PI * f), tp.y + d.y * len * f))
	tp += d * len

func turn(deg: float) -> void:
	add_piece(tp + dirv() * tw / 2.0, th, tw / 2.0, tw / 2.0, ty, ty, 3)
	tp += dirv() * tw / 2.0
	th += deg_to_rad(deg)
	tp += dirv() * tw / 2.0

func arch(c: Color) -> void:
	var d := dirv()
	var piv := Node3D.new()
	piv.position = Vector3(tp.x, ty, tp.y)
	piv.rotation.y = yaw(th)
	world.add_child(piv)
	box(piv, Vector3(0.6, 8.0, 0.6), Vector3(-tw / 2.0, 4.0, 0), c, true)
	box(piv, Vector3(0.6, 8.0, 0.6), Vector3(tw / 2.0, 4.0, 0), c, true)
	box(piv, Vector3(tw, 0.8, 0.6), Vector3(0, 8.0, 0), c, true)

func check() -> void:
	checks.append({"p": Vector3(tp.x, ty, tp.y), "a": th})
	arch(Color(1.0, 0.2, 0.8))

func finish() -> void:
	straight(18.0, 0.0, 4)
	finish_at = tp - dirv() * 9.0
	arch(Color(0.2, 1.0, 0.4))

func build_level(i: int) -> void:
	pieces.clear()
	coin_nodes.clear()
	checks.clear()
	fol.clear()
	min_y = 0.0
	tp = Vector2.ZERO
	th = 0.0
	ty = 0.0
	tw = [16.0, 13.5, 11.0][i]
	check()
	match i:
		0:
			straight(60); check(); ramp(16, 3); gap(20); straight(55); boost(20); straight(20); check()
			turn(80); straight(50); ramp(16, 3); gap(22); straight(55, -3); check()
			turn(-80); straight(40); boost(20); ramp(16, 3.5); gap(24); straight(55); finish()
		1:
			straight(50); boost(20); ramp(16, 3.5); gap(22); straight(50); turn(90); straight(30)
			ramp(16, 3.5); gap(22); straight(50); check(); turn(-90); straight(30); boost(20)
			ramp(16, 4); gap(26); straight(50); turn(90); straight(30); ramp(16, 4); gap(26); straight(55)
			check(); turn(-90); straight(30); ramp(16, 4); gap(28); straight(55); finish()
		2:
			straight(40); boost(24); ramp(16, 4); gap(28); straight(45, 2); turn(90); straight(26); boost(20)
			ramp(16, 4); gap(30); straight(45); check(); turn(90); straight(26); ramp(16, 4); gap(30)
			straight(45, -3); turn(-90); straight(26); boost(24); ramp(16, 4.5); gap(32); straight(45)
			check(); turn(-90); straight(24); boost(20); ramp(16, 4.5); gap(34); straight(50); finish()
	make_foliage()

func surf(p: Vector2, maxy: float) -> Dictionary:
	var out := {}
	for q in pieces:
		var d: Vector2 = p - q.c
		var f := Vector2(cos(q.a), sin(q.a))
		var u := d.dot(f)
		if absf(u) > q.hl or absf(d.dot(Vector2(-f.y, f.x))) > q.hw:
			continue
		var h: float = lerpf(q.h0, q.h1, (u + q.hl) / (2.0 * q.hl))
		if h <= maxy:
			if not out.has("h") or h > out.h:
				out["h"] = h
				out["s"] = (q.h1 - q.h0) / (2.0 * q.hl)
				out["k"] = q.k
		elif h <= pos.y + 4.0:
			out["wall"] = true
	return out

# ---------- game flow ----------
func clear_world() -> void:
	if world:
		world.queue_free()
		world = null
	coin_nodes.clear()
	pieces.clear()

func start_level(i: int) -> void:
	level = i
	clear_world()
	world = Node3D.new()
	add_child(world)
	build_level(i)
	menu_root.visible = false
	if shown != sel:
		build_car(sel)
	car.position = Vector3.ZERO
	cp = 0
	t_run = 0.0
	coins_run = 0
	stunt = 0
	chain = 0.0
	bank = 0.0
	nitro = 1.0
	pos = Vector3(0, 0, 0)
	vel = Vector2.ZERO
	vy = 0.0
	ang = 0.0
	cam_ang = 0.0
	cam_y = 0.0
	grounded = true
	count_t = 3.0
	state = "count"
	new_screen()
	hud_root.visible = true

func respawn() -> void:
	var c: Dictionary = checks[cp]
	pos = c.p + Vector3(0, 1.0, 0)
	ang = c.a
	cam_ang = ang
	vel = Vector2(cos(ang), sin(ang)) * 14.0
	vy = 0.0
	last_vy = 0.0
	grounded = false
	popup_msg("Respawn")

func popup_msg(t: String) -> void:
	popup.text = t
	pop_t = 1.4

func go_home() -> void:
	state = "menu"
	clear_world()
	menu_root.visible = true
	hud_root.visible = false
	if shown != sel:
		build_car(sel)
	show_home()

func fmt(v: float) -> String:
	return "--" if v < 0.0 else "%d:%05.2f" % [int(v / 60.0), fposmod(v, 60.0)]

func finish_level() -> void:
	state = "result"
	var drift_pts := int(bank + chain) / 25
	var earn := coins_run + stunt + drift_pts + 100 + level * 50
	coins += earn
	var key := str(level)
	var old: float = best.get(key, -1.0)
	var is_best := old < 0.0 or t_run < old
	if is_best:
		best[key] = t_run
	unlocked = maxi(unlocked, mini(level + 1, 2))
	save_game()
	hud_root.visible = false
	var s := new_screen()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(1280, 720)
	s.add_child(shade)
	lbl(s, "LEVEL COMPLETE", Vector2(400, 90), 60, Color(0.3, 1.0, 0.5))
	lbl(s, "Time  %s%s" % [fmt(t_run), "   NEW BEST!" if is_best else ""], Vector2(430, 200), 34)
	lbl(s, "Coins collected  +%d\nStunts  +%d\nDrifting  +%d\nFinish bonus  +%d" % [coins_run, stunt, drift_pts, 100 + level * 50], Vector2(430, 260), 30, Color(1, 0.85, 0.2))
	lbl(s, "TOTAL COINS  %d  (+%d)" % [coins, earn], Vector2(430, 430), 36, Color(1, 0.85, 0.2))
	var y := 500.0
	if level < 2:
		btn(s, "NEXT LEVEL", Vector2(430, y), Vector2(420, 60), func(): start_level(level + 1))
		y += 70.0
	btn(s, "RETRY", Vector2(430, y), Vector2(200, 60), func(): start_level(level))
	btn(s, "HOME", Vector2(650, y), Vector2(200, 60), go_home)

# ---------- UI ----------
func build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud_root = Control.new()
	hud_root.visible = false
	ui.add_child(hud_root)
	hud = lbl(hud_root, "", Vector2(24, 14), 28)
	popup = lbl(hud_root, "", Vector2(520, 110), 56, Color(1, 0.9, 0.3))
	bar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.position = Vector2(24, 170)
	bar.size = Vector2(240, 16)
	hud_root.add_child(bar)

func new_screen() -> Control:
	if screen:
		screen.queue_free()
	screen = Control.new()
	ui.add_child(screen)
	return screen

func sbox(c: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(12)
	return s

func lbl(p: Control, t: String, at: Vector2, fs := 28, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.position = at
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	p.add_child(l)
	return l

func btn(p: Control, t: String, at: Vector2, sz: Vector2, cb: Callable, en := true) -> Button:
	var b := Button.new()
	b.text = t
	b.position = at
	b.size = sz
	b.disabled = not en
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_stylebox_override("normal", sbox(Color(0.04, 0.05, 0.15, 0.85), Color(0.1, 0.9, 1.0)))
	b.add_theme_stylebox_override("hover", sbox(Color(0.1, 0.3, 0.5, 0.95), Color(1.0, 0.3, 0.8)))
	b.add_theme_stylebox_override("pressed", sbox(Color(0.3, 0.1, 0.4, 0.95), Color(1.0, 0.8, 0.2)))
	b.add_theme_stylebox_override("focus", sbox(Color(0.1, 0.3, 0.5, 0.95), Color(1.0, 0.3, 0.8)))
	b.add_theme_stylebox_override("disabled", sbox(Color(0.1, 0.1, 0.1, 0.6), Color(0.3, 0.3, 0.3)))
	b.pressed.connect(cb)
	p.add_child(b)
	return b

func head(s: Control, title: String) -> void:
	lbl(s, title, Vector2(60, 30), 46, Color(0.2, 0.95, 1.0))
	lbl(s, "COINS  %d" % coins, Vector2(940, 38), 34, Color(1, 0.85, 0.2))

func show_home() -> void:
	var s := new_screen()
	lbl(s, "PUSHUUU", Vector2(70, 50), 90, Color(0.2, 0.95, 1.0))
	lbl(s, "PARKOUR RACER", Vector2(74, 150), 54, Color(1.0, 0.35, 0.8))
	lbl(s, "COINS  %d" % coins, Vector2(940, 38), 34, Color(1, 0.85, 0.2))
	btn(s, "PLAY", Vector2(80, 270), Vector2(340, 70), show_levels)
	btn(s, "GARAGE", Vector2(80, 355), Vector2(340, 70), show_garage)
	btn(s, "GRAPHICS: " + ("HIGH" if hq else "LOW"), Vector2(80, 440), Vector2(340, 70), func():
		hq = not hq
		apply_quality()
		save_game()
		show_home())
	btn(s, "QUIT", Vector2(80, 525), Vector2(340, 70), func(): get_tree().quit())
	lbl(s, "Tilt your phone to steer. Collect coins, jump the gaps, buy faster cars.", Vector2(80, 650), 22)

func show_levels() -> void:
	var s := new_screen()
	head(s, "SELECT LEVEL")
	for i in 3:
		var x := 80.0 + i * 380.0
		var ok := i <= unlocked
		btn(s, LEVELS[i] if ok else "LOCKED", Vector2(x, 260), Vector2(340, 160), func(): start_level(i), ok)
		lbl(s, "Level %d" % (i + 1), Vector2(x + 10, 220), 28)
		lbl(s, "Best  " + fmt(best.get(str(i), -1.0)), Vector2(x + 10, 430), 28, Color(1, 0.85, 0.2))
	btn(s, "BACK", Vector2(80, 600), Vector2(220, 60), go_home)

func show_garage() -> void:
	state = "menu"
	if shown != gprev:
		build_car(gprev)
	var s := new_screen()
	head(s, "GARAGE")
	var d: Dictionary = CARS[gprev]
	var has := owned.has(gprev)
	lbl(s, d.n, Vector2(760, 120), 56, d.col)
	var stats := [["ACCEL", d.acc / 100.0], ["TOP SPEED", d.acc / d.drag / 100.0], ["GRIP", d.grip / 10.0], ["NITRO", d.nit / 2.0]]
	for k in 4:
		lbl(s, stats[k][0], Vector2(760, 215 + k * 55), 24)
		var pb := ProgressBar.new()
		pb.max_value = 1.0
		pb.value = stats[k][1]
		pb.show_percentage = false
		pb.position = Vector2(930, 225 + k * 55)
		pb.size = Vector2(260, 18)
		s.add_child(pb)
	if has:
		btn(s, "SELECTED" if gprev == sel else "SELECT", Vector2(760, 470), Vector2(430, 64), func():
			sel = gprev
			save_game()
			show_garage(), gprev != sel)
	else:
		btn(s, "BUY  %d" % d.p, Vector2(760, 470), Vector2(430, 64), func():
			coins -= d.p
			owned.append(gprev)
			sel = gprev
			save_game()
			show_garage(), coins >= d.p)
	btn(s, "<", Vector2(60, 560), Vector2(100, 70), func():
		gprev = (gprev + CARS.size() - 1) % CARS.size()
		show_garage())
	btn(s, ">", Vector2(180, 560), Vector2(100, 70), func():
		gprev = (gprev + 1) % CARS.size()
		show_garage())
	btn(s, "BACK", Vector2(760, 580), Vector2(220, 60), func():
		gprev = sel
		go_home())

func show_pause() -> void:
	state = "pause"
	var s := new_screen()
	lbl(s, "PAUSED", Vector2(540, 150), 70)
	btn(s, "RESUME", Vector2(470, 270), Vector2(340, 64), resume)
	btn(s, "RESTART", Vector2(470, 350), Vector2(340, 64), func(): start_level(level))
	btn(s, "HOME", Vector2(470, 430), Vector2(340, 64), go_home)

func resume() -> void:
	state = "play"
	new_screen()

# ---------- play ----------
func puff(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 20
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -6, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	p.mesh = sm
	p.material_override = mat(Color(0.8, 0.8, 0.9))
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)

func physics(dt: float, steer: float, gas: bool, brake: bool, drift: bool, nit: bool) -> void:
	var cs: Dictionary = CARS[sel]
	var f := Vector2(cos(ang), sin(ang))
	var r := Vector2(-f.y, f.x)
	var vf := vel.dot(f)
	var vl := vel.dot(r)
	boosting = nit and gas and nitro > 0.0
	var acc := 0.0
	if gas and grounded:
		acc = cs.acc * (cs.nit * 1.8 if boosting else 1.0)
	nitro = maxf(0.0, nitro - dt * 0.35) if boosting else minf(1.0, nitro + dt * 0.06)
	vf += acc * dt
	if brake and grounded:
		vf -= (90.0 if vf > 0.0 else 35.0) * dt
	vf = maxf(vf, -15.0)
	var drag: float = (cs.drag + (0.5 if drift else 0.0)) if grounded else 0.12
	vf -= vf * drag * dt
	var grip: float = (1.6 if drift else cs.grip) if grounded else 0.25
	vl *= exp(-grip * dt)
	var turn := steer * 2.7 * minf(1.0, absf(vf) / 17.0) * (1.0 if vf >= 0.0 else -1.0) * (1.3 if drift else 1.0) * (1.0 if grounded else 0.35)
	ang += turn * dt
	f = Vector2(cos(ang), sin(ang))
	r = Vector2(-f.y, f.x)
	vel = f * vf + r * vl
	slip = absf(vl)
	speed = vel.length()
	var np := Vector2(pos.x, pos.z) + vel * dt
	var s := surf(np, pos.y + 0.6)
	if s.has("wall"):
		vel *= 0.2
		np = Vector2(pos.x, pos.z)
		s = surf(np, pos.y + 0.6)
	pos.x = np.x
	pos.z = np.y
	if grounded:
		if s.has("h") and pos.y - s.h <= 0.3:
			last_vy = clampf((s.h - pos.y) / dt, -25.0, 25.0)
			pos.y = s.h
			pitch = lerpf(pitch, atan(s.s), minf(1.0, dt * 10.0))
			if s.k == 2:
				vel += f * 90.0 * dt
		else:
			grounded = false
			vy = minf(last_vy, 10.0)
	else:
		vy -= G * dt
		pos.y += vy * dt
		air_t += dt
		pitch = lerpf(pitch, atan2(vy, maxf(speed, 1.0)) * 0.8, minf(1.0, dt * 3.0))
		if vy <= 0.0 and s.has("h") and pos.y <= s.h + 0.1:
			grounded = true
			pos.y = s.h
			if air_t > 0.6:
				stunt += int(air_t * 10.0)
				popup_msg("AIR %.1fs  +%d" % [air_t, int(air_t * 10.0)])
			if -vy > 6.0:
				puff(pos)
			air_t = 0.0
			vy = 0.0

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if test:
		dt = 1.0 / 60.0
	frames += 1
	water_age += dt
	wmat.set_shader_parameter("rip_age", water_age)
	var sdir := sun.global_transform.basis.z
	shafts.position = car.position + sdir * 500.0 + Vector3(0, 60, 0)
	shafts.look_at(car.position)
	if pop_t > 0.0:
		pop_t -= dt
		if pop_t <= 0.0:
			popup.text = ""
	if state == "menu":
		spin += dt * 0.8
		car.position = Vector3(0, 0.0, 0)
		car.rotation = Vector3(0, spin, 0)
		body.rotation = Vector3.ZERO
		flame.visible = false
		blob.position.y = -50
		cam.position = Vector3(8.5, 3.4, 9.5)
		cam.look_at(Vector3(0, 1.0, 0))
		return
	if state != "play" and state != "count":
		return
	for c in coin_nodes:
		c.n.rotation.y += 3.0 * dt
	var pads := Input.get_connected_joypads()
	var pad: int = pads[0] if pads.size() > 0 else -1
	var steer := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var gas := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var brake := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	var drift := Input.is_key_pressed(KEY_SPACE)
	var nit := Input.is_key_pressed(KEY_SHIFT)
	var rst := Input.is_key_pressed(KEY_R)
	if pad >= 0:
		var ax := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		if absf(ax) > 0.05:
			steer = ax
		gas = gas or Input.is_joy_button_pressed(pad, GAS)
		brake = brake or Input.is_joy_button_pressed(pad, BRAKE)
		drift = drift or Input.is_joy_button_pressed(pad, DRIFT)
		nit = nit or Input.is_joy_button_pressed(pad, NITRO)
		rst = rst or Input.is_joy_button_pressed(pad, RESET)
	if test:
		steer = 0.0
		gas = true
		nit = frames % 300 > 200
	if state == "count":
		count_t -= dt
		popup.text = str(ceili(count_t)) if count_t > 0.0 else "GO!"
		pop_t = 0.5
		gas = false
		if count_t <= 0.0:
			state = "play"
	elif rst:
		respawn()
	if state == "play":
		t_run += dt
		physics(dt, steer, gas, brake, drift, nit)
		if pos.y < -22.0:
			splash()
			respawn()
		for i in range(cp + 1, checks.size()):
			var c: Dictionary = checks[i]
			if Vector2(pos.x - c.p.x, pos.z - c.p.z).length() < 8.0:
				cp = i
				popup_msg("Checkpoint")
		for i in range(coin_nodes.size() - 1, -1, -1):
			var cn: Node3D = coin_nodes[i].n
			if cn.position.distance_to(pos + Vector3(0, 1, 0)) < 2.6:
				cn.queue_free()
				coin_nodes.remove_at(i)
				coins_run += 5
		if grounded and slip > 9.0 and speed > 20.0:
			chain += slip * dt * 0.1
			quiet = 0.0
			var f := Vector2(cos(ang), sin(ang))
			for s in [-0.9, 0.9]:
				var sp: Vector2 = Vector2(pos.x, pos.z) - f * 1.6 + Vector2(-f.y, f.x) * s
				var m: MeshInstance3D = skids[skid_i]
				skid_i = (skid_i + 1) % skids.size()
				m.position = Vector3(sp.x, pos.y + 0.07, sp.y)
				m.rotation.y = yaw(vel.angle())
		else:
			quiet += dt
			if quiet > 0.8:
				bank += chain
				chain = 0.0
		if Vector2(pos.x, pos.z).distance_to(finish_at) < 9.0 and grounded:
			finish_level()
			return
	car.position = pos
	car.rotation = Vector3(pitch, yaw(ang), 0)
	body.rotation.z = lerpf(body.rotation.z, steer * clampf(speed / 40.0, 0.0, 1.0) * 0.07, minf(1.0, dt * 6.0))
	flame.visible = boosting
	smoke.emitting = boosting or (grounded and slip > 9.0 and speed > 20.0)
	haze.visible = boosting
	post_mat.set_shader_parameter("blur", clampf((speed - 32.0) / 70.0, 0.0, 0.04))
	for w in fronts:
		w.rotation.y = -steer * 0.4
	var gs := surf(Vector2(pos.x, pos.z), pos.y + 0.3)
	blob.position = Vector3(pos.x, (gs.h + 0.08) if gs.has("h") else -50.0, pos.z)
	cam_ang = lerp_angle(cam_ang, ang, clampf(dt * (3.0 if slip < 4.0 else 1.8), 0.0, 1.0))
	cam_y = lerpf(cam_y, pos.y, clampf(dt * 5.0, 0.0, 1.0))
	var cf := Vector3(cos(cam_ang), 0, sin(cam_ang))
	var tgt := Vector3(pos.x, cam_y, pos.z)
	cam.position = tgt - cf * 9.5 + Vector3.UP * 3.8
	cam.look_at(Vector3(pos.x, pos.y + 1.0, pos.z) + cf * 4.0)
	cam.fov = lerpf(cam.fov, 68.0 + speed * 0.3 + (10.0 if boosting else 0.0), clampf(dt * 4.0, 0.0, 1.0))
	hud.text = "%d km/h\nTime %s\nCoins +%d   Stunts +%d\nDrift %d" % [int(speed * 3.6), fmt(t_run), coins_run, stunt, int(bank + chain)]
	if debug and pad >= 0:
		hud.text += "\naxes %+.2f %+.2f" % [Input.get_joy_axis(pad, 0), Input.get_joy_axis(pad, 1)]
		for b in 16:
			if Input.is_joy_button_pressed(pad, b):
				hud.text += " b" + str(b)
	bar.value = nitro
	if test and frames % 120 == 0:
		print("f ", frames, " st ", state, " pos ", pos.snapped(Vector3(0.1, 0.1, 0.1)), " ground ", grounded, " coins ", coins_run, " cp ", cp)
	if test and frames >= 1500:
		print("ok state ", state, " coins ", coins_run)
		get_tree().quit()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if state == "play":
					show_pause()
				elif state == "pause":
					resume()
			KEY_F1:
				debug = not debug
			KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
