# 把场景里的奖杯换成新导出的 STL（灯光、相机、材质都不动）
# 用法：blender -b <场景.blend> -P replace_model.py -- <立着导出的 STL>
import bpy, sys, math

stl = sys.argv[sys.argv.index("--") + 1]
old = bpy.data.objects["INNATE_trophy"]
mats = list(old.data.materials)
cols = list(old.users_collection)
bpy.data.objects.remove(old, do_unlink=True)

bpy.ops.wm.stl_import(filepath=stl, global_scale=0.01)
obj = bpy.context.selected_objects[0]
obj.name = "INNATE_trophy"
obj.location = (-0.3, 0.2, 0)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.transform_apply(location=True)
try:
    bpy.ops.object.shade_auto_smooth(angle=math.radians(35))
except Exception:
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
for m in mats:
    obj.data.materials.append(m)
for c in obj.users_collection:
    c.objects.unlink(obj)
for c in cols:
    c.objects.link(obj)
bpy.ops.wm.save_mainfile()
print("模型已替换")
