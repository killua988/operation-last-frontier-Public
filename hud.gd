extends CanvasLayer

var game
var player
var root: Control
var hp_bar: ProgressBar
var ammo_label: Label
var alive_label: Label
var center_label: Label
var result_panel: Panel
var joystick_origin := Vector2.ZERO
var joystick_id := -1
var look_id := -1
var last_look := Vector2.ZERO
var fire_button: Button
var interact_button: Button
var gear_label: Label

func setup(g, p) -> void:
    game = g
    player = p
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    _build()

func _label(text: String, pos: Vector2, size: Vector2, font_size := 22) -> Label:
    var l := Label.new()
    l.text = text
    l.position = pos
    l.size = size
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",Color(0.95,0.96,0.91))
    l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.9))
    l.add_theme_constant_override("shadow_offset_x",2)
    l.add_theme_constant_override("shadow_offset_y",2)
    root.add_child(l)
    return l

func _button(text: String,pos: Vector2,size: Vector2) -> Button:
    var b := Button.new()
    b.text = text
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size",20)
    b.add_theme_color_override("font_color",Color.WHITE)
    b.modulate = Color(0.8,0.86,0.82,0.88)
    root.add_child(b)
    return b

func _build() -> void:
    hp_bar = ProgressBar.new()
    hp_bar.position = Vector2(26,24)
    hp_bar.size = Vector2(250,24)
    hp_bar.max_value = 100
    hp_bar.value = 100
    root.add_child(hp_bar)
    alive_label = _label("ALIVE 20",Vector2(26,56),Vector2(180,30),20)
    ammo_label = _label("RIFLE 30 / 120",Vector2(0,0),Vector2(230,40),22)
    ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    ammo_label.position = Vector2(-210,-72)
    center_label = _label(" ",Vector2(0,90),Vector2(700,50),25)
    center_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    center_label.position.x = -350
    center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var reload := _button("RELOAD",Vector2(-180,-145),Vector2(110,52))
    reload.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    reload.position = Vector2(-190,-150)
    reload.pressed.connect(func(): player.reload_weapon())
    var jump := _button("JUMP",Vector2(-150,-220),Vector2(100,65))
    jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    jump.position = Vector2(-145,-235)
    jump.pressed.connect(func(): player.velocity.y = 7.2)
    var crouch := _button("CROUCH",Vector2(-275,-145),Vector2(110,52))
    crouch.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    crouch.position = Vector2(-305,-150)
    crouch.pressed.connect(func():
        player.crouched = !player.crouched
        player.body_mesh.scale.y = 0.72 if player.crouched else 1.0
    )
    fire_button = _button("FIRE",Vector2(-125,-340),Vector2(105,105))
    fire_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    fire_button.position = Vector2(-135,-355)
    fire_button.button_down.connect(func(): player.fire_held = true)
    fire_button.button_up.connect(func(): player.fire_held = false)
    var aim := _button("AIM",Vector2(-250,-260),Vector2(85,55))
    aim.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    aim.position = Vector2(-250,-270)
    aim.pressed.connect(func(): player.camera.fov = 48 if player.camera.fov > 60 else 76)
    var help := _label("Move • Look • Fire • R reload • 1/2/3 weapons • H medkit",Vector2(20,-34),Vector2(850,28),15)
    help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    var rifle := _button("1 RIFLE",Vector2(24,122),Vector2(105,46))
    rifle.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    rifle.position = Vector2(24,122)
    rifle.pressed.connect(func(): player.equip_weapon("RIFLE"))
    var shotgun := _button("2 SHOTGUN",Vector2(138,122),Vector2(120,46))
    shotgun.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    shotgun.position = Vector2(138,122)
    shotgun.pressed.connect(func(): player.equip_weapon("SHOTGUN"))
    var dmr := _button("3 DMR",Vector2(267,122),Vector2(95,46))
    dmr.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    dmr.position = Vector2(267,122)
    dmr.pressed.connect(func(): player.equip_weapon("DMR"))
    var medkit := _button("MEDKIT H",Vector2(372,122),Vector2(112,46))
    medkit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    medkit.position = Vector2(372,122)
    medkit.pressed.connect(func(): player.use_medkit())
    gear_label = _label("ARMOR 0  •  MEDKITS 2",Vector2(26,86),Vector2(280,28),16)
    _make_minimap()

func _make_minimap() -> void:
    var panel := Panel.new()
    panel.position = Vector2(-178,24)
    panel.size = Vector2(150,150)
    panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    panel.modulate = Color(0.15,0.22,0.18,0.8)
    root.add_child(panel)
    var txt := Label.new()
    txt.text = "N\n\n   •\n\nSAFE ZONE"
    txt.position = Vector2(12,10)
    txt.size = Vector2(130,130)
    txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    txt.add_theme_font_size_override("font_size",14)
    panel.add_child(txt)

func update_state() -> void:
    if not is_instance_valid(player):
        return
    hp_bar.value = player.health
    ammo_label.text = ("RELOADING..." if player.reloading else "%s  %d / %d" % [player.current_weapon, player.ammo, player.ammo_reserve])
    gear_label.text = "ARMOR %d  •  MEDKITS %d" % [int(player.armor), player.medkits]
    alive_label.text = "ALIVE %d" % game.get_alive_count()
    center_label.text = "SAFE ZONE SHRINKING" if game.match_time > 25 else "ELIMINATE • SURVIVE • WIN"

func show_result(won: bool,kills: int) -> void:
    var panel := Panel.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-220,-130)
    panel.size = Vector2(440,260)
    root.add_child(panel)
    var label := Label.new()
    label.text = ("VICTORY" if won else "MISSION FAILED") + "\n\nKILLS: %d" % kills
    label.position = Vector2(0, 12)
    label.size = Vector2(440, 170)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size",27)
    panel.add_child(label)
    var restart := Button.new()
    restart.text = "PLAY AGAIN"
    restart.position = Vector2(120, 190)
    restart.size = Vector2(200, 48)
    restart.add_theme_font_size_override("font_size", 22)
    panel.add_child(restart)
    restart.pressed.connect(func(): get_tree().reload_current_scene())

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x*0.42 and event.position.y > get_viewport().get_visible_rect().size.y*0.55:
                joystick_id = event.index
                joystick_origin = event.position
            elif event.position.x > get_viewport().get_visible_rect().size.x*0.43 and event.position.y < get_viewport().get_visible_rect().size.y*0.72:
                look_id = event.index
                last_look = event.position
        else:
            if event.index == joystick_id:
                joystick_id = -1
                player.touch_move = Vector2.ZERO
            if event.index == look_id:
                look_id = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_id:
            var delta := (event.position-joystick_origin)/85.0
            player.touch_move = Vector2(clampf(delta.x,-1,1),clampf(delta.y,-1,1))
        elif event.index == look_id:
            var delta := event.position-last_look
            player.camera_pivot.rotate_y(-delta.x*0.004)
            player.camera.rotation.x = clampf(player.camera.rotation.x-delta.y*0.004,-1.05,0.35)
            last_look = event.position
