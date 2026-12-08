#!/usr/bin/env python3
"""沿行程做三维求交：会动的件每到一个位置，算它和别的件重叠多少立方毫米。

  python3 -I 行程求交.py 模型.scad --var travel --at 0,10,20,93,94 \\
      --pair '挡块碰外壳=moving(travel) stopper(); | union(){ case(); desk(); }' \\
      --pair '抽屉碰外壳=moving(travel) drawer(); | case();' \\
      -D 'part="none"'

- 模型.scad 里要有能单独调用的模块（零件、移动），并且有办法让文件自己什么都不画（上例 part="none"）。
- --var 是 .scad 里表示位置的变量名，--at 是要算的位置（逗号分隔，或 起:止:步长）。
- --pair '名字=A | B'：A、B 是 OpenSCAD 语句，算 intersection(){A B} 的体积。可重复。
- -D 原样传给 openscad，可重复。
- 输出每个位置每一对的重叠体积；加 --bbox 同时给重叠处的包围盒，方便找是哪里碰。

读结果的注意点（打印经验.md「模拟与核对」）：
- 先拿没改过的原模型跑一遍当基线：不随位置变的重叠多半是原设计自带的过盈。
- 会弯的件（弹片）按刚体算一定会碰，把「不该碰的刚性部分」单独切出来做一对。
- 0 只说明模型上不碰，公差和松紧要看实物。
"""
import argparse, os, struct, subprocess, sys, tempfile, shutil


def positions(spec):
    out = []
    for part in spec.split(","):
        if ":" in part:
            a, b, s = (float(x) for x in part.split(":"))
            n = int(round((b - a) / s))
            out += [a + i * s for i in range(n + 1)]
        else:
            out.append(float(part))
    return out


def read_stl(path):
    """二进制 STL → (体积, 包围盒)；文件不存在或是空的返回 (0, None)"""
    if not os.path.exists(path) or os.path.getsize(path) < 134:
        return 0.0, None
    with open(path, "rb") as f:
        f.read(80)
        n = struct.unpack("<I", f.read(4))[0]
        v = 0.0
        lo, hi = [1e18] * 3, [-1e18] * 3
        for _ in range(n):
            d = struct.unpack("<12fH", f.read(50))
            a, b, c = d[3:6], d[6:9], d[9:12]
            v += (a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0]) + a[2] * (b[0] * c[1] - b[1] * c[0])) / 6
            for p in (a, b, c):
                for i in range(3):
                    lo[i] = min(lo[i], p[i]); hi[i] = max(hi[i], p[i])
    return abs(v), [(round(lo[i], 2), round(hi[i], 2)) for i in range(3)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("scad")
    ap.add_argument("--var", required=True)
    ap.add_argument("--at", required=True)
    ap.add_argument("--pair", action="append", required=True)
    ap.add_argument("-D", dest="defs", action="append", default=[])
    ap.add_argument("--bbox", action="store_true")
    a = ap.parse_args()

    scad = os.path.abspath(a.scad)
    if not os.path.exists(scad):
        sys.exit(f"找不到 {scad}")
    pairs = []
    for p in a.pair:
        name, expr = p.split("=", 1)
        A, B = expr.split("|", 1)
        pairs.append((name.strip(), A.strip(), B.strip()))

    work = tempfile.mkdtemp(prefix="sweep_")   # 输出目录不存在时 OpenSCAD 不报错也不出文件，会被当成「不碰」
    try:
        # 先确认 openscad 真能出文件：拿第一对的 A 单独导出，空的说明模块名写错或 .scad 有错
        probe = os.path.join(work, "probe.scad"); pst = os.path.join(work, "probe.stl")
        open(probe, "w", encoding="utf-8").write(f"include <{scad}>\n{pairs[0][1]}\n")
        r = subprocess.run(["openscad", "--backend=manifold", "--export-format", "binstl", "-o", pst, probe,
                            "-D", f"{a.var}={positions(a.at)[0]}", *sum((["-D", d] for d in a.defs), [])],
                           capture_output=True, text=True)
        if read_stl(pst)[0] == 0:
            sys.exit("第一对的 A 导不出实体，检查模块名和 -D：\n" + r.stderr[-1500:])

        print(f"{a.var:>8}  " + "  ".join(f"{n:>14}" for n, _, _ in pairs) + "   （重叠体积 mm³）")
        for pos in positions(a.at):
            row = []
            for i, (name, A, B) in enumerate(pairs):
                sp = os.path.join(work, f"p{i}.scad"); st = os.path.join(work, f"p{i}.stl")
                open(sp, "w", encoding="utf-8").write(f"include <{scad}>\nintersection() {{ {A} {B} }}\n")
                if os.path.exists(st):
                    os.remove(st)
                subprocess.run(["openscad", "--backend=manifold", "--export-format", "binstl", "-o", st, sp,
                                "-D", f"{a.var}={pos}", *sum((["-D", d] for d in a.defs), [])],
                               capture_output=True, text=True)
                row.append(read_stl(st))
            line = f"{pos:8.2f}  " + "  ".join(f"{v:14.3f}" for v, _ in row)
            if a.bbox:
                line += "   " + " ; ".join(f"{pairs[i][0]} {bb}" for i, (v, bb) in enumerate(row) if bb)
            print(line, flush=True)
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    main()
