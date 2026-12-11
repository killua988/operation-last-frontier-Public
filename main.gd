extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const WORLD_SIZE := 240.0
const BOT_COUNT := 19

var player: CharacterBody3D
var bots: Array[Node] = []
var hud: CanvasLayer
var zone_radius := 112.0
var zone_center := Vector3.ZERO
var match_over := false
var match_time := 0.0
var kills := 0
var zone_mesh: MeshInstance3D
var status_label: Label
var combatants: Array[Node3D] = []

func _ready() -> void:
    randomize()
    _make_environment()
    _make_world()
    _make_player()
    _make_bots()
    _refresh_combatants()
    _make_zone()
    hud = HUD_SCRIPT.new()
    add_child(hud)
    hud.setup(self, player)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
    if match_over:
        return
    match_time += delta
    if match_time > 25.0:
        zone_radius = maxf(18.0, 112.0 - (match_time - 25.0) * 0.42)
    if is_instance_valid(zone_mesh):
        zone_mesh.scale = Vector3(zone_radius / 112.0, 1.0, zone_radius / 112.0)
    if is_instance_valid(player):
        if player.global_position.distance_to(zone_center) > zone_radius:
            player.take_damage(5.0 * delta, null)
    for bot in bots:
        if is_instance_valid(bot) and bot.global_position.distance_to(zone_center) > zone_radius:
            bot.take_damage(4.0 * delta, null)
    if int(match_time * 2.0) != int((match_time - delta) * 2.0):
        _refresh_combatants()
    _check_end()
    if is_instance_valid(hud):
        hud.update_state()

func _make_environment() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.13, 0.24, 0.36)
    sky_mat.sky_horizon_color = Color(0.75, 0.68, 0.52)
    sky_mat.ground_bottom_color = Color(0.12, 0.16, 0.12)
    sky_mat.ground_horizon_color = Color(0.45, 0.42, 0.32)
    e.sky.sky_material = sky_mat
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.55, 0.61, 0.66)
    e.ambient_light_energy = 0.65
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _mat(color: Color, rough := 0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    return m

func _static_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision := true) -> MeshInstance3D:
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)
    var mesh := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mesh.mesh = bm
    mesh.material_override = _mat(color)
    body.add_child(mesh)
    if collision:
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        shape.shape = box
        body.add_child(shape)
    return mesh

func _make_world() -> void:
    var ground := _static_box(self, Vector3(0, -1.0, 0), Vector3(WORLD_SIZE, 2, WORLD_SIZE), Color(0.24, 0.31, 0.20))
    # Roads and a central settlement
    _static_box(self, Vector3(0, 0.015, 0), Vector3(12, 0.04, WORLD_SIZE), Color(0.20, 0.20, 0.18), false)
    _static_box(self, Vector3(0, 0.02, 0), Vector3(WORLD_SIZE, 0.04, 10), Color(0.20, 0.20, 0.18), false)
    for i in range(18):
        var x := randf_range(-95, 95)
        var z := randf_range(-95, 95)
        if absf(x) < 22 and absf(z) < 22:
            continue
        _make_house(Vector3(x, 0, z), randf_range(7, 12))
    # Warehouse compound
    for p in [Vector3(-54,0,-34), Vector3(-40,0,-34), Vector3(-54,0,-18)]:
        _make_house(p, 14.0, true)
    # Trees, rocks and cover
    for i in range(170):
        var p := Vector3(randf_range(-112,112), 0, randf_range(-112,112))
        if absf(p.x) < 20 and absf(p.z) < 20:
            continue
        if randf() < 0.78:
            _make_tree(p, randf_range(0.75, 1.35))
        else:
            _make_rock(p, randf_range(0.8, 2.2))
    # Water channel and bridge
    _static_box(self, Vector3(77, -0.22, 0), Vector3(10, 0.08, WORLD_SIZE), Color(0.08,0.28,0.34), false)
    _static_box(self, Vector3(77, 0.2, 18), Vector3(15, 0.5, 9), Color(0.34,0.32,0.27), true)
    # Loot spread
    for i in range(64):
        var p := Vector3(randf_range(-100,100), 0.55, randf_range(-100,100))
        _make_loot(p)

func _make_house(pos: Vector3, width: float, warehouse := false) -> void:
    var h := randf_range(4.2, 6.5) if not warehouse else 7.0
    var depth := width * (0.8 if not warehouse else 1.25)
    var color := [Color(0.54,0.48,0.37), Color(0.40,0.43,0.40), Color(0.56,0.53,0.44)][randi()%3]
    _static_box(self, pos + Vector3(0,h/2,0), Vector3(width,h,depth), color)
    var roof := _static_box(self, pos + Vector3(0,h+0.35,0), Vector3(width+0.7,0.7,depth+0.7), Color(0.19,0.22,0.21))
    # Dark doorway recess and windows
    _static_box(self, pos + Vector3(0,1.05,depth/2+0.03), Vector3(1.25,2.1,0.12), Color(0.10,0.12,0.12), false)
    for side in [-1,1]:
        _static_box(self, pos + Vector3(side*width*0.28,2.6,depth/2+0.04), Vector3(1.15,0.9,0.12), Color(0.12,0.22,0.25), false)

func _make_tree(pos: Vector3, s: float) -> void:
    var trunk := _static_box(self, pos + Vector3(0,1.6*s,0), Vector3(0.55*s,3.2*s,0.55*s), Color(0.25,0.17,0.11))
    var crown := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 2.0*s
    mesh.height = 4.0*s
    crown.mesh = mesh
    crown.position = pos + Vector3(0,4.0*s,0)
    crown.material_override = _mat([Color(0.12,0.24,0.14),Color(0.18,0.29,0.16),Color(0.22,0.31,0.18)][randi()%3])
    add_child(crown)

func _make_rock(pos: Vector3, s: float) -> void:
    var m := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = s
    sphere.height = s*1.5
    m.mesh = sphere
    m.position = pos + Vector3(0,s*0.55,0)
    m.scale = Vector3(1.2,0.8,0.9)
    m.material_override = _mat(Color(0.35,0.35,0.31))
    add_child(m)

func _make_loot(pos: Vector3) -> void:
    var roll := randf()
    var kind := "AMMO"
    if roll < 0.17:
        kind = "MEDKIT"
    elif roll < 0.34:
        kind = "ARMOR"
    elif roll < 0.48:
        kind = "SHOTGUN"
    elif roll < 0.59:
        kind = "DMR"
    var area := Area3D.new()
    area.position = pos
    area.set_meta("kind", kind)
    area.set_meta("amount", randi_range(25, 55))
    add_child(area)

    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.7, 0.45, 0.7)
    mesh.mesh = box
    var mat := _mat(Color(0.76, 0.57, 0.20))
    match kind:
        "MEDKIT":
            mat = _mat(Color(0.78, 0.16, 0.14))
        "ARMOR":
            mat = _mat(Color(0.16, 0.38, 0.78))
        "SHOTGUN":
            mat = _mat(Color(0.72, 0.48, 0.16))
        "DMR":
            mat = _mat(Color(0.52, 0.25, 0.72))
    mesh.material_override = mat
    area.add_child(mesh)

    var marker := Label3D.new()
    marker.text = kind
    marker.position = Vector3(0, 0.55, 0)
    marker.font_size = 24
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    area.add_child(marker)

    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 2.0
    shape.shape = sphere
    area.add_child(shape)
    area.body_entered.connect(func(body):
        if body != player or not is_instance_valid(area):
            return
        match kind:
            "AMMO":
                player.add_ammo(int(area.get_meta("amount")), "RIFLE")
            "MEDKIT":
                player.medkits += 1
            "ARMOR":
                player.armor = minf(100.0, player.armor + 50.0)
            "SHOTGUN":
                player.add_weapon("SHOTGUN", 16)
            "DMR":
                player.add_weapon("DMR", 24)
        area.queue_free()
    )

func _make_player() -> void:
    player = PLAYER_SCRIPT.new()
    player.position = Vector3(0, 1, 16)
    add_child(player)

func _make_bots() -> void:
    for i in range(BOT_COUNT):
        var bot := BOT_SCRIPT.new()
        var angle := TAU * float(i) / BOT_COUNT
        bot.position = Vector3(cos(angle)*randf_range(42,95), 1, sin(angle)*randf_range(42,95))
        bot.target = player
        bot.bot_died.connect(_on_bot_died)
        add_child(bot)
        bots.append(bot)

func _make_zone() -> void:
    zone_mesh = MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 112
    cylinder.bottom_radius = 112
    cylinder.height = 0.08
    zone_mesh.mesh = cylinder
    zone_mesh.position.y = 0.08
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.10,0.48,0.85,0.12)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    zone_mesh.material_override = mat
    add_child(zone_mesh)

func _refresh_combatants() -> void:
    combatants.clear()
    if is_instance_valid(player) and player.health > 0.0:
        combatants.append(player)
    for bot in bots:
        if is_instance_valid(bot) and bot.health > 0.0:
            combatants.append(bot)
    for bot in bots:
        if is_instance_valid(bot):
            bot.combatants = combatants

func _on_bot_died(bot: Node, killer: Node) -> void:
    if killer == player:
        kills += 1
    bots.erase(bot)

func _check_end() -> void:
    if not is_instance_valid(player) or player.health <= 0:
        match_over = true
        hud.show_result(false, kills)
    elif bots.is_empty():
        match_over = true
        hud.show_result(true, kills)

func get_alive_count() -> int:
    var n := 0
    for b in bots:
        if is_instance_valid(b) and b.health > 0:
            n += 1
    return n + (1 if is_instance_valid(player) and player.health > 0 else 0)
