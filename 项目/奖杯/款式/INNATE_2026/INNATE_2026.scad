// 款式：INNATE · 2026（圆润版）—— 2026-11-26 打印的那一版
// 这里只写这个款式自己的参数，外形和字形都来自上两级目录的主模型。
// 改主模型（圆角、分缝等）会同时影响所有款式；只想改这一款，就改下面这几行。
include <../../innate_trophy.scad>

style      = "round";           // 圆润版
word       = "INNATE";          // 正面的立体字（字形库里要有对应的字母）
base_title = "INNATE · 2026";   // 底座小标题
base_line  = "年度作品";        // 底座一句话

print_orientation = true;       // true = 按打印姿态导出（背面朝下躺平）；false = 立着，用于渲染
