extends CharacterBody3D

signal bot_died(bot: Node, killer: Node)
const SPEED := 4.0
var health := 100.0
var target: Node3D
var combatants: Array[Node3D] = []
var dead := false
var hit_flash := 0.0
var strafe_sign := 1.0
var ammo := 30
var reload_timer := 0.0
var shoot_timer := randf_range(0.8,2.0)
var wander_target := Vector3.ZERO
var state_timer := 0.0
var body_mesh: Node3D

func _ready() -> void:
    _build_bot()
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.4
    capsule.height = 1.8
    col.shape = capsule
    col.position.y = 0.9
    add_child(col)
    wander_target = global_position
    strafe_sign = -1.0 if randf() < 0.5 else 1.0

func _build_bot() -> void:
    body_mesh = Node3D.new()
    add_child(body_mesh)
    _part(Vector3(0,0.95,0),Vector3(0.7,0.85,0.42),Color(0.27,0.23,0.17))
    _part(Vector3(0,1.58,0),Vector3(0.45,0.45,0.43),Color(0.57,0.43,0.32),true)
    _part(Vector3(0,1.86,0),Vector3(0.52,0.25,0.5),Color(0.13,0.17,0.14),true)
    _part(Vector3(-0.23,0.4,0),Vector3(0.25,0.75,0.3),Color(0.18,0.2,0.16))
    _part(Vector3(0.23,0.4,0),Vector3(0.25,0.75,0.3),Color(0.18,0.2,0.16))

func _part(pos: Vector3,size: Vector3,color: Color,sphere := false) -> void:
    var m := MeshInstance3D.new()
    if sphere:
        var sm := SphereMesh.new()
        sm.radius = size.x*0.5
        sm.height = size.y
        m.mesh = sm
    else:
        var bm := BoxMesh.new()
        bm.size = size
        m.mesh = bm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    m.material_override = mat
    m.position = pos
    body_mesh.add_child(m)

func _physics_process(delta: float) -> void:
    if dead:
        return
    if hit_flash > 0.0:
        hit_flash -= delta
        body_mesh.modulate = Color(1.0, 0.45, 0.35) if hit_flash > 0.0 else Color.WHITE
    if not is_on_floor():
        velocity.y -= 22.0 * delta

    _choose_target()
    var desired := Vector3.ZERO
    if is_instance_valid(target):
        var distance := global_position.distance_to(target.global_position)
        var to_target := target.global_position - global_position
        to_target.y = 0.0
        var forward := to_target.normalized()
        if distance <= 62.0:
            look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
            if distance > 22.0:
                desired = forward
            elif distance < 11.0:
                desired = -forward * 0.65 + Vector3(-forward.z, 0, forward.x) * strafe_sign * 0.45
            else:
                desired = Vector3(-forward.z, 0, forward.x) * strafe_sign * 0.72
            shoot_timer -= delta
            if shoot_timer <= 0.0 and distance < 46.0 and _has_line_of_sight(target):
                _fire_at_target()
                shoot_timer = randf_range(0.75, 1.35)
        else:
            desired = _wander(delta)
    else:
        desired = _wander(delta)

    if desired.length() > 0.05 and (not is_instance_valid(target) or global_position.distance_to(target.global_position) > 62.0):
        rotation.y = lerp_angle(rotation.y, atan2(-desired.x, -desired.z), delta * 3.0)
    velocity.x = move_toward(velocity.x, desired.x * SPEED, 12.0 * delta)
    velocity.z = move_toward(velocity.z, desired.z * SPEED, 12.0 * delta)
    move_and_slide()

func _choose_target() -> void:
    var best: Node3D = null
    var best_distance := 62.0
    for candidate in combatants:
        if not is_instance_valid(candidate) or candidate == self:
            continue
        if candidate.has_method("is_combatant_alive") and not candidate.is_combatant_alive():
            continue
        var d := global_position.distance_to(candidate.global_position)
        if d < best_distance:
            best_distance = d
            best = candidate
    if best != null:
        target = best
    elif not is_instance_valid(target):
        target = null

func _wander(delta: float) -> Vector3:
    state_timer -= delta
    if state_timer <= 0.0 or global_position.distance_to(wander_target) < 2.0:
        wander_target = Vector3(randf_range(-105, 105), global_position.y, randf_range(-105, 105))
        state_timer = randf_range(3.0, 7.0)
    var direction := wander_target - global_position
    direction.y = 0.0
    return direction.normalized()

func _has_line_of_sight(victim: Node3D) -> bool:
    var from := global_position + Vector3(0, 1.45, 0)
    var to := victim.global_position + Vector3(0, 1.0, 0)
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [self]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    return not hit.is_empty() and hit.collider == victim

func _fire_at_target() -> void:
    if ammo <= 0:
        ammo = 30
        return
    ammo -= 1
    if not is_instance_valid(target):
        return
    var distance := global_position.distance_to(target.global_position)
    var accuracy := clampf(0.62 - distance * 0.006, 0.28, 0.58)
    if randf() < accuracy and target.has_method("take_damage"):
        target.take_damage(randf_range(6.0, 11.0), self)

func is_combatant_alive() -> bool:
    return not dead and health > 0.0 and is_inside_tree()

func take_damage(amount: float, attacker: Node) -> void:
    if dead:
        return
    health = maxf(0,health-amount)
    hit_flash = 0.12
    if health <= 0:
        dead = true
        bot_died.emit(self, attacker)
        queue_free()
