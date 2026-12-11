extends CharacterBody3D

const SPEED := 7.2
const CROUCH_SPEED := 3.4
const GRAVITY := 22.0
const WEAPONS := {
    "RIFLE": {"mag": 30, "damage": 26.0, "delay": 0.105, "reload": 1.65, "range": 240.0, "pellets": 1, "spread": 0.0},
    "SHOTGUN": {"mag": 8, "damage": 13.0, "delay": 0.82, "reload": 2.0, "range": 62.0, "pellets": 8, "spread": 0.075},
    "DMR": {"mag": 12, "damage": 58.0, "delay": 0.72, "reload": 2.15, "range": 320.0, "pellets": 1, "spread": 0.006}
}
var health := 100.0
var ammo := 30
var ammo_reserve := 120
var current_weapon := "RIFLE"
var weapon_mag := {"RIFLE": 30, "SHOTGUN": 8, "DMR": 12}
var weapon_reserve := {"RIFLE": 120, "SHOTGUN": 32, "DMR": 48}
var owned_weapons := ["RIFLE"]
var medkits := 2
var armor := 0.0
var reloading := false
var fire_cooldown := 0.0
var crouched := false
var look_sensitivity := 0.0025
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var fire_held := false
var hit_flash := 0.0
var camera_pivot: Node3D
var camera: Camera3D
var muzzle: Marker3D
var body_mesh: Node3D

func _ready() -> void:
    _build_body()
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.85
    col.shape = capsule
    col.position.y = 0.95
    add_child(col)
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0,1.55,0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0,0.7,5.4)
    camera.rotation_degrees.x = -8
    camera.current = true
    camera_pivot.add_child(camera)
    camera.fov = 76
    _build_rifle()
    _sync_weapon_values()

func _build_body() -> void:
    body_mesh = Node3D.new()
    add_child(body_mesh)
    _part(body_mesh, Vector3(0,1.0,0), Vector3(0.72,0.9,0.42), Color(0.22,0.27,0.22))
    _part(body_mesh, Vector3(0,1.67,0), Vector3(0.48,0.48,0.45), Color(0.68,0.52,0.39), true)
    _part(body_mesh, Vector3(0,1.96,0), Vector3(0.54,0.28,0.53), Color(0.15,0.19,0.17), true)
    _part(body_mesh, Vector3(-0.25,0.48,0), Vector3(0.27,0.85,0.32), Color(0.19,0.22,0.19))
    _part(body_mesh, Vector3(0.25,0.48,0), Vector3(0.27,0.85,0.32), Color(0.19,0.22,0.19))
    _part(body_mesh, Vector3(-0.49,1.05,0), Vector3(0.25,0.75,0.28), Color(0.24,0.28,0.23))
    _part(body_mesh, Vector3(0.49,1.05,0), Vector3(0.25,0.75,0.28), Color(0.24,0.28,0.23))

func _part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, sphere := false) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    if sphere:
        var sm := SphereMesh.new()
        sm.radius = size.x * 0.5
        sm.height = size.y
        m.mesh = sm
    else:
        var bm := BoxMesh.new()
        bm.size = size
        m.mesh = bm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.82
    m.material_override = mat
    m.position = pos
    parent.add_child(m)
    return m

func _build_rifle() -> void:
    var gun := Node3D.new()
    gun.position = Vector3(0.42,1.25,-0.25)
    add_child(gun)
    var receiver := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.16,0.16,0.95)
    receiver.mesh = bm
    receiver.material_override = _gun_mat()
    gun.add_child(receiver)
    var barrel := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.035
    cm.bottom_radius = 0.035
    cm.height = 0.55
    barrel.mesh = cm
    barrel.rotation_degrees.x = 90
    barrel.position.z = -0.68
    barrel.material_override = _gun_mat()
    gun.add_child(barrel)
    muzzle = Marker3D.new()
    muzzle.position = Vector3(0,0,-0.96)
    gun.add_child(muzzle)

func _gun_mat() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.075,0.085,0.08)
    m.metallic = 0.55
    m.roughness = 0.48
    return m

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        camera_pivot.rotate_y(-event.relative.x * look_sensitivity)
        camera.rotation.x = clampf(camera.rotation.x - event.relative.y * look_sensitivity, -1.05, 0.35)
    if event.is_action_pressed("reload"):
        reload_weapon()
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_1:
            equip_weapon("RIFLE")
        elif event.keycode == KEY_2:
            equip_weapon("SHOTGUN")
        elif event.keycode == KEY_3:
            equip_weapon("DMR")
        elif event.keycode == KEY_H:
            use_medkit()
    if event.is_action_pressed("crouch"):
        crouched = !crouched
        body_mesh.scale.y = 0.72 if crouched else 1.0
    if event.is_action_pressed("fire"):
        fire_held = true
    if event.is_action_released("fire"):
        fire_held = false

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0, fire_cooldown-delta)
    if hit_flash > 0.0:
        hit_flash -= delta
        body_mesh.modulate = Color(1.0, 0.45, 0.35) if hit_flash > 0.0 else Color.WHITE
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = 7.2
    var input_vec := Input.get_vector("move_left","move_right","move_forward","move_back")
    if touch_move.length() > 0.08:
        input_vec = touch_move
    var direction := (camera_pivot.global_basis * Vector3(input_vec.x,0,input_vec.y)).normalized()
    direction.y = 0
    direction = direction.normalized()
    var speed := CROUCH_SPEED if crouched else SPEED
    velocity.x = move_toward(velocity.x, direction.x*speed, 24*delta)
    velocity.z = move_toward(velocity.z, direction.z*speed, 24*delta)
    move_and_slide()
    if direction.length() > 0.1:
        var target_y := atan2(-direction.x,-direction.z)
        rotation.y = lerp_angle(rotation.y,target_y,delta*9)
    if fire_held and fire_cooldown <= 0:
        shoot()

func _sync_weapon_values() -> void:
    ammo = int(weapon_mag.get(current_weapon, 0))
    ammo_reserve = int(weapon_reserve.get(current_weapon, 0))

func equip_weapon(weapon_name: String) -> void:
    if not WEAPONS.has(weapon_name) or not owned_weapons.has(weapon_name):
        return
    if reloading:
        return
    current_weapon = weapon_name
    _sync_weapon_values()

func add_weapon(weapon_name: String, reserve_amount: int = -1) -> void:
    if not WEAPONS.has(weapon_name):
        return
    if not owned_weapons.has(weapon_name):
        owned_weapons.append(weapon_name)
        weapon_mag[weapon_name] = 0
        weapon_reserve[weapon_name] = 0
    if reserve_amount >= 0:
        weapon_reserve[weapon_name] = int(weapon_reserve.get(weapon_name, 0)) + reserve_amount
    equip_weapon(weapon_name)

func add_ammo(amount: int, weapon_name: String = "RIFLE") -> void:
    weapon_reserve[weapon_name] = int(weapon_reserve.get(weapon_name, 0)) + amount
    _sync_weapon_values()

func shoot() -> void:
    if reloading:
        return
    var spec: Dictionary = WEAPONS[current_weapon]
    if ammo <= 0:
        reload_weapon()
        return
    ammo -= 1
    weapon_mag[current_weapon] = ammo
    fire_cooldown = float(spec["delay"])
    var from := camera.global_position
    var base_dir := -camera.global_basis.z
    var pellets := int(spec["pellets"])
    for i in range(pellets):
        var direction := (base_dir + Vector3(
            randf_range(-float(spec["spread"]), float(spec["spread"])),
            randf_range(-float(spec["spread"]), float(spec["spread"])),
            randf_range(-float(spec["spread"]), float(spec["spread"]))
        )).normalized()
        var to := from + direction * float(spec["range"])
        var query := PhysicsRayQueryParameters3D.create(from, to)
        query.exclude = [self]
        var hit := get_world_3d().direct_space_state.intersect_ray(query)
        if not hit.is_empty():
            var obj = hit.collider
            if obj.has_method("take_damage"):
                obj.take_damage(float(spec["damage"]), self)

func reload_weapon() -> void:
    if reloading:
        return
    var spec: Dictionary = WEAPONS[current_weapon]
    var capacity := int(spec["mag"])
    var reserve := int(weapon_reserve.get(current_weapon, 0))
    if ammo >= capacity or reserve <= 0:
        return
    reloading = true
    var reload_time := float(spec["reload"])
    await get_tree().create_timer(reload_time).timeout
    if not is_inside_tree():
        return
    var needed := capacity - int(weapon_mag.get(current_weapon, 0))
    var load_amount := mini(needed, int(weapon_reserve.get(current_weapon, 0)))
    weapon_mag[current_weapon] = int(weapon_mag.get(current_weapon, 0)) + load_amount
    weapon_reserve[current_weapon] = int(weapon_reserve.get(current_weapon, 0)) - load_amount
    reloading = false
    _sync_weapon_values()

func use_medkit() -> void:
    if medkits <= 0 or health >= 100.0:
        return
    medkits -= 1
    health = minf(100.0, health + 55.0)

func is_combatant_alive() -> bool:
    return health > 0.0 and is_inside_tree()

func take_damage(amount: float, _attacker: Node) -> void:
    var remaining := amount
    if armor > 0.0:
        var absorbed := minf(armor, amount * 0.55)
        armor -= absorbed
        remaining -= absorbed
    health = maxf(0,health-remaining)
    hit_flash = 0.12
    if health <= 0:
        queue_free()
