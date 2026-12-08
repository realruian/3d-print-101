# 支撑屏蔽 / 强制支撑：给 bambu_slice.py 切好的 .gcode.3mf 加「支撑屏蔽」或「强制支撑」体（圆环 / 方块 / 球壳；类型名后加 + = 强制支撑），再用命令行重切。
# 12-05 superbot 整球后壳：树状支撑（tree auto）长进旋转卡口的环形槽（宽 2.4、深 5.7），槽里拆不干净、卡口会拧不动；
# bridge_no_support 对树状支撑不起作用，换普通支撑又会从热床外面长上来撑到球外表面和孔里 → 只在槽那一圈屏蔽。
# 用法：python3 -I 支撑屏蔽.py 输入.gcode.3mf 输出.gcode.3mf '[["ring",cx,cy,r0,r1,z0,z1], ["box",x0,y0,z0,x1,y1,z1], ["shell",cx,cy,cz,r0,r1]]'
#   坐标是热床坐标（mm，和 G-code 一样）；只对盘上第 1 个对象加
# 图形界面打开会显示成该对象下的「支撑屏蔽」零件，可以再拖动 / 删掉。
import sys, zipfile, subprocess, tempfile, os, shutil, re, json, math, uuid
src, dst, SH = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])

def ring(cx, cy, r0, r1, z0, z1, n=180):
    V, F = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        for r in (r0, r1):
            for z in (z0, z1): V.append((cx + r * math.cos(a), cy + r * math.sin(a), z))
    for i in range(n):
        j = (i + 1) % n; a, b = 4 * i, 4 * j          # 每个角度 4 点：内下、内上、外下、外上
        il, iu, ol, ou = a, a + 1, a + 2, a + 3; jl, ju, jo, jou = b, b + 1, b + 2, b + 3
        F += [(ol, jo, jou), (ol, jou, ou),            # 外圈
              (il, iu, ju), (il, ju, jl),              # 内圈
              (iu, ou, jou), (iu, jou, ju),            # 顶
              (il, jl, jo), (il, jo, ol)]              # 底
    return V, F

def shell(cx, cy, cz, r0, r1, nu=96, nv=48):
    """球壳（离球心 r0–r1 之间）：挡住贴着球外表面、从热床外面长上来的支撑（外表面开孔的顶会招来这种支撑）"""
    V, F = [], []
    for r in (r1, r0):
        for j in range(nv + 1):
            t = math.pi * j / nv
            for i in range(nu): a = 2 * math.pi * i / nu; V.append((cx + r * math.sin(t) * math.cos(a), cy + r * math.sin(t) * math.sin(a), cz + r * math.cos(t)))
    def q(k, j, i): return k * (nv + 1) * nu + j * nu + i % nu
    for k in (0, 1):
        for j in range(nv):
            for i in range(nu):
                a, b, c, d = q(k, j, i), q(k, j, i + 1), q(k, j + 1, i + 1), q(k, j + 1, i)
                F += [(a, d, c), (a, c, b)] if k == 0 else [(a, b, c), (a, c, d)]
    return V, F

def box(x0, y0, z0, x1, y1, z1):
    V = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    F = [(0, 2, 3), (0, 3, 1), (4, 5, 7), (4, 7, 6), (0, 1, 5), (0, 5, 4), (2, 6, 7), (2, 7, 3), (0, 4, 6), (0, 6, 2), (1, 3, 7), (1, 7, 5)]
    return V, F

work = tempfile.mkdtemp(); inp = os.path.join(work, "in.3mf")
with zipfile.ZipFile(src) as zi:
    top = zi.read("3D/3dmodel.model").decode()
    ms = zi.read("Metadata/model_settings.config").decode()
    comp = re.search(r'<component p:path="([^"]+)" objectid="(\d+)"[^>]*transform="([^"]+)"/>', top)
    path, oid, tr = comp.group(1), int(comp.group(2)), [float(v) for v in comp.group(3).split()]
    off = tr[9:12]                                                  # 零件网格是局部坐标，平移量在 transform 最后 3 个数
    objxml = zi.read(path.lstrip("/")).decode()
    new_objs, new_comps, new_parts = "", "", ""
    for k, s in enumerate(SH):
        kind = s[0].rstrip("+"); sub = "support_enforcer" if s[0].endswith("+") else "support_blocker"   # 名字后面加 + = 强制支撑
        lab = "强制支撑" if sub == "support_enforcer" else "支撑屏蔽"
        V, F = {"ring": ring, "box": box, "shell": shell}[kind](*s[1:])
        nid = oid + 1 + k
        vs = "".join(f'<vertex x="{x - off[0]:.4f}" y="{y - off[1]:.4f}" z="{z - off[2]:.4f}"/>' for x, y, z in V)
        fs = "".join(f'<triangle v1="{a}" v2="{b}" v3="{c}"/>' for a, b, c in F)
        new_objs += f'  <object id="{nid}" p:UUID="{uuid.uuid4()}" type="model"><mesh><vertices>{vs}</vertices><triangles>{fs}</triangles></mesh></object>\n'
        new_comps += f'    <component p:path="{path}" objectid="{nid}" p:UUID="{uuid.uuid4()}" transform="{comp.group(3)}"/>\n'
        m = f"1 0 0 {off[0]} 0 1 0 {off[1]} 0 0 1 {off[2]} 0 0 0 1"
        new_parts += (f'    <part id="{2 + k}" subtype="{sub}">\n      <metadata key="name" value="{lab}{k + 1}"/>\n'
                      f'      <metadata key="matrix" value="{m}"/>\n    </part>\n')
    objxml = objxml.replace(" </resources>", new_objs + " </resources>", 1)
    top = top.replace(comp.group(0), comp.group(0) + "\n" + new_comps.rstrip("\n"), 1)
    ms = re.sub(r'(<object id="\d+">.*?</part>\n)', lambda m_: m_.group(1) + new_parts, ms, count=1, flags=re.S)
    with zipfile.ZipFile(inp, "w", zipfile.ZIP_DEFLATED) as zo:
        for it in zi.infolist():
            n = it.filename
            if n.endswith(".gcode") or n.endswith(".md5"): continue
            data = {"3D/3dmodel.model": top, "Metadata/model_settings.config": ms, path.lstrip("/"): objxml}.get(n)
            zo.writestr(it, data.encode() if data is not None else zi.read(n))
APP = "/Applications/BambuStudio.app/Contents/MacOS/BambuStudio"
r = subprocess.run([APP, "--slice", "0", "--outputdir", work, "--export-3mf", "out.gcode.3mf", inp], capture_output=True, text=True, cwd=work)
out = os.path.join(work, "out.gcode.3mf")
if not os.path.exists(out): print(r.stdout[-2000:], r.stderr[-2000:]); sys.exit(1)
shutil.move(out, dst)
with zipfile.ZipFile(dst) as z:
    g = z.read([n for n in z.namelist() if n.endswith(".gcode")][0]).decode("utf-8", "ignore")[:20000]
    print("零件：", re.findall(r'subtype="([^"]+)"', z.read("Metadata/model_settings.config").decode()))
print(re.search(r"total estimated time: ([^\n;]+)", g).group(1), "·", re.search(r"total filament weight \[g\] : ([\d.]+)", g).group(1), "g ·", re.search(r"total layer number: (\d+)", g).group(1), "层")
