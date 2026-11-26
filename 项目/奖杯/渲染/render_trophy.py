# Blender 渲染脚本：黑色哑光 PLA 奖杯 + 影棚灯光
# 用法：blender -b -P render_trophy.py -- <stl> <输出目录> <blend 保存路径> <采样数> <分辨率缩放%> [只渲染的镜头名,...]
import bpy, sys, math, os
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
stl, outdir, blendpath, samples, pct = argv[0], argv[1], argv[2], int(argv[3]), int(argv[4])
only = argv[5].split(",") if len(argv) > 5 else None
os.makedirs(outdir, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

# ---------- 模型（毫米 → 1 个单位 = 100 mm）----------
bpy.ops.wm.stl_import(filepath=stl, global_scale=0.01)
obj = bpy.context.selected_objects[0]
obj.name = "INNATE_trophy"
# 模型范围 x 0..0.6, y -0.4..0, z 0..1.2，挪到中心
obj.location = (-0.3, 0.2, 0)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.transform_apply(location=True)
try:
    bpy.ops.object.shade_auto_smooth(angle=math.radians(35))
except Exception:
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import principled, build_shadow_catcher, setup_world

# 黑色哑光 PLA：很深的灰，不是纯黑；粗糙度中等，边缘才会有一道柔和的亮线
obj.data.materials.append(principled("Black matte PLA", (0.018, 0.018, 0.02), 0.42))

# ---------- 无缝背景：阴影捕捉器地面 + 纯色环境 ----------
build_shadow_catcher(sc.collection)

# ---------- 灯光 ----------
target = bpy.data.objects.new("light_target", None)
target.location = (0, 0, 0.6)
sc.collection.objects.link(target)

def area(name, loc, size, power, shape="SQUARE", size_y=None, color=(1, 1, 1)):
    l = bpy.data.lights.new(name, "AREA")
    l.shape = shape
    l.size = size
    if size_y: l.size_y = size_y
    l.energy = power
    l.color = color
    o = bpy.data.objects.new(name, l)
    o.location = loc
    sc.collection.objects.link(o)
    c = o.constraints.new("TRACK_TO"); c.target = target
    c.track_axis = "TRACK_NEGATIVE_Z"; c.up_axis = "UP_Y"
    return o

area("key_softbox",  (-2.6, -3.0, 3.0), 2.5, 900)                       # 主光：左前上方大柔光箱
area("fill",         ( 3.2, -2.6, 1.0), 3.0, 180, color=(0.95, 0.97, 1)) # 补光：右前方，压暗部
area("top_strip",    ( 0.0,  2.2, 3.6), 4.0, 900, "RECTANGLE", 0.6)      # 顶后条灯：勾出顶面和正面上沿的亮线
area("right_strip",  ( 2.6,  0.6, 1.4), 0.5, 500, "RECTANGLE", 3.2)      # 右侧竖条灯：勾出右侧竖边的亮线
area("left_strip",   (-2.8,  0.8, 1.4), 0.5, 300, "RECTANGLE", 3.2)      # 左侧竖条灯

setup_world(sc)

# ---------- 镜头 ----------
def camera(name, loc, look, lens):
    cam = bpy.data.cameras.new(name); cam.lens = lens
    cam.dof.use_dof = False
    o = bpy.data.objects.new(name, cam); o.location = loc
    sc.collection.objects.link(o)
    t = bpy.data.objects.new(name + "_target", None); t.location = look
    sc.collection.objects.link(t)
    c = o.constraints.new("TRACK_TO"); c.target = t
    c.track_axis = "TRACK_NEGATIVE_Z"; c.up_axis = "UP_Y"
    return o

cams = [
    camera("01_斜视",     ( 1.75, -3.5, 1.45), (0.0, -0.05, 0.6), 85),
    camera("02_正面",     ( 0.0,  -4.3, 0.8),  (0.0, -0.05, 0.6), 85),
    camera("03_顶角特写", ( 1.05, -1.5, 1.75), (0.22, -0.25, 1.08), 100),
    camera("04_分缝特写", ( 1.0,  -1.55, 0.62), (0.18, -0.25, 0.32), 100),
]

# ---------- 渲染设置 ----------
sc.render.engine = "CYCLES"
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for d in prefs.devices: d.use = True
    sc.cycles.device = "GPU"
except Exception as e:
    print("GPU 不可用，用 CPU：", e)
sc.cycles.samples = samples
sc.cycles.use_denoising = True
# 视图里的实时预览：按屏幕原始分辨率算（Retina 屏默认会降一半），采样更多、降噪更细，不发糊
sc.render.preview_pixel_size = "1"
sc.cycles.preview_samples = 1024
sc.cycles.preview_adaptive_threshold = 0.02
sc.cycles.use_preview_denoising = True
sc.cycles.preview_denoising_prefilter = "ACCURATE"
sc.cycles.preview_denoising_start_sample = 8
sc.render.resolution_x, sc.render.resolution_y = 1600, 2000
sc.render.resolution_percentage = pct
sc.render.image_settings.file_format = "PNG"
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.view_settings.exposure = -1.6
sc.camera = cams[0]

bpy.ops.wm.save_as_mainfile(filepath=blendpath)

for c in cams:
    if only and c.name not in only: continue
    sc.camera = c
    sc.render.filepath = os.path.join(outdir, c.name + ".png")
    bpy.ops.render.render(write_still=True)
    print("rendered", c.name)
sc.camera = cams[0]
bpy.ops.wm.save_as_mainfile(filepath=blendpath)
