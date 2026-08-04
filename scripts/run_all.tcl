# ============================================================
# 一键编译综合下载脚本 (Vivado TCL)
#
# 流程:
#   1. 打开工程
#   2. 综合 (synth_1)
#   3. 实现 + 生成 bitstream (impl_1 -> write_bitstream)
#   4. 下载 bitstream 到 FPGA (通过硬件管理器, 未连接硬件时跳过)
#
# 说明:
#   - 工程路径由脚本所在目录自动推导 (scripts 的上一级)
#   - 每次运行会先 reset_run, 保证全量重新综合/实现
#   - 下载步骤失败(未接 FPGA/无 JTAG)会给出警告但不会中断流程
#   - 运行时日志输出用英文, 避免 Windows 控制台中文乱码
# ============================================================

# ---------- 可配置参数 ----------
set jobs        8                          ;# 并行线程数
set top_name    "led_blink"                ;# 顶层模块名(bit 文件名)

# ---------- 自动推导路径 ----------
set script_dir  [file dirname [info script]]
set project_dir [file dirname $script_dir]
set project_file [file join $project_dir "project_1.xpr"]

if {![file exists $project_file]} {
    puts "ERROR: project file not found: $project_file"
    exit 1
}

# ---------- 1. 打开工程 ----------
puts "==> 1/4 open project: $project_file"
open_project $project_file

# ---------- 2. 综合 ----------
puts "==> 2/4 synthesis (synth_1) ..."
reset_run synth_1
launch_runs synth_1 -jobs $jobs
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    puts "ERROR: synthesis FAILED, check run logs."
    exit 1
}
puts "    synthesis done."

# ---------- 3. 实现 + 生成 bitstream ----------
puts "==> 3/4 implementation & write_bitstream (impl_1) ..."
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    puts "ERROR: implementation/write_bitstream FAILED, check run logs."
    exit 1
}

set bit_file [file join [get_property DIRECTORY [get_runs impl_1]] "$top_name.bit"]
if {![file exists $bit_file]} {
    puts "ERROR: bitstream not found: $bit_file"
    exit 1
}
puts "    implementation done. bitstream: $bit_file"

# ---------- 4. 下载到 FPGA ----------
puts "==> 4/4 connect hardware & program device ..."
set download_ok 1
if {[catch {
    open_hw_manager
    connect_hw_server
    open_hw_target
    refresh_hw_device
    set_property PROGRAM.FILE $bit_file [current_hw_device]
    program_hw_devices [current_hw_device]
    puts "    download OK."
} errmsg]} {
    puts "WARNING: download FAILED or no FPGA connected: $errmsg"
    puts "WARNING: download skipped, bitstream at: $bit_file"
    set download_ok 0
}

# ---------- 清理 ----------
if {$download_ok} {
    catch {close_hw_manager}
}
close_project

puts ""
puts "============================================================"
if {$download_ok} {
    puts "ALL DONE: synthesis / implementation / bitstream / download OK."
} else {
    puts "BUILD DONE, but download skipped (check FPGA hardware connection)."
}
puts "============================================================"
exit 0
