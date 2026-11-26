# 黑色哑光奖杯的布光和材质调整（直接改场景文件，不渲染）
# 用法：blender -b <场景.blend> -P improve_look.py
#
# 一、布光：黑色哑光要“勾边”而不是“照亮”
#   - 主光降到约 1/3：正面保持偏暗，不再被照成灰色
#   - 左右两条竖灯条留在两侧，略加强、收窄，只在圆角边上勾出亮线
#   - 不用“扩散”收窄：Blender 里收窄光束不减光，同样功率挤进小角度，正对方向会亮好几倍，奖杯会被照白
# 二、材质：哑光 PLA + 打印纹理（只用凹凸，不改模型）
#   - 侧面 / 顶面 / 底面：0.2 mm 一圈的层纹。奖杯躺着打印，层纹和正面平行（沿 Y 方向一层层叠）
#   - 正面（打印时朝上的面）：45° 斜向的顶面走线纹，线距约 0.42 mm
# 场景单位：1 = 100 mm，所以 0.2 mm = 0.002
import bpy, math

LAYER = 0.002        # 层高 0.2 mm
LINE  = 0.0042       # 顶面走线间距 0.42 mm
BUMP_STRENGTH = 0.25 # 凹凸强度：近看有纹理，远看依然干净

# ---------- 布光 ----------
L = {o.name: o for o in bpy.data.objects if o.type == "LIGHT"}

def setl(name, loc=None, power=None, spread_deg=None):
    o = L[name]
    if loc: o.location = loc
    if power is not None: o.data.energy = power
    if spread_deg is not None: o.data.spread = math.radians(spread_deg)

setl("key_softbox", power=450, spread_deg=180)                  # 主光：900 → 450，正面保持偏暗
setl("fill",        power=80,  spread_deg=180)                  # 补光：180 → 80
setl("top_strip",   power=900, spread_deg=180)                  # 顶部灯条：保持
# 竖灯条留在两侧（原位置）：镜头在右前方斜着看，平的侧面和顶面会把“后方偏侧”的光直接反射进镜头，
# 灯条挪到后面会让整面亮成一片白。放在两侧时，只有圆角转过来的那一段接到光，形成亮线
setl("right_strip", loc=(2.6, 0.6, 1.4), power=600, spread_deg=180)   # 右侧竖条：勾右边
setl("left_strip",  loc=(-2.8, 0.8, 1.4), power=400, spread_deg=180)  # 左侧竖条：勾左边

# ---------- 材质 ----------
m = bpy.data.materials["Black matte PLA"]
nt = m.node_tree
for n in list(nt.nodes):
    if n.name.startswith("print_"):
        nt.nodes.remove(n)
bsdf = nt.nodes["Principled BSDF"]
bsdf.inputs["Roughness"].default_value = 0.55                   # 更哑一些：0.42 → 0.55

def node(kind, name, loc, **props):
    n = nt.nodes.new(kind); n.name = name; n.label = name; n.location = loc
    for k, v in props.items(): setattr(n, k, v)
    return n

def math_node(name, op, loc, b=None):
    n = node("ShaderNodeMath", name, loc, operation=op)
    if b is not None: n.inputs[1].default_value = b
    return n

tc  = node("ShaderNodeTexCoord", "print_coords", (-1400, -500))
sep = node("ShaderNodeSeparateXYZ", "print_xyz", (-1200, -500))
nt.links.new(tc.outputs["Object"], sep.inputs[0])

# 层纹：sin(y · 2π / 层高)
ly = math_node("print_layer_freq", "MULTIPLY", (-1000, -400), 2 * math.pi / LAYER)
ls = math_node("print_layer_wave", "SINE", (-800, -400))
nt.links.new(sep.outputs["Y"], ly.inputs[0]); nt.links.new(ly.outputs[0], ls.inputs[0])

# 正面斜纹：sin((x + z)/√2 · 2π / 线距)
dx = math_node("print_diag_sum", "ADD", (-1000, -650))
nt.links.new(sep.outputs["X"], dx.inputs[0]); nt.links.new(sep.outputs["Z"], dx.inputs[1])
df = math_node("print_diag_freq", "MULTIPLY", (-800, -650), 2 * math.pi / LINE / math.sqrt(2))
ds = math_node("print_diag_wave", "SINE", (-600, -650))
nt.links.new(dx.outputs[0], df.inputs[0]); nt.links.new(df.outputs[0], ds.inputs[0])

# 朝前的面（法线朝 -Y）用斜纹，其余面用层纹
geo = node("ShaderNodeNewGeometry", "print_geometry", (-1200, -850))
gn  = node("ShaderNodeSeparateXYZ", "print_normal_xyz", (-1000, -850))
nt.links.new(geo.outputs["Normal"], gn.inputs[0])
front = math_node("print_is_front", "LESS_THAN", (-800, -850), -0.9)
nt.links.new(gn.outputs["Y"], front.inputs[0])
mix = node("ShaderNodeMix", "print_pick", (-400, -500), data_type="FLOAT")
nt.links.new(front.outputs[0], mix.inputs["Factor"])
nt.links.new(ls.outputs[0], mix.inputs["A"])
nt.links.new(ds.outputs[0], mix.inputs["B"])

bump = node("ShaderNodeBump", "print_bump", (-200, -500))
bump.inputs["Strength"].default_value = BUMP_STRENGTH
bump.inputs["Distance"].default_value = 0.0003
nt.links.new(mix.outputs["Result"], bump.inputs["Height"])
nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

bpy.ops.wm.save_mainfile()
print("布光和材质已更新")
