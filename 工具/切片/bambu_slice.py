#!/usr/bin/env python3
"""用 Bambu Studio 命令行切片（不用点界面）。

  python3 -I bambu_slice.py 模型.stl [更多.stl] -o 输出目录 [选项]

选项：
  --machine  打印机预设名，默认 "Bambu Lab X2D 0.4 nozzle"
  --process  工艺预设名，默认 "0.20mm Standard @BBL X2D"
  --filament 耗材预设名，默认 "Bambu PLA Basic @BBL X2D 0.4 nozzle"
  --set 键=值  覆盖任意参数，可重复，如 --set wall_loops=3 --set enable_support=0
  --name     输出文件名（不含扩展名），默认取第一个模型名
  --color    耗材颜色，如 "#FFFFFF"。发送时 Bambu 按颜色自动对应 AMS 槽，不设就是默认绿色，会对到别的槽
  --bed      热床类型，默认 "Textured PEI Plate"（纹理 PEI）。不设的话命令行按 Cool Plate 切，热床只有 35°C
  --arrange  1 自动摆放（默认）/ 0 保持模型里的位置（模型要已经在热床坐标里）

输出：<名字>.gcode.3mf（双击在 Bambu Studio 打开后直接点「打印」）+ 终端打印时间、用料。
预设从 Bambu Studio 自带的 profiles 里按 inherits 链展开成完整配置，命令行需要完整配置。
覆盖过的参数会登记进 3mf 的 different_settings_to_system：图形界面打开 3mf 时只保留登记过的修改，
没登记的会被换回预设（见 05_3D打印/打印经验.md）。
"""
import argparse, json, os, re, subprocess, sys, zipfile, tempfile, shutil

APP = "/Applications/BambuStudio.app/Contents/MacOS/BambuStudio"
PROFILES = "/Applications/BambuStudio.app/Contents/Resources/profiles/BBL"


def index(kind):
    """kind: machine / process / filament → {name: path}"""
    out = {}
    for root, _, files in os.walk(os.path.join(PROFILES, kind)):
        for f in files:
            if f.endswith(".json"):
                p = os.path.join(root, f)
                try:
                    n = json.load(open(p, encoding="utf-8")).get("name")
                except Exception:
                    continue
                if n:
                    out[n] = p
    return out


def flatten(kind, name, idx):
    if name not in idx:
        sys.exit(f"找不到{kind}预设：{name}")
    d = json.load(open(idx[name], encoding="utf-8"))
    parent = d.get("inherits")
    base = flatten(kind, parent, idx) if parent else {}
    # X2D 等新机型的开机 / 结束 / 换料 / 换层 G-code 放在 include 的模板里；不展开就会用通用模板（12-04 查出：开机只升到 205°C、在床左边画两条线）
    for inc in d.get("include", []):
        t = flatten(kind, inc, idx)
        base.update({k: v for k, v in t.items() if k not in ("name", "instantiation", "type", "from", "setting_id")})
    base.update({k: v for k, v in d.items() if k != "include"})
    return base


def model_id(printer_model):
    """打印机型号 → 型号代码（X2D = N6），写进 slice_info，否则发送时可能认不出机型"""
    for root, _, files in os.walk(os.path.join(PROFILES, "machine")):
        for f in files:
            if f.endswith(".json"):
                d = json.load(open(os.path.join(root, f), encoding="utf-8"))
                if d.get("type") == "machine_model" and d.get("name") == printer_model:
                    return d.get("model_id", "")
    return ""


def register(path3mf, changed, mid=""):
    """把覆盖过的参数写进 different_settings_to_system：[工艺, 耗材…, 打印机]"""
    tmp = path3mf + ".tmp"
    with zipfile.ZipFile(path3mf) as zin, zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            data = zin.read(item.filename)
            if item.filename == "Metadata/project_settings.config":
                ps = json.loads(data)
                d = ps.get("different_settings_to_system") or ["", "", ""]
                def add(i, keys):
                    cur = set(filter(None, d[i].split(";")))
                    d[i] = ";".join(sorted(cur | keys))
                add(0, changed["process"])
                for i in range(1, len(d) - 1):
                    add(i, changed["filament"])
                add(len(d) - 1, changed["machine"])
                ps["different_settings_to_system"] = d
                data = json.dumps(ps, ensure_ascii=False, indent=4).encode("utf-8")
            elif item.filename == "Metadata/slice_info.config" and mid:
                data = data.replace(b'key="printer_model_id" value=""', f'key="printer_model_id" value="{mid}"'.encode())
            zout.writestr(item, data)
    os.replace(tmp, path3mf)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("models", nargs="+")
    ap.add_argument("-o", "--outdir", required=True)
    ap.add_argument("--machine", default="Bambu Lab X2D 0.4 nozzle")
    ap.add_argument("--process", default="0.20mm Standard @BBL X2D")
    ap.add_argument("--filament", default="Bambu PLA Basic @BBL X2D 0.4 nozzle")
    ap.add_argument("--set", action="append", default=[])
    ap.add_argument("--name")
    ap.add_argument("--arrange", default="1")
    ap.add_argument("--color")
    ap.add_argument("--bed", default="Textured PEI Plate")   # 不设会是 Cool Plate，热床只开 35°C
    a = ap.parse_args()

    cfg = {}
    for kind, name in (("machine", a.machine), ("process", a.process), ("filament", a.filament)):
        c = flatten(kind, name, index(kind))
        c.pop("inherits", None)
        c["name"] = name
        c["from"] = "system"
        cfg[kind] = c

    # 覆盖：键在哪份配置里就改哪份；都没有就放工艺里。列表型参数（每个喷嘴 / 耗材一项）整列替换成同一个值
    changed = {"process": set(), "filament": set(), "machine": set()}
    sets = list(a.set) + ([f"filament_colour={a.color}"] if a.color else [])
    if not any(kv.startswith("curr_bed_type=") for kv in sets):
        sets.append(f"curr_bed_type={a.bed}")
    # 斜接缝：2.09 默认听耗材的 filament_scarf_seam_type（=none），工艺里的 seam_slope_type 不生效，要打开 override（12-04 查出）
    if any(kv.startswith("seam_slope_type=") and not kv.endswith("=none") for kv in sets) \
            and not any(kv.startswith("override_filament_scarf_seam_setting=") for kv in sets):
        sets.append("override_filament_scarf_seam_setting=1")
    for kv in sets:
        k, v = kv.split("=", 1)
        hit = ["filament"] if k.startswith("filament_") else \
              [kind for kind in ("process", "filament", "machine") if k in cfg[kind]] or ["process"]
        for kind in hit:
            old = cfg[kind].get(k)
            cfg[kind][k] = [v] * len(old) if isinstance(old, list) else v
            changed[kind].add(k)

    os.makedirs(a.outdir, exist_ok=True)
    name = a.name or os.path.splitext(os.path.basename(a.models[0]))[0]
    work = tempfile.mkdtemp(prefix="slice_")
    paths = {}
    for kind in cfg:
        paths[kind] = os.path.join(work, kind + ".json")
        json.dump(cfg[kind], open(paths[kind], "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    out3mf = os.path.abspath(os.path.join(a.outdir, name + ".gcode.3mf"))
    cmd = [APP, "--arrange", a.arrange,
           "--load-settings", f"{paths['machine']};{paths['process']}",
           "--load-filaments", paths["filament"],
           "--slice", "0", "--outputdir", work, "--export-3mf", name + ".gcode.3mf",   # 3mf 路径相对 outputdir
           *[os.path.abspath(m) for m in a.models]]
    r = subprocess.run(cmd, capture_output=True, text=True, cwd=work)
    tmp3mf = os.path.join(work, name + ".gcode.3mf")
    if os.path.exists(tmp3mf):
        shutil.move(tmp3mf, out3mf)
    if not os.path.exists(out3mf):
        print(r.stdout[-3000:], r.stderr[-3000:])
        sys.exit("切片失败（没生成 3mf），日志见上")

    register(out3mf, changed, model_id(cfg["machine"].get("printer_model", "")))

    gcode = ""
    with zipfile.ZipFile(out3mf) as z:
        g = [n for n in z.namelist() if n.endswith(".gcode")]
        if g:
            gcode = z.read(g[0]).decode("utf-8", "ignore")[:20000]
    t = re.search(r"total estimated time: ([^\n;]+)", gcode)
    w = re.search(r"total filament weight \[g\] : ([\d.]+)", gcode) or re.search(r"weight \[g\] : ([\d.]+)", gcode)
    layers = re.search(r"total layer number: (\d+)", gcode)
    print(f"已切片：{out3mf}")
    print(f"时间 {t.group(1).strip() if t else '?'} · 用料 {w.group(1) if w else '?'} g · {layers.group(1) if layers else '?'} 层")
    print(f"预设：{a.machine} / {a.process} / {a.filament}" + (f" · 覆盖 {', '.join(a.set)}" if a.set else ""))
    shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    main()
