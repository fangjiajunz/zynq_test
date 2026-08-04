# ============================================================
# 一键编译综合下载脚本 (Vivado TCL)
#
# 流程 (用颜色标识当前阶段, 便于在滚动日志中快速定位):
#   1. 打开工程   [青色  CYAN]
#   2. 综合       [黄色  YELLOW]
#   3. 实现+bit   [品红  MAGENTA]
#   4. 下载       [蓝色  BLUE]
#   完成=绿色  错误=红色  警告=黄色
#
# 说明:
#   - 工程路径由脚本所在目录自动推导 (scripts 的上一级)
#   - 每次运行会先 reset_run, 保证全量重新综合/实现
#   - 下载步骤失败(未接 FPGA/无 JTAG)会给出警告但不会中断流程
#   - 颜色基于 ANSI 转义序列, 适合 VSCode 终端 / 现代终端;
#     若在传统 cmd 窗口出现 [ 1;3xm 之类乱码, 把 color_enabled 改为 0
# ============================================================

# ---------- 颜色定义 ----------
set color_enabled 1
if {$color_enabled} {
    set C_RESET    "\033\[0m"
    set C_RED      "\033\[1;31m"
    set C_GREEN    "\033\[1;32m"
    set C_YELLOW   "\033\[1;33m"
    set C_BLUE     "\033\[1;34m"
    set C_MAGENTA  "\033\[1;35m"
    set C_CYAN     "\033\[1;36m"
} else {
    set C_RESET "" ; set C_RED "" ; set C_GREEN ""
    set C_YELLOW "" ; set C_BLUE "" ; set C_MAGENTA "" ; set C_CYAN ""
}

# ---------- 可配置参数 ----------
set jobs        8                          ;# 并行线程数
set top_name    "led_blink"                ;# 顶层模块名(bit 文件名)

# ---------- 自动推导路径 ----------
set script_dir  [file dirname [info script]]
set project_dir [file dirname $script_dir]
set project_file [file join $project_dir "project_1.xpr"]

if {![file exists $project_file]} {
    puts "${C_RED}ERROR: project file not found: $project_file${C_RESET}"
    exit 1
}

# ---------- 1. 打开工程 ----------
puts ""
puts "${C_CYAN}========================================================${C_RESET}"
puts "${C_CYAN}  [1/4] OPEN PROJECT${C_RESET}"
puts "${C_CYAN}  $project_file${C_RESET}"
puts "${C_CYAN}========================================================${C_RESET}"
open_project $project_file
puts "${C_GREEN}  -> project opened.${C_RESET}"

# ---------- 2. 综合 ----------
puts ""
puts "${C_YELLOW}========================================================${C_RESET}"
puts "${C_YELLOW}  [2/4] SYNTHESIS (synth_1) ...${C_RESET}"
puts "${C_YELLOW}========================================================${C_RESET}"
reset_run synth_1
launch_runs synth_1 -jobs $jobs
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    puts "${C_RED}ERROR: synthesis FAILED, check run logs.${C_RESET}"
    exit 1
}
puts "${C_GREEN}  -> synthesis done.${C_RESET}"

# ---------- 3. 实现 + 生成 bitstream ----------
puts ""
puts "${C_MAGENTA}========================================================${C_RESET}"
puts "${C_MAGENTA}  [3/4] IMPLEMENTATION & WRITE_BITSTREAM (impl_1) ...${C_RESET}"
puts "${C_MAGENTA}========================================================${C_RESET}"
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    puts "${C_RED}ERROR: implementation/write_bitstream FAILED, check run logs.${C_RESET}"
    exit 1
}

set bit_file [file join [get_property DIRECTORY [get_runs impl_1]] "$top_name.bit"]
if {![file exists $bit_file]} {
    puts "${C_RED}ERROR: bitstream not found: $bit_file${C_RESET}"
    exit 1
}
puts "${C_GREEN}  -> implementation done. bitstream: $bit_file${C_RESET}"

# ---------- 4. 下载到 FPGA ----------
puts ""
puts "${C_BLUE}========================================================${C_RESET}"
puts "${C_BLUE}  [4/4] CONNECT HARDWARE & PROGRAM DEVICE ...${C_RESET}"
puts "${C_BLUE}========================================================${C_RESET}"
set download_ok 1
if {[catch {
    open_hw_manager
    connect_hw_server
    open_hw_target
    refresh_hw_device
    set_property PROGRAM.FILE $bit_file [current_hw_device]
    program_hw_devices [current_hw_device]
    puts "${C_GREEN}  -> download OK.${C_RESET}"
} errmsg]} {
    puts "${C_YELLOW}WARNING: download FAILED or no FPGA connected: $errmsg${C_RESET}"
    puts "${C_YELLOW}WARNING: download skipped, bitstream at: $bit_file${C_RESET}"
    set download_ok 0
}

# ---------- 清理 ----------
if {$download_ok} {
    catch {close_hw_manager}
}
close_project

# ---------- 最终结果 ----------
puts ""
puts "============================================================"
if {$download_ok} {
    puts "${C_GREEN}ALL DONE: synthesis / implementation / bitstream / download OK.${C_RESET}"
} else {
    puts "${C_YELLOW}BUILD DONE, but download skipped (check FPGA hardware connection).${C_RESET}"
}
puts "============================================================"
exit 0
