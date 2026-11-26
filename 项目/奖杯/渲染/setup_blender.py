# 整理 Blender 界面和偏好设置（需要用带界面的方式运行，做完自动保存并退出）
# 用法：/Applications/Blender.app/Contents/MacOS/Blender <场景.blend> --python setup_blender.py -- <保存路径> <是否改偏好设置 0/1>
#
# 一、偏好设置（对所有文件生效，存在 ~/Library/Application Support/Blender/5.3/config/）
#   - 模拟数字键盘：Mac 键盘没有小键盘，打开后用顶排数字键切视角（0 = 相机视角，1/3/7 = 前/右/顶视图）
#   - 绕选中物体旋转、缩放到鼠标位置：转视角时不会“飞走”
#   - Cycles 用 Metal GPU 渲染：不改的话视图里的渲染预览走 CPU，慢很多
#   - 状态栏显示场景统计（面数、物体数）
# 二、这个场景文件
#   - 去掉底部时间轴（静帧渲染用不到）
#   - 工作区只留 Layout（摆灯摆相机）、Shading（调材质）、Rendering（看渲染结果）
#   - 大纲里按 模型 / 灯光 / 相机 / 背景 分组
#   - 视图：渲染预览、隐藏线框、从当前相机看；预览开降噪，几秒就能看清
import bpy, sys

argv = sys.argv[sys.argv.index("--") + 1:]
save_path, do_prefs = argv[0], argv[1] == "1"
KEEP_WS = ["Layout", "Shading", "Rendering"]


def set_prefs():
    p = bpy.context.preferences
    p.inputs.use_emulate_numpad = True
    p.inputs.use_rotate_around_active = True
    p.inputs.use_zoom_to_mouse = True
    p.view.show_statusbar_stats = True
    cy = p.addons["cycles"].preferences
    cy.compute_device_type = "METAL"
    cy.get_devices()
    for d in cy.devices:
        d.use = True
    bpy.ops.wm.save_userpref()
    print("偏好设置已保存")


def organize_collections():
    sc = bpy.context.scene
    groups = {"模型": [], "灯光": [], "相机": [], "背景": []}
    for o in list(sc.collection.objects):
        if o.type == "LIGHT" or o.name == "light_target":
            groups["灯光"].append(o)
        elif o.type == "CAMERA" or o.name.endswith("_target"):
            groups["相机"].append(o)
        elif o.name == "backdrop":
            groups["背景"].append(o)
        elif o.type == "MESH":
            groups["模型"].append(o)
    for name, objs in groups.items():
        if not objs:
            continue
        col = bpy.data.collections.get(name) or bpy.data.collections.new(name)
        if col.name not in sc.collection.children:
            sc.collection.children.link(col)
        for o in objs:
            col.objects.link(o)
            sc.collection.objects.unlink(o)


# 界面操作要等 Blender 刷新后才生效，所以拆成几步，每步之间隔一小段时间
def delete_workspace(ws_name):
    # workspace.delete 只删当前激活的工作区：先切过去，下一次刷新再删
    def step():
        win = bpy.context.window_manager.windows[0]
        ws = bpy.data.workspaces.get(ws_name)
        if ws is None:
            return None
        if win.workspace != ws:
            win.workspace = ws
            return 0.5
        with bpy.context.temp_override(window=win):
            bpy.ops.workspace.delete()
        return 0.5                          # 下一轮确认已删掉
    return step


def close_timelines_in(ws_name):
    def step():
        win = bpy.context.window_manager.windows[0]
        if win.workspace.name != ws_name:
            win.workspace = bpy.data.workspaces[ws_name]
            return 0.5                      # 等切换完成再来
        scr = win.screen
        for area in list(scr.areas):
            if area.type == "DOPESHEET_EDITOR":
                with bpy.context.temp_override(window=win, screen=scr, area=area):
                    bpy.ops.screen.area_close()
        return None
    return step


def step_views_and_save():
    win = bpy.context.window_manager.windows[0]
    win.workspace = bpy.data.workspaces["Layout"]
    for s in bpy.data.screens:
        for area in s.areas:
            if area.type == "VIEW_3D":
                sp = area.spaces[0]
                sp.shading.type = "RENDERED"
                sp.overlay.show_overlays = False
                sp.show_gizmo = False
                sp.region_3d.view_perspective = "CAMERA"
            elif area.type == "PROPERTIES":
                area.spaces[0].context = "RENDER"
    bpy.ops.wm.save_as_mainfile(filepath=save_path)
    print("场景已保存：", save_path)
    print("工作区：", [w.name for w in bpy.data.workspaces])


DROP_WS = ["Modeling", "Sculpting", "UV Editing", "Texture Paint", "Animation",
           "Compositing", "Geometry Nodes", "Scripting"]
STEPS = ([delete_workspace(n) for n in DROP_WS]
         + [close_timelines_in("Rendering"), close_timelines_in("Layout"), step_views_and_save])


def run():
    try:
        if do_prefs:
            set_prefs()
        sc = bpy.context.scene
        sc.cycles.preview_samples = 256
        sc.cycles.use_preview_denoising = True
        sc.frame_set(1)
        organize_collections()
    except Exception:
        import traceback; traceback.print_exc()
    queue = list(STEPS)

    def tick():
        try:
            if not queue:
                bpy.ops.wm.quit_blender()
                return None
            r = queue[0]()
            if r is None:
                queue.pop(0)
            return 0.8
        except Exception:
            import traceback; traceback.print_exc()
            bpy.ops.wm.quit_blender()
            return None
    bpy.app.timers.register(tick, first_interval=0.5)
    return None


bpy.app.timers.register(run, first_interval=1.5)
