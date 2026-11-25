# ==============================================================================
# Vivado XSim 批处理仿真脚本
# 依次运行 tb_pwm 与 tb_breath_led 两个自检 Testbench
# ==============================================================================

set script_dir   [file normalize [file dirname [info script]]]
set root_dir     [file normalize [file join $script_dir ".."]]
set project_file [file join $root_dir "prj" "zynq_test.xpr"]

if {![file exists $project_file]} {
    source [file join $script_dir "create_prj.tcl"]
}

open_project $project_file

foreach tb_name [list "tb_pwm" "tb_breath_led"] {
    puts "========================================================"
    puts "  Running XSim behavioral simulation: $tb_name"
    puts "========================================================"
    set_property top $tb_name [get_filesets sim_1]
    set_property top_lib xil_defaultlib [get_filesets sim_1]
    update_compile_order -fileset sim_1

    launch_simulation -simset sim_1 -mode behavioral
    run all
    close_sim -force
}

# 恢复默认仿真顶层为 tb_breath_led
set_property top tb_breath_led [get_filesets sim_1]
update_compile_order -fileset sim_1
close_project

puts "==> All XSim simulations completed."
exit 0
