// 试片：只打奖杯正面最上面的 3 mm（底座带字的部分 + 窗口下半段的字母和边框），
// 下面垫 1 mm 底板把字母和边框连成一片。用和整只奖杯完全相同的切片参数打印，
// 用来提前验证：小字能不能刻清楚、熨烫会不会把字槽填平、正面熨烫后是否平整。
use <../../../innate_trophy.scad>

depth  = 40;   // 和奖杯一致
chip_h = 3.0;  // 取正面最上面多厚
base_t = 1.0;  // 底下垫的底板厚度
y_max  = 60;   // 取到奖杯多高（底座 32 mm + 窗口下半段 28 mm）

translate([0, 0, base_t - (depth - chip_h)]) {
    // 奖杯正面最上面的一层
    intersection() {
        trophy();
        translate([-1, -1, depth - chip_h]) cube([62, y_max + 1, chip_h + 1]);
    }
    // 底板：奖杯外轮廓，截到 y_max
    translate([0, 0, depth - chip_h - base_t])
        linear_extrude(base_t + 0.01)
            intersection() {
                projection() trophy();
                square([60, y_max]);
            }
}
