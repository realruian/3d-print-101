// 三款都沿用各自的字面、内窗沿、底座及背缘，仅替换正面左右长边截面。
// 单位 mm。front_bevel 是理想 45° 切面在正面和侧面的截距。
include <../../模型源文件/三款奖杯.scad>
front_bevel = 1.00;
shoulder_r = 0.14;

// 站点为 [x,z,外法线x,外法线z]，由左侧起，沿两段小圆弧、中央斜面
// 接到正面。X-Z 剖面和 B 的 V 槽共用这些点，确保光带能在边上转折。
function shoulder_point(center_x,center_z,r,a) =
    [center_x-r*sin(a),center_z+r*cos(a),-sin(a),cos(a)];
function front_profile(c,z,r) =
    let(shift=(sqrt(2)-1)*r)
    concat([for(a=[90:-11.25:45]) shoulder_point(r,z-c-shift,r,a)],
           [for(a=[45:-11.25:0]) shoulder_point(c+shift,z-r,r,a)]);

// seam_neck() 传入更窄且前后更浅的截面。槽深 d 的平行内偏使前角
// 的截距减少 (2-√2)d，保住槽底两条侧线的连续性。
module sq_plan_2d(w,section_depth=depth,front_radius=sq_side) {
    indent=depth-section_depth;
    c=front_bevel-(2-sqrt(2))*indent;
    for_corner=front_profile(c,section_depth,shoulder_r);
    hull() for(side=[0,1]) translate([side*w,0]) mirror([side,0]) {
        translate([sq_back,sq_back]) circle(sq_back);
        translate([sq_back*(2-sqrt(2)),0]) square([eps,eps]);
        polygon(concat([for(p=for_corner) [p[0],p[1]]],
                       [[w/2,section_depth],[w/2,section_depth-c-1],[0,section_depth-c-1]]));
    }
}

function left_band_stations() =
    concat([[0,depth-side_fade,-1,0,0]],
           [for(p=front_profile(front_bevel,depth,shoulder_r)) concat(p,[shell_cut])]);
