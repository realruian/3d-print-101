# 分段层高：给 bambu_slice.py 切好的 .gcode.3mf 加「高度范围修改器」（每段一个层高），再用命令行重切。
# 用法：python3 -I 分段层高.py 输入.gcode.3mf 输出.gcode.3mf 1 '[[0,2.5,0.08],[2.5,17,0.16],[17,23,0.08]]'
#   第 3 个参数：对象序号，盘上第一个模型 = 1（不是 model_settings 里的 id）；只给这一个对象分段，其他对象用工艺预设的层高
#   第 4 个参数：[[起 z, 止 z, 层高], ...]，z 是打印高度（mm，热床上）
#   一盘几个对象各自分段：第 3 个参数写 -，第 4 个写 '{"front.stl": [[...]], "rear.stl": [[...]]}'（按模型名；也可写序号）
#   注意：多个模型时 Bambu 自动排盘会打乱顺序（12-03 后壳排到了第 1 个），所以按名字给，脚本自己查序号
# 写进 3mf 的是 Metadata/layer_config_ranges.xml，图形界面打开会显示成高度范围修改器。
# （Metadata/layer_heights_profile.txt 写了不生效，12-03 试过）
import sys, zipfile, subprocess, tempfile, os, shutil, re, json
src, dst, oid = sys.argv[1], sys.argv[2], sys.argv[3]
SEGS = json.loads(sys.argv[4])
OBJS = SEGS if oid == "-" else {oid: SEGS}
def name_to_index(path):
    # 序号 = 3D/3dmodel.model 里 <object> 的先后顺序；名字在 model_settings.config
    with zipfile.ZipFile(path) as z:
        order = re.findall(r'<object id="(\d+)"', z.read("3D/3dmodel.model").decode())
        ms = z.read("Metadata/model_settings.config").decode()
    names = dict(re.findall(r'<object id="(\d+)">\s*<metadata key="name" value="([^"]*)"', ms))
    return {names.get(i): str(k + 1) for k, i in enumerate(order)}
idx = name_to_index(src)
OBJS = {(k if k.isdigit() else idx[k]): v for k, v in OBJS.items()}
print("分段对象：", {k: n for n, k in idx.items() if k in OBJS})
work = tempfile.mkdtemp()
inp = os.path.join(work, "in.3mf")
with zipfile.ZipFile(src) as zi, zipfile.ZipFile(inp, "w", zipfile.ZIP_DEFLATED) as zo:
    for it in zi.infolist():
        if it.filename.endswith(".gcode") or it.filename.endswith(".md5"): continue
        zo.writestr(it, zi.read(it.filename))
    # 高度范围修改器：每段一个层高
    xml = '<?xml version="1.0" encoding="utf-8"?>\n<objects>\n'
    for o, segs in OBJS.items():
        xml += ' <object id="%s">\n' % o
        for a0, a1, h in segs:
            xml += '  <range min_z="%g" max_z="%g">\n   <option opt_key="extruder">0</option>\n   <option opt_key="layer_height">%g</option>\n  </range>\n' % (a0, a1, h)
        xml += ' </object>\n'
    xml += '</objects>\n'
    zo.writestr("Metadata/layer_config_ranges.xml", xml)
APP = "/Applications/BambuStudio.app/Contents/MacOS/BambuStudio"
r = subprocess.run([APP, "--slice", "0", "--outputdir", work, "--export-3mf", "out.gcode.3mf", inp], capture_output=True, text=True, cwd=work)
out = os.path.join(work, "out.gcode.3mf")
if not os.path.exists(out): print(r.stdout[-2000:], r.stderr[-2000:]); sys.exit(1)
shutil.move(out, dst)
with zipfile.ZipFile(dst) as z:
    g = z.read([n for n in z.namelist() if n.endswith(".gcode")][0]).decode("utf-8", "ignore")[:20000]
print(re.search(r"total estimated time: ([^\n;]+)", g).group(1), "·", re.search(r"total layer number: (\d+)", g).group(1), "层")
