extends Node3D

const WEAPON_SKINS = [
	{"name": "Hitam Klasik", "c": Color(0.1, 0.1, 0.1), "m": 0.6},
	{"name": "Emas Sultan", "c": Color(1.0, 0.78, 0.2), "m": 1.0},
	{"name": "Neon Biru", "c": Color(0.1, 0.6, 1.0), "m": 0.3},
	{"name": "Merah Api", "c": Color(0.9, 0.1, 0.05), "m": 0.4},
	{"name": "Hijau Camo", "c": Color(0.25, 0.4, 0.2), "m": 0.1},
	{"name": "Ungu Galaxy", "c": Color(0.5, 0.2, 0.9), "m": 0.7},
]
const CHAR_SKINS = [
	{"name": "Pasukan Elit", "a": Color(0.15, 0.2, 0.35), "b": Color(0.85, 0.7, 0.55)},
	{"name": "Teroris Merah", "a": Color(0.6, 0.1, 0.1), "b": Color(0.3, 0.2, 0.15)},
	{"name": "Ninja Hitam", "a": Color(0.05, 0.05, 0.05), "b": Color(0.9, 0.75, 0.6)},
	{"name": "Hutan Camo", "a": Color(0.25, 0.4, 0.2), "b": Color(0.7, 0.55, 0.4)},
	{"name": "Gurun", "a": Color(0.75, 0.6, 0.35), "b": Color(0.5, 0.35, 0.25)},
	{"name": "Cyber Neon", "a": Color(0.1, 0.8, 0.9), "b": Color(0.9, 0.2, 0.7)},
]
const MAG := 30

var player: CharacterBody3D
var cam: Camera3D
var gun: Node3D
var hp := 100
var ammo := MAG
var reloading := false
var fire_cd := 0.0
var kills := 0
var deaths := 0
var alive := true
var yaw := 0.0
var pitch := 0.0
var weapon_skin := 0
var char_skin := -1
var playing := false
var touches := {}
var move_vec := Vector2.ZERO
var fire_held := false
var jump_req := false
var hit_t := 0.0
var flash_a := 0.0

var ui: CanvasLayer
var menu: ColorRect
var hud: Control
var feed: VBoxContainer
var lbl: Label
var flash: ColorRect
var btn_w: Button
var btn_c: Button

func _ready() -> void:
	randomize()
	build_world()
	build_player()
	for i in 6:
		spawn_bot(i)
	build_ui()
	apply_weapon_skin()

# ---------- DUNIA ----------
func mat(c: Color, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.5
	return m

func add_box(pos: Vector3, size: Vector3, col: Color) -> void:
	var b := StaticBody3D.new()
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat(col, 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(m)
	b.add_child(cs)
	b.position = pos
	add_child(b)

func build_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.ambient_light_energy = 0.7
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	add_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80), Color(0.4, 0.45, 0.4))
	add_box(Vector3(0, 2, -40), Vector3(80, 4, 1), Color(0.5, 0.5, 0.55))
	add_box(Vector3(0, 2, 40), Vector3(80, 4, 1), Color(0.5, 0.5, 0.55))
	add_box(Vector3(-40, 2, 0), Vector3(1, 4, 80), Color(0.5, 0.5, 0.55))
	add_box(Vector3(40, 2, 0), Vector3(1, 4, 80), Color(0.5, 0.5, 0.55))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 18:
		var s := Vector3(rng.randf_range(2, 6), rng.randf_range(1.5, 4), rng.randf_range(2, 6))
		var p := Vector3(rng.randf_range(-33, 33), s.y / 2.0, rng.randf_range(-33, 33))
		if Vector2(p.x, p.z).length() < 6.0:
			continue
		add_box(p, s, Color.from_hsv(rng.randf(), 0.35, 0.7))

# ---------- PEMAIN ----------
func build_player() -> void:
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position.y = 1.6
	cam.fov = 80
	player.add_child(cam)
	gun = Node3D.new()
	gun.position = Vector3(0.25, -0.22, -0.5)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.13, 0.5)
	body.mesh = bm
	var barrel := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = 0.35
	barrel.mesh = cm
	barrel.rotation_degrees = Vector3(90, 0, 0)
	barrel.position = Vector3(0, 0.03, -0.4)
	gun.add_child(body)
	gun.add_child(barrel)
	cam.add_child(gun)
	add_child(player)
	respawn_player()

func apply_weapon_skin() -> void:
	var s = WEAPON_SKINS[weapon_skin]
	for ch in gun.get_children():
		(ch as MeshInstance3D).material_override = mat(s["c"], s["m"])

func rand_spot() -> Vector3:
	return Vector3(randf_range(-34, 34), 0.1, randf_range(-34, 34))

func respawn_player() -> void:
	hp = 100
	ammo = MAG
	reloading = false
	alive = true
	player.position = Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO

# ---------- BOT ----------
func part(parent: Node3D, mesh: Mesh, pos: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.material_override = mat(col, 0.1)
	parent.add_child(m)

func bx(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func spawn_bot(i: int) -> void:
	var b := CharacterBody3D.new()
	var sk = CHAR_SKINS[i % CHAR_SKINS.size()]
	if char_skin >= 0:
		sk = CHAR_SKINS[char_skin]
	part(b, bx(0.6, 0.7, 0.35), Vector3(0, 1.15, 0), sk["a"])
	part(b, bx(0.25, 0.7, 0.25), Vector3(-0.15, 0.4, 0), sk["a"].darkened(0.3))
	part(b, bx(0.25, 0.7, 0.25), Vector3(0.15, 0.4, 0), sk["a"].darkened(0.3))
	part(b, bx(0.18, 0.6, 0.18), Vector3(-0.4, 1.15, 0), sk["a"])
	part(b, bx(0.18, 0.6, 0.18), Vector3(0.4, 1.15, 0), sk["a"])
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.4
	part(b, head, Vector3(0, 1.7, 0), sk["b"])
	part(b, bx(0.08, 0.1, 0.5), Vector3(0.35, 1.2, -0.3), Color(0.1, 0.1, 0.1))
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	b.add_child(cs)
	b.add_to_group("bot")
	b.set_meta("hp", 100)
	b.set_meta("dead", false)
	b.set_meta("cd", randf_range(1.0, 2.0))
	b.set_meta("nm", "Bot-%d" % (i + 1))
	b.position = rand_spot()
	add_child(b)

func respawn_bot(b: CharacterBody3D) -> void:
	b.set_meta("hp", 100)
	b.set_meta("dead", false)
	b.position = rand_spot()
	b.collision_layer = 1
	b.visible = true

# ---------- UI ----------
func full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)

func make_btn(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(560, 90)
	b.add_theme_font_size_override("font_size", 32)
	return b

func build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Control.new()
	full(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	ui.add_child(hud)
	flash = ColorRect.new()
	full(flash)
	flash.color = Color(1, 0, 0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	lbl = Label.new()
	lbl.position = Vector2(20, 14)
	lbl.add_theme_font_size_override("font_size", 28)
	hud.add_child(lbl)
	feed = VBoxContainer.new()
	feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	feed.offset_left = -520
	feed.offset_right = -20
	feed.offset_top = 14
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(feed)
	hud.hide()

	menu = ColorRect.new()
	full(menu)
	menu.color = Color(0.05, 0.07, 0.1, 0.96)
	ui.add_child(menu)
	var cc := CenterContainer.new()
	full(cc)
	menu.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	cc.add_child(vb)
	var title := Label.new()
	title.text = "STRIKE ZONE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	vb.add_child(title)
	btn_w = make_btn("")
	btn_w.pressed.connect(func():
		weapon_skin = (weapon_skin + 1) % WEAPON_SKINS.size()
		refresh_menu())
	vb.add_child(btn_w)
	btn_c = make_btn("")
	btn_c.pressed.connect(func():
		char_skin += 1
		if char_skin >= CHAR_SKINS.size():
			char_skin = -1
		refresh_menu())
	vb.add_child(btn_c)
	var go := make_btn("MULAI MAIN")
	go.pressed.connect(start_game)
	vb.add_child(go)
	refresh_menu()

func refresh_menu() -> void:
	btn_w.text = "Skin Senjata: " + WEAPON_SKINS[weapon_skin]["name"]
	btn_c.text = "Skin Musuh: " + ("Acak (semua beda)" if char_skin < 0 else CHAR_SKINS[char_skin]["name"])
	apply_weapon_skin()

func start_game() -> void:
	for b in get_tree().get_nodes_in_group("bot"):
		b.queue_free()
	for i in 6:
		spawn_bot(i)
	kills = 0
	deaths = 0
	respawn_player()
	menu.hide()
	hud.show()
	playing = true

func add_feed(a: String, b: String, extra: String, col: Color) -> void:
	var l := Label.new()
	l.text = "%s  >>  %s %s" % [a, b, extra]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	feed.add_child(l)
	get_tree().create_timer(4.0).timeout.connect(l.queue_free)

# ---------- KONTROL SENTUH ----------
func vp() -> Vector2:
	return get_viewport().get_visible_rect().size

func fire_c() -> Vector2:
	return vp() - Vector2(130, 150)

func jump_c() -> Vector2:
	return vp() - Vector2(290, 90)

func reload_c() -> Vector2:
	return vp() - Vector2(110, 330)

func _input(e: InputEvent) -> void:
	if not playing:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			var p: Vector2 = e.position
			var role := "look"
			if p.distance_to(fire_c()) < 95:
				role = "fire"
			elif p.distance_to(jump_c()) < 65:
				role = "jump"
				jump_req = true
			elif p.distance_to(reload_c()) < 60:
				role = "reload"
				start_reload()
			elif p.x < vp().x * 0.4:
				role = "move"
			touches[e.index] = {"r": role, "o": p, "p": p}
		else:
			touches.erase(e.index)
		recalc()
	elif e is InputEventScreenDrag:
		if touches.has(e.index):
			var t = touches[e.index]
			t["p"] = e.position
			if t["r"] == "look":
				yaw -= e.relative.x * 0.0045
				pitch = clamp(pitch - e.relative.y * 0.0045, -1.4, 1.4)
		recalc()

func recalc() -> void:
	fire_held = false
	move_vec = Vector2.ZERO
	for t in touches.values():
		if t["r"] == "fire":
			fire_held = true
		elif t["r"] == "move":
			move_vec = ((t["p"] - t["o"]) / 70.0).limit_length(1.0)

func _draw_hud() -> void:
	var s := vp()
	var c := s / 2.0
	var w := Color(1, 1, 1, 0.9)
	hud.draw_line(c + Vector2(-14, 0), c + Vector2(-5, 0), w, 2)
	hud.draw_line(c + Vector2(5, 0), c + Vector2(14, 0), w, 2)
	hud.draw_line(c + Vector2(0, -14), c + Vector2(0, -5), w, 2)
	hud.draw_line(c + Vector2(0, 5), c + Vector2(0, 14), w, 2)
	if hit_t > 0.0:
		var r := Color(1, 0.2, 0.2)
		hud.draw_line(c + Vector2(-10, -10), c + Vector2(10, 10), r, 3)
		hud.draw_line(c + Vector2(-10, 10), c + Vector2(10, -10), r, 3)
	_btn(fire_c(), 80, "TEMBAK", Color(1, 0.2, 0.2, 0.35))
	_btn(jump_c(), 55, "LOMPAT", Color(0.2, 0.6, 1, 0.35))
	_btn(reload_c(), 50, "RELOAD", Color(1, 0.8, 0.2, 0.35))
	var o := Vector2(150, s.y - 150)
	var k := Vector2.ZERO
	for t in touches.values():
		if t["r"] == "move":
			o = t["o"]
			k = (t["p"] - t["o"]).limit_length(70.0)
	hud.draw_circle(o, 70, Color(1, 1, 1, 0.15))
	hud.draw_circle(o + k, 32, Color(1, 1, 1, 0.45))

func _btn(c: Vector2, r: float, t: String, col: Color) -> void:
	hud.draw_circle(c, r, col)
	hud.draw_string(ThemeDB.fallback_font, c + Vector2(-r, 8), t, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 22)

# ---------- GAMEPLAY ----------
func start_reload() -> void:
	if reloading or ammo == MAG or not alive:
		return
	reloading = true
	get_tree().create_timer(1.5).timeout.connect(func():
		ammo = MAG
		reloading = false)

func shoot() -> void:
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 100.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var tw := create_tween()
	gun.position.z = -0.42
	tw.tween_property(gun, "position:z", -0.5, 0.08)
	if r and r.collider.has_meta("hp"):
		var b: CharacterBody3D = r.collider
		var head: bool = r.position.y - b.global_position.y > 1.5
		damage_bot(b, 60 if head else 25, head)

func damage_bot(b: CharacterBody3D, dmg: int, head: bool) -> void:
	hit_t = 0.15
	var h: int = b.get_meta("hp") - dmg
	b.set_meta("hp", h)
	if h <= 0 and not b.get_meta("dead"):
		kills += 1
		add_feed("Kamu", b.get_meta("nm"), "[HEADSHOT]" if head else "", Color(1, 0.85, 0.2))
		b.set_meta("dead", true)
		b.visible = false
		b.collision_layer = 0
		get_tree().create_timer(3.0).timeout.connect(func(): respawn_bot(b))

func hurt(dmg: int, who: String) -> void:
	hp -= dmg
	flash_a = 0.45
	if hp <= 0 and alive:
		alive = false
		deaths += 1
		add_feed(who, "Kamu", "", Color(1, 0.35, 0.35))
		get_tree().create_timer(3.0).timeout.connect(respawn_player)

func _process(delta: float) -> void:
	if not playing:
		return
	fire_cd -= delta
	hit_t = max(0.0, hit_t - delta)
	flash_a = max(0.0, flash_a - delta)
	flash.color.a = flash_a
	if alive and fire_held and fire_cd <= 0.0 and not reloading:
		if ammo > 0:
			ammo -= 1
			fire_cd = 0.11
			shoot()
		else:
			start_reload()
	player.rotation.y = yaw
	cam.rotation.x = pitch
	lbl.text = "HP %d   PELURU %d/%d%s   KILL %d   MATI %d" % [max(hp, 0), ammo, MAG, " (reload)" if reloading else "", kills, deaths]
	if not alive:
		lbl.text += "   [MATI - respawn...]"
	hud.queue_redraw()

func _physics_process(delta: float) -> void:
	if not playing:
		return
	var dir := player.transform.basis * Vector3(move_vec.x, 0, move_vec.y)
	if alive:
		player.velocity.x = dir.x * 7.0
		player.velocity.z = dir.z * 7.0
	else:
		player.velocity.x = 0
		player.velocity.z = 0
	if player.is_on_floor():
		player.velocity.y = 0
		if jump_req and alive:
			player.velocity.y = 7.0
	else:
		player.velocity.y -= 20.0 * delta
	jump_req = false
	player.move_and_slide()
	for b in get_tree().get_nodes_in_group("bot"):
		if b.get_meta("dead"):
			continue
		var to: Vector3 = player.global_position - b.global_position
		to.y = 0
		var d := to.length()
		if d > 0.5:
			b.look_at(Vector3(player.global_position.x, b.global_position.y, player.global_position.z), Vector3.UP)
		var v := Vector3.ZERO
		if d > 9.0 and alive:
			v = to.normalized() * 3.5
		b.velocity.x = v.x
		b.velocity.z = v.z
		if b.is_on_floor():
			b.velocity.y = 0
		else:
			b.velocity.y -= 20.0 * delta
		b.move_and_slide()
		var cd: float = b.get_meta("cd") - delta
		if d < 30.0 and alive and cd <= 0.0:
			cd = randf_range(0.6, 1.2)
			if randf() < 0.35:
				hurt(randi_range(6, 12), b.get_meta("nm"))
		b.set_meta("cd", cd)
