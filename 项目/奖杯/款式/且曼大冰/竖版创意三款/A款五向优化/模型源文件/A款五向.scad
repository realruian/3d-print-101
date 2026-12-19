// A 款五个优化方向（只用于在 Blender 里比较造型，不是打印文件）
// 以直切边版 A 款为底，每个方向单独改一处，最后一版把方向 1、2、3、5 合在一起。
//
//   dir = 0  现状：直切边版 A 款，和已经打出来的薄样一致
//   dir = 1  统一边语言：所有正面边、窗口内沿都用同一档 0.8 mm 45° 倒角，窗沿不再左右交替加宽
//   dir = 2  一整块：去掉上半部和底座之间的分缝槽，外壳是一整块，只留字这一个亮点
//   dir = 3  按立着打设计：窗口下沿加高托住 DABING，两行之间加一根横档托住 QIEMAN，字不再悬空
//   dir = 4  分缝落在锐边：分缝改成 45° 的 V 形槽，层纹的接头藏在槽底那条锐线里
//   dir = 5  平顶字面：每个字母是一个平顶，相邻字母高低交替 0.8 mm，两行相位相反；横笔不再被削
//   dir = 6  合并：1 + 2 + 3 + 5（方向 2 去掉了分缝，方向 4 就用不上了）
//
// 导出：openscad -D dir=3 -o A_3.stl A款五向.scad
// 导出的是打印姿态（背面朝下躺平），和之前的三款 STL 一样，Blender 里沿用同一套摆放。

// 开关要写在 include 前面：下面覆盖的 sq_edge 等变量会在原来定义的位置取值，那时这些开关必须已经有了
dir = 0;

U    = dir == 1 || dir == 6;   // 统一边语言
MONO = dir == 2 || dir == 6;   // 一整块
UP   = dir == 3 || dir == 6;   // 按立着打
VG   = dir == 4;               // V 形分缝
FLAT = dir == 5 || dir == 6;   // 平顶字面

variant = "A";
include <../../外壳优化/直切边版/模型源文件/直切边.scad>

// 统一后的倒角都是 0.8 mm（直接写数字：这几行会在原定义处取值，那时别的新变量还没有）
sq_edge     = U ? 0.8 : 0.5;
front_bevel = U ? 0.8 : 1.00;
sq_window   = U ? 0.8 : 0.4;

rail_t   = 1.6;  // 两行之间横档的厚度（方向 3）
rail     = true; // -D rail=false 去掉横档，只留窗台（精选方案里的参照用这个）
v_groove = 1.0;  // V 形分缝每侧的倒角（方向 4），槽宽 2 mm、深 1 mm
step_d   = 0.8;  // 平顶字面的高低差（方向 5）

// ---------- 窗口：方向 3 加窗台和横档 ----------
module window_2d() {
    difference() {
        translate([frame, frame]) square([width - 2 * frame, top_h - 2 * frame]);
        if (UP) {
            translate([frame - 1, frame - 1]) square([width - 2 * frame + 2, margin + 1 + eps]);
            ry = frame + margin + row_height() + row_space;
            if (rail) translate([frame - 1, ry - rail_t]) square([width - 2 * frame + 2, rail_t + eps]);
        }
    }
}

// ---------- 字面 ----------
// 方向 5：每个字母一个平顶，相邻字母高低交替
module step_plane(t, row_y, phase) {
    bw = text_width();
    k = row_scale(t, bw);
    st = stroke * k;
    gs = gap_letter * k;
    cw = line_counter(t, bw, st, gs);
    function gw(i) = g_stems(t[i]) * st + (g_stems(t[i]) - 1) * cw;
    function gx(i) = i == 0 ? 0 : gx(i - 1) + gw(i - 1) + gs;
    lo = face_z - step_d;
    pts = [for (i = [0 : len(t) - 1])
        let(h = (i + phase) % 2 == 0 ? face_z : lo)
        each [[gx(i), h], [gx(i) + gw(i), h]]];
    translate([frame + margin, row_y + row_height() + eps, 0]) rotate([90, 0, 0])
        linear_extrude(row_height() + 2 * eps)
            polygon(concat([[-1, 0], [-1, pts[0][1]]], pts,
                           [[bw + 1, pts[len(pts) - 1][1]], [bw + 1, 0]]));
}

module letters() {
    intersection() {
        linear_extrude(face_z + eps) letters_2d();
        if (FLAT) union() {
            step_plane(word, frame + margin + row_height() + row_space, 0);
            step_plane(word2, frame + margin, 1);
        } else union() {
            stem_plane(word, frame + margin + row_height() + row_space, true);
            stem_plane(word2, frame + margin, false);
        }
    }
}

// ---------- 外壳 ----------
// 一段外壳：clo / chi 是下端 / 上端正面边和轮廓角的倒角（0 = 平接），blo / bhi 是背面两端的倒角
function cham_pts(w, h, a, b) = concat(
    a > 0 ? [[a, 0], [w - a, 0], [w, a]] : [[0, 0], [w, 0]],
    b > 0 ? [[w, h - b], [w - b, h], [b, h], [0, h - b]] : [[w, h], [0, h]],
    a > 0 ? [[0, a]] : []);

function side_pts(h, clo, chi, blo, bhi) = concat(
    blo > 0 ? [[blo, 0]] : [[0, 0]],
    bhi > 0 ? [[h - bhi, 0], [h, bhi]] : [[h, 0]],
    chi > 0 ? [[h, depth - chi], [h - chi, depth]] : [[h, depth]],
    clo > 0 ? [[clo, depth], [0, depth - clo]] : [[0, depth]],
    blo > 0 ? [[0, blo]] : []);

module blk(w, h, clo, chi, blo, bhi) {
    intersection() {
        linear_extrude(depth) polygon(cham_pts(w, h, clo, chi));
        translate([0, h, 0]) rotate([90, 0, 0]) linear_extrude(h) sq_plan_2d(w);
        rotate([90, 0, 90]) linear_extrude(w) polygon(side_pts(h, clo, chi, blo, bhi));
    }
}

module top_content() {
    cube([width, top_h, back_t]);
    difference() {
        edged_extrude(depth, sq_window) frame_2d();
        if (!U) {
            side_bevel(true);
            translate([width, 0, 0]) mirror([1, 0, 0]) side_bevel(false);
        }
    }
    letters();
}

module engraving() {
    translate([0, 0, depth - engrave]) linear_extrude(engrave + 1)
        base_corners_2d(base_h - seam_h);
}

module trophy() {
    if (MONO) {
        difference() {
            intersection() {
                blk(width, base_h + top_h, sq_edge, sq_edge, c_back, c_back);
                union() {
                    cube([width, base_h, depth]);
                    translate([0, base_h, 0]) top_content();
                }
            }
            engraving();
        }
    } else if (VG) {
        difference() {
            blk(width, base_h, sq_edge, v_groove, c_back, 0);
            engraving();
        }
        translate([0, base_h, 0]) intersection() {
            blk(width, top_h, v_groove, sq_edge, 0, c_back);
            top_content();
        }
    } else {
        base_block();
        seam_neck();
        translate([0, base_h, 0]) intersection() {
            square_block(width, top_h, flat_low = true);
            top_content();
        }
    }
}
