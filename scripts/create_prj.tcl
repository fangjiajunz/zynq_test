# ==============================================================================
# 创建/重建 Vivado 工程脚本 (源码外置 + 子目录递归扫描)
#
# 原则:
#   - 递归扫描 rtl/、constrs/、sim/ 下的源码与约束，新增组件放进子目录即可
#     自动纳入工程，无需手动修改脚本。
#   - 仅引用外部文件路径，不拷贝进 prj/ 目录。
# ==============================================================================

proc find_files {base_dir patterns} {
    set result {}
    if {![file isdirectory $base_dir]} {
        return $result
    }
    foreach pat $patterns {
        foreach f [glob -nocomplain -directory $base_dir -types f $pat] {
            lappend result $f
        }
    }
    foreach sub [lsort [glob -nocomplain -directory $base_dir -types d *]] {
        set result [concat $result [find_files $sub $patterns]]
    }
    return [lsort -unique $result]
}

set script_dir  [file normalize [file dirname [info script]]]
set root_dir    [file normalize [file join $script_dir ".."]]

set prj_name    "zynq_test"
set part_name   "xc7z010clg400-1"
set top_module  "top"
set sim_top     "tb_breath_led"

set prj_dir     [file join $root_dir "prj"]
set rtl_dir     [file join $root_dir "rtl"]
set bd_dir      [file join $root_dir "bd"]
set ip_dir      [file join $root_dir "ip"]
set constrs_dir [file join $root_dir "constrs"]
set sim_dir     [file join $root_dir "sim"]

file mkdir $prj_dir

puts "==> Creating Vivado project '$prj_name' in: $prj_dir"
if {[catch {create_project $prj_name $prj_dir -part $part_name -force} err]} {
    puts "ERROR: $err"
    puts "HINT : 请先关闭正在打开该工程的 Vivado GUI 窗口，再运行 create_prj.bat；"
    puts "       若不想关闭 Vivado GUI，可在 Vivado 底部 Tcl Console 中执行："
    puts "       source $script_dir/sync_sources.tcl"
    exit 1
}

# 1. 递归添加可综合 RTL 源码 (支持 .v / .sv / .vh)
set rtl_files [find_files $rtl_dir [list "*.v" "*.sv" "*.vh"]]
if {[llength $rtl_files] == 0} {
    puts "ERROR: No RTL files found in $rtl_dir"
    exit 1
}
add_files -fileset sources_1 -norecurse $rtl_files

# 若存在外置 bd/ 目录下的 Block Design (.bd)，一并挂载
set bd_files [find_files $bd_dir [list "*.bd"]]
if {[llength $bd_files] > 0} {
    add_files -fileset sources_1 -norecurse $bd_files
}

# 若存在外置 ip/ 目录下的独立 IP 核 (.xci)，一并挂载
set ip_files [find_files $ip_dir [list "*.xci"]]
if {[llength $ip_files] > 0} {
    add_files -fileset sources_1 -norecurse $ip_files
}

set_property top $top_module [get_filesets sources_1]

# 若存在 rtl/include 目录，自动加入头文件搜索路径
set rtl_inc_dir [file join $rtl_dir "include"]
if {[file isdirectory $rtl_inc_dir]} {
    set_property include_dirs [list $rtl_inc_dir] [get_filesets sources_1]
    set_property include_dirs [list $rtl_inc_dir] [get_filesets sim_1]
}

# 2. 递归添加约束文件 (.xdc)
set xdc_files [find_files $constrs_dir [list "*.xdc"]]
if {[llength $xdc_files] > 0} {
    add_files -fileset constrs_1 -norecurse $xdc_files
}

# 3. 递归添加仿真文件 (.v / .sv / .vh)
set sim_files [find_files $sim_dir [list "*.v" "*.sv" "*.vh"]]
if {[llength $sim_files] > 0} {
    add_files -fileset sim_1 -norecurse $sim_files
    set_property top $sim_top [get_filesets sim_1]
    set_property top_lib xil_defaultlib [get_filesets sim_1]
}

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "==> Project created: [file join $prj_dir "$prj_name.xpr"]"
close_project
