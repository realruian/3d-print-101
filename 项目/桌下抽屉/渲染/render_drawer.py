# 桌下抽屉外观渲染：blender -b -P render_drawer.py -- <模式 compare|open> <输出.png> <宽> <采样>
# 模型坐标 x 宽 / y 高 / z 深(-z 正面) 单位 mm；Blender 里绕 X 转 90°：正面朝 +Y，Z 朝上
import bpy, sys, math, os
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
MODE, OUT, W, SPP = argv[0], argv[1], int(argv[2]), int(argv[3])
HERE = os.path.dirname(os.path.abspath(__file__)); MDL = os.path.join(HERE, "..", "模型")
D, OFF0, ADD = 5.8, 2.55, 9.5
EXPO = float(os.environ.get("DR_EXPO", "0.0")); BG = float(os.environ.get("DR_BG", "0.62"))
COL = os.environ.get("DR_COL", "3a3d42")

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
def lin(c): return ((c+0.055)/1.055)**2.4 if c > 0.04045 else c/12.92
def hexlin(h): return tuple(lin(int(h[i:i+2],16)/255) for i in (0,2,4)) + (1,)

def pla(name, rgba, rough=0.46):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = rgba; b.inputs['Roughness'].default_value = rough
    b.inputs['Sheen Weight'].default_value = 0.15
    nz = nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1500
    bp = nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = 0.06; bp.inputs['Distance'].default_value = 0.00004
    nt.links.new(nz.outputs['Fac'], bp.inputs['Height']); nt.links.new(bp.outputs['Normal'], b.inputs['Normal'])
    return m
def flat(name, rgba, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = rgba; b.inputs['Roughness'].default_value = rough
    return m
c = hexlin(COL)
M_DRAWER = pla("drawer", c); M_CASE = pla("case", (c[0]*0.96, c[1]*0.96, c[2]*0.96, 1), 0.49)
M_DESK = flat("desk", hexlin("e6dccb"), 0.55); M_ITEM = flat("item", hexlin("c9cdd2"), 0.35)

def imp(fn, mat, x_mm=0, y_model=0, z_model=0):
    bpy.ops.wm.stl_import(filepath=os.path.join(MDL, fn))
    o = bpy.context.selected_objects[0]
    o.scale = (0.001,)*3; o.rotation_euler = (math.radians(90), 0, 0)
    # 模型 (x,y,z) -> 世界 (x, -z, y)
    o.location = (x_mm/1000, -z_model/1000, y_model/1000)
    o.data.materials.append(mat)
    bpy.context.view_layer.objects.active = o
    try: bpy.ops.object.shade_auto_smooth(angle=math.radians(35))
    except Exception: pass
    return o
def box(name, size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=[v/1000 for v in loc]); o = bpy.context.object
    o.name = name; o.scale = [v/1000 for v in size]; o.data.materials.append(mat); return o
def unit(x, drawer_fn, case_fn, travel, stopper=False):
    imp(case_fn, M_CASE, x)
    imp(drawer_fn, M_DRAWER, x, -D, -(OFF0+travel))
    if stopper: imp("挡块.stl", M_DRAWER, x, -D, -(OFF0+travel))

DESK_BOT = 8.757; front_y = 72   # 桌板前沿（比抽屉面板再出来一点）
if MODE == "compare":
    unit(75, "原版_抽屉.stl", "原版_外壳.stl", 0)      # 画面左边（相机在 +Y，+X 在画面左）
    unit(-75, "加深_抽屉.stl", "加深_外壳.stl", 0, True)  # 画面右边
    box("desk", (520, 300, 25), (0, front_y-150, DESK_BOT+12.5), M_DESK)
    cam_loc, aim, lens = (-0.30, 0.95, -0.075), (0, 0.06, -0.010), 100
else:
    tr = 93
    unit(0, "加深_抽屉.stl", "加深_外壳.stl", tr, True)
    box("desk", (360, 300, 25), (0, front_y-150, DESK_BOT+12.5), M_DESK)
    # 抽屉里放一个 30 mm 厚的东西
    floor = -10.871 - ADD - D
    box("item", (60, 75, 30), (0, 63.2+OFF0+tr-45, floor+15.2), M_ITEM)
    cam_loc, aim, lens = (0.40, 0.85, 0.30), (0, 0.10, -0.012), 135

# 背景：相机直接看到的是纯浅灰，反射用自带 studio HDR
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear()
out = nt.nodes.new('ShaderNodeOutputWorld'); mix = nt.nodes.new('ShaderNodeMixShader'); lp = nt.nodes.new('ShaderNodeLightPath')
env = nt.nodes.new('ShaderNodeTexEnvironment'); bgh = nt.nodes.new('ShaderNodeBackground'); bgc = nt.nodes.new('ShaderNodeBackground')
mp = nt.nodes.new('ShaderNodeMapping'); tc = nt.nodes.new('ShaderNodeTexCoord'); mp.inputs['Rotation'].default_value = (0, 0, math.radians(120))
import glob
env.image = bpy.data.images.load(glob.glob("/Applications/Blender.app/Contents/Resources/*/datafiles/studiolights/world/studio.exr")[0])
bgh.inputs['Strength'].default_value = 0.10; bgc.inputs['Color'].default_value = (BG, BG*0.988, BG*0.952, 1)
nt.links.new(tc.outputs['Generated'], mp.inputs['Vector']); nt.links.new(mp.outputs['Vector'], env.inputs['Vector'])
nt.links.new(env.outputs['Color'], bgh.inputs['Color']); nt.links.new(lp.outputs['Is Camera Ray'], mix.inputs['Fac'])
nt.links.new(bgh.outputs['Background'], mix.inputs[1]); nt.links.new(bgc.outputs['Background'], mix.inputs[2]); nt.links.new(mix.outputs['Shader'], out.inputs['Surface'])

def area(name, loc, size, watt, col, aimp=(0, 0.03, -0.005)):
    L = bpy.data.lights.new(name, 'AREA'); L.shape = 'RECTANGLE'; L.size, L.size_y = size; L.energy = watt; L.color = col
    o = bpy.data.objects.new(name, L); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(aimp) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    o.visible_camera = False; return o
# 物体组约 30 cm（基准的 3 倍）：灯距、灯面 ×3，功率 ×9。抽屉在桌板下，主光从前方略低处打
side = -1 if MODE == "compare" else 1
area("key",  (side*0.95, 1.05, 0.25), (1.4, 0.9), 70, (1.0, 0.97, 0.93))
area("rim",  (-side*1.0, 0.55, -0.35), (0.4, 1.2), 45, (0.85, 0.92, 1.0))
area("fill", (-side*0.4, 1.2, -0.45), (1.0, 1.0), 14, (1, 1, 1))
area("top",  (0, 0.5, 1.4), (1.0, 1.0), 25, (1, 1, 1))

cam = bpy.data.cameras.new("cam"); co = bpy.data.objects.new("cam", cam); sc.collection.objects.link(co); sc.camera = co
co.location = cam_loc; co.rotation_euler = (Vector(aim) - Vector(cam_loc)).to_track_quat('-Z', 'Y').to_euler()
cam.lens = lens; cam.dof.use_dof = False
sc.render.engine = 'CYCLES'
try:
    pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'METAL'; pr.get_devices()
    for d in pr.devices: d.use = True
    sc.cycles.device = 'GPU'
except Exception as e: print("GPU 不可用", e)
sc.cycles.samples = SPP; sc.cycles.use_adaptive_sampling = True; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 10
sc.render.resolution_x = W; sc.render.resolution_y = int(W*9/16) if MODE == "compare" else int(W*3/4)
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = EXPO
sc.render.filepath = OUT; sc.render.image_settings.file_format = 'PNG'
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "桌下抽屉_%s.blend" % MODE))
bpy.ops.render.render(write_still=True)
