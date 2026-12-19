// INNATE 定制字形库 —— 等粗线条、圆拱、小写
// 每个字母画在 w x h 的盒子里（左下角为原点），笔画粗细 s。
// 目前有：小写 i n a t e，大写 I N A T E，以及大写 O Q U D B G M W Y X

geps = 0.01;

// 圆角矩形，r 自动不超过宽高的一半
module g_rrect(w, h, r) {
    rr = min(r, w / 2 - geps, h / 2 - geps);
    hull() for (x = [rr, w - rr], y = [rr, h - rr]) translate([x, y]) circle(rr);
}

// 圆角矩形环
module g_ring(w, h, r, s) {
    difference() {
        g_rrect(w, h, r);
        translate([s, s]) g_rrect(w - 2 * s, h - 2 * s, max(r - s, 0.3));
    }
}

// 拱门：顶部圆、底部开口（n 的主体）
module g_arch(w, h, r, s) {
    rr = min(r, w / 2 - geps);
    ri = max(rr - s, 0.3);
    difference() {
        hull() {
            for (x = [rr, w - rr]) translate([x, h - rr]) circle(rr);
            square([w, geps]);
        }
        hull() {
            for (x = [s + ri, w - s - ri]) translate([x, h - s - ri]) circle(ri);
            translate([s, -1]) square([w - 2 * s, geps]);
        }
    }
}

// D 形环：左边直角，右边两个圆角
module g_dshape(w, h, r, s) {
    rr = min(r, w - s, h / 2 - geps);
    ri = max(rr - s, 0.3);
    difference() {
        hull() {
            translate([w - rr, rr]) circle(rr);
            translate([w - rr, h - rr]) circle(rr);
            square([geps, h]);
        }
        hull() {
            translate([w - s - ri, s + ri]) circle(ri);
            translate([w - s - ri, h - s - ri]) circle(ri);
            translate([s, s]) square([geps, h - 2 * s]);
        }
    }
}

module glyph_innate(c, w, h, s, round = 1) {
    r = (w / 2) * round;
    if (c == " ") {
        // 空格：什么都不画
    } else if (c == "i") {
        // 竖 + 方点
        dg = s * 0.75;
        square([s, h - s - dg]);
        translate([0, h - s]) square([s, s]);
    } else if (c == "n") {
        g_arch(w, h, r, s);
    } else if (c == "a") {
        // 双层 a：右竖通顶，上方一段拱收在左侧，下方一个闭合的肚子
        hb = h * 0.52;                       // 肚子高度
        hook_y = max(h * 0.74, h - w * 1.25); // 上钩收尾的高度：刚转过圆拱就收，不拖长
        intersection() {
            g_arch(w, h, r, s);
            union() {
                translate([w - s, 0]) square([s, h]);
                translate([0, hook_y]) square([w, h]);
            }
        }
        g_ring(w, hb, r, s);
        translate([w / 2, 0]) square([w / 2, s]);   // 肚子底部平接到右竖，不留缺口
    } else if (c == "t") {
        // 竖 + 横 + 底部向右的圆钩
        x0 = w * 0.20;
        R = w - x0;
        translate([x0, R]) square([s, h - R]);
        translate([0, max(h * 0.70, h - w * 2.2)]) square([w, s]);
        intersection() {
            difference() {
                translate([x0 + R, R]) circle(R);
                translate([x0 + R, R]) circle(max(R - s, 0.3));
            }
            translate([x0, 0]) square([R, R]);
        }
    } else if (c == "I") {
        // 大写 I：一根竖条
        square([s, h]);
    } else if (c == "N") {
        // 大写 N：拱门（字太窄放不下斜线，用圆拱代替）
        g_arch(w, h, r, s);
    } else if (c == "A") {
        // 大写 A：拱门 + 一横
        g_arch(w, h, r, s);
        translate([s / 2, h * 0.36]) square([w - s, s]);
    } else if (c == "T") {
        // 大写 T：顶横 + 中竖
        translate([0, h - s]) square([w, s]);
        translate([(w - s) / 2, 0]) square([s, h]);
    } else if (c == "E") {
        // 大写 E：左侧上下两个圆角，三道横向右伸出
        rr = min(r, w - s);
        difference() {
            hull() {
                translate([rr, rr]) circle(rr);
                translate([rr, h - rr]) circle(rr);
                translate([w - geps, 0]) square([geps, h]);
            }
            hull() {
                ri = max(rr - s, 0.3);
                translate([s + ri, s + ri]) circle(ri);
                translate([s + ri, h - s - ri]) circle(ri);
                translate([w, s]) square([geps, h - 2 * s]);
            }
        }
        translate([s / 2, h / 2 - s / 2]) square([w * 0.86 - s / 2, s]);
    } else if (c == "O") {
        // 大写 O：长圆环
        g_ring(w, h, r, s);
    } else if (c == "Q") {
        // 大写 Q：长圆环，右下角改成方角，再加一小段斜向的尾巴
        rr = min(r, w / 2 - geps, h / 2 - geps);
        difference() {
            union() {
                g_rrect(w, h, r);
                translate([w - rr, 0]) square([rr, rr]);
            }
            translate([s, s]) g_rrect(w - 2 * s, h - 2 * s, max(r - s, 0.3));
        }
        intersection() {
            square([w, h]);
            hull() {
                translate([w - s * 1.85, s * 2.9]) circle(s * 0.42);
                translate([w - s * 0.5, s * 0.5]) circle(s * 0.42);
            }
        }
    } else if (c == "U") {
        // 大写 U：倒过来的拱门
        translate([0, h]) mirror([0, 1]) g_arch(w, h, r, s);
    } else if (c == "D") {
        // 大写 D：左边直、右边两个圆角
        g_dshape(w, h, r, s);
    } else if (c == "B") {
        // 大写 B：上下两个 D 叠起来，中间共用一道横
        hb = h / 2 + s / 2;
        g_dshape(w, hb, r, s);
        translate([0, h - hb]) g_dshape(w, hb, r, s);
    } else if (c == "G") {
        // 大写 G：长圆环，右侧中间偏上开一个小口，口下面留一小段向内的横
        // 开口只留一小段（1.7 个笔画宽，不随字高变大），上面的钩一直垂下来，不留大块空白
        open_h = min(h / 2 - s / 2 - max(r, s * 1.5), s * 1.7);
        difference() {
            g_ring(w, h, r, s);
            translate([w / 2, h / 2 + s / 2]) square([w, open_h]);
        }
        translate([w * 0.42, h / 2 - s / 2]) square([w * 0.58, s]);
    } else if (c == "M") {
        // 大写 M：两个拱门并排，共用中间一竖
        aw = (w + s) / 2;
        g_arch(aw, h, aw / 2 * round, s);
        translate([aw - s, 0]) g_arch(aw, h, aw / 2 * round, s);
    } else if (c == "W") {
        // 大写 W：倒过来的 M
        aw = (w + s) / 2;
        translate([0, h]) mirror([0, 1]) {
            g_arch(aw, h, aw / 2 * round, s);
            translate([aw - s, 0]) g_arch(aw, h, aw / 2 * round, s);
        }
    } else if (c == "Y") {
        // 大写 Y：上面一个杯口，下面中间一竖
        hc = max(h * 0.46, min(h, w * 1.2));
        translate([0, h]) mirror([0, 1]) g_arch(w, hc, r, s);
        translate([(w - s) / 2, 0]) square([s, h - hc + s]);
    } else if (c == "X") {
        // 大写 X：上面杯口、下面拱门，在正中间对接（字太窄放不下斜线）
        hx = h / 2 + s / 2;
        g_arch(w, hx, r, s);
        translate([0, h]) mirror([0, 1]) g_arch(w, hx, r, s);
    } else if (c == "e") {
        // 长圆环 + 中横，右侧在横杠下方开口
        ap = s * 0.95;
        difference() {
            union() {
                g_ring(w, h, r, s);
                translate([s / 2, h / 2 - s / 2]) square([w - s, s]);
            }
            translate([w / 2, h / 2 - s / 2 - ap]) square([w, ap]);
        }
    }
}

// 空格也算窄的：只占一个笔画宽的空白，所以两个词之间 = 一个笔画 + 两个字距
function g_narrow(c) = (c == "i" || c == "I" || c == " ");
// 每个字母有几根竖：I 一根，M、W 三根，其余两根
function g_stems(c) = g_narrow(c) ? 1 : (c == "M" || c == "W") ? 3 : 2;
function g_sum(v, i = 0) = i >= len(v) ? 0 : v[i] + g_sum(v, i + 1);
// 一行字里，字母内部的空隙（两根竖之间）有多宽。g 不填时，字母之间的间隙也取这个值。
function line_counter(t, total_w, s, g = undef) =
    let(n = len(t),
        k = g_sum([for (i = [0 : n - 1]) g_stems(t[i])]),
        c = g_sum([for (i = [0 : n - 1]) g_stems(t[i]) - 1]))
    g == undef ? (total_w - k * s) / (c + n - 1)
               : (total_w - k * s - (n - 1) * g) / c;

// 反过来算：空隙宽度定为 c（字母内部和字母之间都是 c），铺满 total_w 时笔画要多粗
function line_stroke(t, total_w, c) =
    let(n = len(t),
        k = g_sum([for (i = [0 : n - 1]) g_stems(t[i])]),
        m = g_sum([for (i = [0 : n - 1]) g_stems(t[i]) - 1]))
    (total_w - c * (m + n - 1)) / k;

// 一行字铺满 total_w：所有字母的笔画一样粗、内部空隙一样宽，
// 所以 I 只占一个笔画宽，M、W 比普通字母多一根竖一个空隙。
// g 是字母之间的间隙；不填则和字母内部的空隙相等，整行是均匀的竖条节奏。
module line_innate(t, total_w, h, s, g = undef, round = 1) {
    n = len(t);
    cw = line_counter(t, total_w, s, g);
    gg = g == undef ? cw : g;
    function gw(i) = g_stems(t[i]) * s + (g_stems(t[i]) - 1) * cw;
    function gx(i) = i == 0 ? 0 : gx(i - 1) + gw(i - 1) + gg;
    for (i = [0 : n - 1])
        translate([gx(i), 0]) glyph_innate(t[i], gw(i), h, s, round);
}
