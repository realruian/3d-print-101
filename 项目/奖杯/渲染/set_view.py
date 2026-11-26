# 把 .blend 里所有 3D 视图设成：渲染预览、隐藏叠加线框、从当前相机看
import bpy, sys
blend = sys.argv[sys.argv.index("--") + 1]
n = 0
for scr in bpy.data.screens:
    for area in scr.areas:
        if area.type != "VIEW_3D": continue
        sp = area.spaces[0]
        sp.shading.type = "RENDERED"
        sp.overlay.show_overlays = False
        sp.show_gizmo = False
        sp.region_3d.view_perspective = "CAMERA"
        n += 1
bpy.context.scene.frame_set(1)
bpy.ops.wm.save_mainfile(filepath=blend)
print("viewports set:", n)
