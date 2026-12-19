// 使用项目内的且曼大冰外壳、刻字、底座、背缘和自绘字库。
// 打开 A、B、C 入口选择款式；命令行可用 -D prize=2 导出二等奖。
include <../../../且曼大冰.scad>
sq_print_back = true;
active_variant = is_undef(variant) ? "A" : variant;
row_space = 3.2;
face_z = depth - 0.6;
band_angle = 32;
band_half_width = 7.5;
shell_cut = 0.8;
side_fade = 6.4;

function text_width() = width - 2 * (frame + margin);
function row_height() = (top_h - 2 * (frame + margin) - row_space) / 2;

module letters_2d() {
    bw = text_width();
    h = row_height();
    translate([frame + margin, frame + margin])
        for (i = [0, 1]) {
            t = i == 0 ? word2 : word;
            scale_factor = row_scale(t, bw);
            translate([0, i * (h + row_space)])
                line_innate(t, bw, h, stroke * scale_factor, gap_letter * scale_factor);
        }
}

// 底座沿用经试片验证的两个字号；左右边距与主字块对齐。
module base_corners_2d(bh, w = width) {
    label_lines = is_list(base_tl) ? base_tl : [base_tl];
    for (i = [0 : len(label_lines) - 1])
        translate([frame + margin, bh - corner_pad - i * tl_size * 1.5])
            text(label_lines[i], font=CORNER_FONT, size=tl_size, spacing=1.08,
                 halign="left", valign="top");
    translate([w - frame - margin, corner_pad])
        text(base_br, font=CORNER_FONT, size=br_size, spacing=1.08,
             halign="right", valign="baseline");
}

// A 字面：每根竖笔独立倾斜，两行方向相反。
module stem_plane(t, row_y, rises_right) {
    bw = text_width();
    k = row_scale(t, bw);
    st = stroke * k;
    gs = gap_letter * k;
    cw = line_counter(t, bw, st, gs);
    function gw(i) = g_stems(t[i]) * st + (g_stems(t[i])-1) * cw;
    function gx(i) = i == 0 ? 0 : gx(i-1) + gw(i-1) + gs;
    lo = face_z - 1.4;
    ridge = [for (i = [0:len(t)-1]) for (j = [0:g_stems(t[i])-1])
        let(x = gx(i) + j * (st+cw))
        each [[x, rises_right ? lo : face_z], [x+st, rises_right ? face_z : lo]]];
    translate([frame+margin, row_y+row_height()+eps, 0]) rotate([90,0,0])
        linear_extrude(row_height()+2*eps) polygon(concat([[0,0]], ridge, [[bw,0]]));
}

module letters() {
    if (active_variant == "A")
        intersection() {
            linear_extrude(face_z+eps) letters_2d();
            union() {
                stem_plane(word, frame+margin+row_height()+row_space, true);
                stem_plane(word2, frame+margin, false);
            }
        }
    else if (active_variant == "B")
        difference() {
            edged_extrude(face_z, sq_letter) letters_2d();
            translate([width/2, top_h/2, 0]) rotate([0,0,band_angle]) rotate([90,0,90])
                linear_extrude(2*(width+top_h), center=true)
                    polygon([[-band_half_width,depth+1],[band_half_width,depth+1],
                             [band_half_width,face_z],[0,face_z-2.5],[-band_half_width,face_z]]);
        }
    else {
        translate([0.46,0,0]) edged_extrude(face_z-1.8,0.15)
            offset(r=0.48) letters_2d();
        edged_extrude(face_z,sq_letter) letters_2d();
    }
}

// A 窗沿：每片三角刀均为 45°。换边处留 10 mm 的渐变。
module bevel_section(y, w) {
    translate([0,y,0]) rotate([90,0,0]) linear_extrude(eps)
        polygon([[frame-w,depth],[frame+eps,depth-w-eps],[frame+eps,depth+1],[frame-w,depth+1]]);
}

module side_bevel(wide_at_top) {
    narrow = sq_window;
    wide = 1.05; // R2.5 与加宽窗沿之间，保留至少0.45 mm正面窄平顶
    lo = wide_at_top ? narrow : wide;
    hi = wide_at_top ? wide : narrow;
    stations = [[frame, narrow],[frame+1.2,lo],[top_h/2-5,lo],
                [top_h/2+5,hi],[top_h-frame-1.2,hi],[top_h-frame,narrow]];
    for(i=[0:len(stations)-2]) hull(){
        bevel_section(stations[i][0],stations[i][1]);
        bevel_section(stations[i+1][0],stations[i+1][1]);
    }
}

// B 窗沿：沿圆角表面扫出 V 槽，前端深0.8，侧面收进到正面后6.4 mm。
// 站点依次为 [x, z, 外法线x, 外法线z, 切深]。
function left_band_stations() =
    let(r = sq_side)
    concat([[0,depth-side_fade,-1,0,0]],
           [for(a=[90:-5.625:0])
               [r-r*sin(a),depth-r+r*cos(a),-sin(a),cos(a),shell_cut]]);
function mirror_band_station(q) = [width-q[0],q[1],-q[2],q[3],q[4]];
function band_section(q) =
    let(h=band_half_width/cos(band_angle),
        yc=top_h/2+(q[0]-width/2)*tan(band_angle))
    [for(p=[[-h,1],[h,1],[h,0],[0,-q[4]],[-h,0]])
        [q[0]+q[2]*p[1],yc+p[0],q[1]+q[3]*p[1]]];

module wrapped_band() {
    left = left_band_stations();
    stations = concat(left, [for(i=[len(left)-1:-1:0]) mirror_band_station(left[i])]);
    // 各截面的内三角用微厚凸包逐对连接，侧面斜坡在终点消隐。
    for (i=[0:len(stations)-2]) {
        p=concat(band_section(stations[i]), band_section(stations[i+1]));
        hull() for (point=p) translate(point) cube(0.001, center=true);
    }
}

// C 窗沿：右、上两侧开浅台肩；抬高时窗口逐渐变宽，适于背板着床。
module stepped_window() {
    reach_right=0.90;
    reach_up=0.65;
    lip=0.12;
    recess=0.60;
    module opening(z, grow_by) {
        translate([frame-grow_by,frame-grow_by,z])
            cube([width-2*frame+reach_right+2*grow_by,
                  top_h-2*frame+reach_up+2*grow_by, eps]);
    }
    hull() { opening(depth-recess,0); opening(depth-lip,0); }
    hull() { opening(depth-lip,0); opening(depth,lip); }
    opening(depth,lip);
}

module top_block() {
    intersection() {
        square_block(width,top_h,flat_low=true);
        union() {
            cube([width,top_h,back_t]);
            difference() {
                edged_extrude(depth,sq_window) frame_2d();
                if (active_variant == "A") {
                    side_bevel(true);
                    translate([width,0,0]) mirror([1,0,0]) side_bevel(false);
                } else if(active_variant == "B") wrapped_band();
                else stepped_window();
            }
            letters();
        }
    }
}
