# 给已有的场景文件换成无缝背景：阴影捕捉器地面 + 纯色环境
# 用法：blender -b <场景.blend> -P fix_backdrop.py
import bpy, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import build_shadow_catcher, setup_world

col = bpy.data.collections.get("背景") or bpy.context.scene.collection
for name in ("backdrop", "floor_shadow_catcher"):
    old = bpy.data.objects.get(name)
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
build_shadow_catcher(col)
setup_world(bpy.context.scene)
bpy.ops.wm.save_mainfile()
print("背景已更新")
