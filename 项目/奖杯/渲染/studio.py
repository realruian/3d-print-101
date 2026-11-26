# 影棚背景。render_trophy.py 和 fix_backdrop.py 共用。
# 现在用的是 build_shadow_catcher：地面是“阴影捕捉器”（本身不显示，只留下影子），
# 镜头看到的环境是一整片纯色，所以转到哪个角度都没有边、没有墙角。
# build_cyclorama 是之前的弧形背景布做法，留着备用。
import bpy, bmesh, math

BACKDROP_GRAY = (0.42, 0.42, 0.41)    # 背景布颜色（线性值）
CAMERA_SKY    = (0.80, 0.80, 0.79)    # 背景纯色（镜头直接看到的环境颜色），数值越大越白
BACKDROP_GLOW = 0.7                   # 背景布“只给镜头看”的自发光强度：灯照不到的地方也不会发黑


def principled(name, color, rough, spec=0.5):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = spec
    return m


def build_cyclorama(collection, half_width=30, front=-25, radius=2.5, wall_y=2, wall_h=25):
    """无缝背景布：地面一直铺到镜头后面，经过一段圆弧转成背墙，左右各宽 half_width。"""
    prof = []
    n_floor = 20
    for i in range(n_floor + 1):                           # 地面：从 front 铺到 wall_y
        prof.append((front + (wall_y - front) * i / n_floor, 0.0))
    for i in range(1, 25):                                  # 弧形转角
        a = math.radians(90 * i / 24)
        prof.append((wall_y + radius * math.sin(a), radius - radius * math.cos(a)))
    for i in range(1, 11):                                  # 背墙
        prof.append((wall_y + radius, radius + (wall_h - radius) * i / 10))
    me = bpy.data.meshes.new("cyc")
    bm = bmesh.new()
    xs = [-half_width + 2 * half_width * k / 12 for k in range(13)]
    rows = [[bm.verts.new((x, y, z)) for (y, z) in prof] for x in xs]
    for r in range(len(xs) - 1):
        for j in range(len(prof) - 1):
            bm.faces.new((rows[r][j], rows[r + 1][j], rows[r + 1][j + 1], rows[r][j + 1]))
    bm.to_mesh(me); bm.free()
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new("backdrop", me)
    collection.objects.link(o)
    m = principled("Backdrop", BACKDROP_GRAY, 0.9, 0.2)
    # 加一层只对镜头生效的自发光：画面里背景均匀发亮，但不会额外照亮奖杯（不改变布光和地面阴影）
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    out = nt.nodes["Material Output"]
    lp = nt.nodes.new("ShaderNodeLightPath")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*BACKDROP_GRAY, 1)
    # 发光强度 = “是不是镜头直接看到”（1 或 0）× BACKDROP_GLOW
    k = nt.nodes.new("ShaderNodeMath"); k.operation = "MULTIPLY"
    k.inputs[1].default_value = BACKDROP_GLOW
    nt.links.new(lp.outputs["Is Camera Ray"], k.inputs[0])
    nt.links.new(k.outputs[0], em.inputs["Strength"])
    add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(bsdf.outputs[0], add.inputs[0])
    nt.links.new(em.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], out.inputs["Surface"])
    lp.location, k.location, em.location, add.location = (-700, -300), (-500, -300), (-300, -300), (100, 0)
    out.location = (300, 0)
    me.materials.append(m)
    return o


def setup_world(scene):
    """环境：照亮物体时是暗的（不影响布光）；镜头直接看到时是浅灰（看不到黑边）。"""
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    lp = nt.nodes.new("ShaderNodeLightPath")
    dark = nt.nodes.new("ShaderNodeBackground")
    dark.inputs[0].default_value = (0.05, 0.05, 0.055, 1)
    dark.inputs[1].default_value = 0.3
    sky = nt.nodes.new("ShaderNodeBackground")
    sky.inputs[0].default_value = (*CAMERA_SKY, 1)
    sky.inputs[1].default_value = 1.0
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(dark.outputs[0], mix.inputs[1])
    nt.links.new(sky.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    lp.location, dark.location, sky.location, mix.location, out.location = \
        (-500, 300), (-300, 100), (-300, -100), (-100, 100), (100, 100)


def build_shadow_catcher(collection, size=60):
    """地面：阴影捕捉器。渲染时看不到这块地面，只有奖杯投下的影子叠在背景色上。"""
    me = bpy.data.meshes.new("floor")
    bm = bmesh.new()
    h = size / 2
    vs = [bm.verts.new((x, y, 0)) for (x, y) in [(-h, -h), (h, -h), (h, h), (-h, h)]]
    bm.faces.new(vs)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("floor_shadow_catcher", me)
    collection.objects.link(o)
    o.is_shadow_catcher = True
    me.materials.append(principled("Floor", BACKDROP_GRAY, 0.9, 0.2))
    return o
