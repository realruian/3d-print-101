# 用场景文件里现有的灯光和相机，把每个相机都渲染一遍，存到 .blend 所在的文件夹
# 用法：blender -b <场景.blend> -P render_cameras.py
import bpy, os
sc = bpy.context.scene
outdir = os.path.dirname(bpy.data.filepath)
keep = sc.camera
for o in sorted([o for o in sc.objects if o.type == "CAMERA"], key=lambda o: o.name):
    sc.camera = o
    sc.render.filepath = os.path.join(outdir, o.name + ".png")
    bpy.ops.render.render(write_still=True)
    print("rendered", o.name)
sc.camera = keep
