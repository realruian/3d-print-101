# 零件白底图（MakerWorld 发布用）：任意几个 STL 摆好 → 透明底 + 只接影子的地面 → 合到纯白
# 用法：PS_CFG='<json>' blender -b --factory-startup -P 零件白底图.py -- <输出.png> [采样=256] [宽=1600]
# PS_CFG：{"parts":[{"stl":路径,"mat":"black|white|gloss","loc":[x,y,z mm],"rot":[x,y,z 度]}],
#          "dir":[x,y,z] 相机在目标的哪个方向, "lens":100, "fill":0.62 物体占画面比例, "tgt":[mm] 可选看向点, "r":mm 可选取景半径,
#          "expo":曝光, "drop":true 整体落到地面, "shadow":0.6, "fs":11}
# 灯按物体大小自动缩放（基准：半径 50 mm）。黑件：大主光 + 强轮廓光；白件：侧后主光、压曝光留灰边。
import bpy, sys, math, os, json, glob, subprocess
from mathutils import Vector, Euler
_a = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(_a[0]); SAMPLES = int(_a[1]) if len(_a) > 1 else 256; WIDTH = int(_a[2]) if len(_a) > 2 else 1600
CFG = json.loads(os.environ["PS_CFG"]); M = 0.001
for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.context.scene; col = sc.collection
def lin(c): return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92
def srgb(h): h = h.lstrip("#"); return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1,)
def P(m): return next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
def pla(name, color, rough, sss, grain=2200):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = P(m)
    b.inputs["Base Color"].default_value = color; b.inputs["Sheen Weight"].default_value = 0.15
    if sss: b.inputs["Subsurface Weight"].default_value = sss; b.inputs["Subsurface Radius"].default_value = (1.0, 0.85, 0.7); b.inputs["Subsurface Scale"].default_value = 0.0015
    tc = n.new("ShaderNodeTexCoord"); noise = n.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = grain; noise.inputs["Detail"].default_value = 3
    l.new(tc.outputs["Object"], noise.inputs["Vector"])
    bump = n.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.10; bump.inputs["Distance"].default_value = 0.00003
    l.new(noise.outputs["Fac"], bump.inputs["Height"]); l.new(bump.outputs["Normal"], b.inputs["Normal"])
    mr = n.new("ShaderNodeMapRange"); mr.inputs["To Min"].default_value = rough - 0.06; mr.inputs["To Max"].default_value = rough + 0.06
    l.new(noise.outputs["Fac"], mr.inputs["Value"]); l.new(mr.outputs["Result"], b.inputs["Roughness"])
    return m
def gloss(name, color):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = P(m)
    b.inputs["Base Color"].default_value = color; b.inputs["Roughness"].default_value = 0.16; b.inputs["Coat Weight"].default_value = 0.5; b.inputs["Coat Roughness"].default_value = 0.04
    return m
MATS = {"black": pla("哑光黑 PLA", srgb(CFG.get("black", "#141416")), 0.48, 0), "white": pla("哑光白 PLA", srgb("#E9E8E4"), 0.46, 0.08),
        "gloss": gloss("亮面白", srgb("#F4F4F2")), "grey": pla("示意灰", srgb("#8A8A8C"), 0.5, 0)}
objs = []
for p in CFG["parts"]:
    bpy.ops.wm.stl_import(filepath=os.path.expanduser(p["stl"]), global_scale=M)
    o = bpy.context.selected_objects[0]; o.data.materials.append(MATS[p.get("mat", "black")])
    bpy.context.view_layer.objects.active = o; bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    if p.get("rot"): o.rotation_euler = Euler([math.radians(v) for v in p["rot"]])
    if p.get("loc"): o.location = Vector(p["loc"]) * M
    objs.append(o)
bpy.context.view_layer.update()
pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
lo = Vector([min(v[i] for v in pts) for i in range(3)]); hi = Vector([max(v[i] for v in pts) for i in range(3)])
if CFG.get("drop", True):
    for o in objs: o.location.z -= lo.z
    hi.z -= lo.z; lo.z = 0
cen = (lo + hi) / 2; cen.x = (lo.x + hi.x) / 2
for o in objs: o.location.x -= cen.x; o.location.y -= cen.y
lo.x -= cen.x; hi.x -= cen.x; lo.y -= cen.y; hi.y -= cen.y; cen = (lo + hi) / 2
RAD = (hi - lo).length / 2; K = RAD / 0.05
TGT = Vector(CFG["tgt"]) * M if CFG.get("tgt") else cen
FR = CFG["r"] * M if CFG.get("r") else RAD
bpy.ops.mesh.primitive_plane_add(size=max(0.5, 10 * RAD)); gnd = bpy.context.active_object; gnd.is_shadow_catcher = True
world = bpy.data.worlds.new("影棚"); sc.world = world; world.use_nodes = True; wn = world.node_tree.nodes; wl = world.node_tree.links
bg = next(x for x in wn if x.type == "BACKGROUND")
hdrs = glob.glob("/Applications/Blender.app/Contents/Resources/*/datafiles/studiolights/world/studio.exr")
if hdrs:
    env = wn.new("ShaderNodeTexEnvironment"); env.image = bpy.data.images.load(hdrs[0]); mp = wn.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value[2] = math.radians(120)
    tcw = wn.new("ShaderNodeTexCoord"); wl.new(tcw.outputs["Generated"], mp.inputs["Vector"]); wl.new(mp.outputs["Vector"], env.inputs["Vector"]); wl.new(env.outputs["Color"], bg.inputs["Color"])
DARK = all(p.get("mat", "black") == "black" for p in CFG["parts"])
bg.inputs["Strength"].default_value = CFG.get("hdr", 0.10 if DARK else 0.05)
prod = bpy.data.collections.new("产品"); col.children.link(prod)
for o in objs:
    for c in list(o.users_collection): c.objects.unlink(o)
    prod.objects.link(o)
def light(name, loc, sx, sy, w, color=(1, 1, 1), only=False):
    L = bpy.data.lights.new(name, "AREA"); L.shape = "RECTANGLE"; L.size, L.size_y = sx * K, sy * K; L.energy = w * K * K; L.color = color
    o = bpy.data.objects.new(name, L); col.objects.link(o); o.location = cen + Vector(loc) * K
    o.rotation_euler = (cen - o.location).to_track_quat("-Z", "Y").to_euler(); o.visible_camera = False
    if only: o.light_linking.receiver_collection = prod; o.light_linking.blocker_collection = prod
light("顶光", (0, 0.02, 0.58), 1.0, 1.0, 3.0 if DARK else 4.0)
if DARK:
    light("主光", (-0.38, 0.18, 0.34), 0.6, 0.4, 6.0, (1.0, 0.97, 0.93), True)
    light("长条光", (-0.34, -0.10, 0.36), 0.50, 0.08, 4.0, (1, 1, 1), True)
    light("轮廓光", (0.30, 0.32, 0.22), 0.12, 0.40, 6.0, (0.88, 0.93, 1.0), True)
    light("正面补光", (0.10, -0.42, 0.16), 0.40, 0.40, CFG.get("front", 1.5), (1, 1, 1), True)
else:
    light("主光", (-0.38, 0.18, 0.34), 0.45, 0.30, 5.0, (1.0, 0.97, 0.93), True)
    light("轮廓光", (0.30, 0.30, 0.20), 0.10, 0.40, 2.0, (0.88, 0.93, 1.0), True)
    light("补光", (0.40, -0.28, 0.12), 0.40, 0.40, 0.5, (1, 1, 1), True)
lens = CFG.get("lens", 100); ratio = CFG.get("ratio", [4, 3])
cd = bpy.data.cameras.new("相机"); cd.lens = lens; cd.sensor_width = 36
fov_v = 2 * math.atan(36 * ratio[1] / ratio[0] / 2 / lens)
dist = FR / (math.tan(fov_v / 2) * CFG.get("fill", 1.05))
cam = bpy.data.objects.new("相机", cd); col.objects.link(cam); cam.location = TGT + Vector(CFG.get("dir", [-0.45, -1, 0.42])).normalized() * dist
cam.rotation_euler = (TGT - cam.location).to_track_quat("-Z", "Y").to_euler(); sc.camera = cam
cd.dof.use_dof = True; cd.dof.aperture_fstop = CFG.get("fs", 11); cd.dof.focus_distance = dist; cd.clip_start = dist / 100; cd.clip_end = dist * 20
sc.render.engine = "CYCLES"
try:
    pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "METAL"; pr.get_devices()
    for dv in pr.devices: dv.use = True
    sc.cycles.device = "GPU"
except Exception as e: print("CPU:", e)
sc.cycles.samples = SAMPLES; sc.cycles.use_denoising = True; sc.cycles.use_adaptive_sampling = True; sc.cycles.max_bounces = 10
sc.render.film_transparent = True; sc.render.resolution_x = WIDTH; sc.render.resolution_y = int(WIDTH * ratio[1] / ratio[0])
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Base Contrast"; sc.view_settings.exposure = CFG.get("expo", -0.1 if DARK else 0.1)
tp = os.path.splitext(OUT)[0] + "_透明.png"; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.render.filepath = tp; bpy.ops.render.render(write_still=True)
code = ("from PIL import Image;import sys;s=Image.open(sys.argv[1]).convert('RGBA');r,g,b,a=s.split();k=float(sys.argv[3]);"
        "a=a.point(lambda v: v if v>=250 else int(v*k));s=Image.merge('RGBA',(r,g,b,a));"
        "Image.alpha_composite(Image.new('RGBA',s.size,(255,255,255,255)),s).convert('RGB').save(sys.argv[2])")
subprocess.run(["/usr/bin/python3", "-c", code, tp, OUT, str(CFG.get("shadow", 0.6))], check=True)
print("@@DONE", OUT)
