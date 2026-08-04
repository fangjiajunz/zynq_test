# ============================================================
# 只下载 bitstream 到 FPGA (不重新编译)
#
# 用法:
#   先运行 build.bat 生成 bitstream,
#   再运行 download.bat 快速重新下载到 FPGA。
#
# 说明:
#   - 不打开工程, 直接使用已生成的 .bit 文件, 启动更快
#   - 适合调试时 bitstream 未改动、只需重新烧录的场景
#   - 颜色: 蓝色=下载中  绿色=成功  红色=错误  黄色=提示
# ============================================================

# ---------- 颜色定义 ----------
set color_enabled 1
if {$color_enabled} {
    set C_RESET   "\033\[0m"
    set C_RED     "\033\[1;31m"
    set C_GREEN   "\033\[1;32m"
    set C_YELLOW  "\033\[1;33m"
    set C_BLUE    "\033\[1;34m"
} else {
    set C_RESET "" ; set C_RED "" ; set C_GREEN "" ; set C_YELLOW "" ; set C_BLUE ""
}

# ---------- 可配置参数 ----------
set top_name    "led_blink"                ;# 顶层模块名(bit 文件名)

# ---------- 自动推导路径 ----------
set script_dir  [file dirname [info script]]
set project_dir [file dirname $script_dir]
set bit_file    [file join $project_dir "project_1.runs" "impl_1" "$top_name.bit"]

# ---------- 检查 bitstream ----------
if {![file exists $bit_file]} {
    puts "${C_RED}ERROR: bitstream not found: $bit_file${C_RESET}"
    puts "${C_YELLOW}HINT: please run build.bat first to generate the bitstream.${C_RESET}"
    exit 1
}
puts "${C_BLUE}==> Using bitstream: $bit_file${C_RESET}"

# ---------- 下载到 FPGA ----------
puts "${C_BLUE}==> Connecting hardware & programming device ...${C_RESET}"
if {[catch {
    open_hw_manager
    connect_hw_server
    open_hw_target
    refresh_hw_device
    set_property PROGRAM.FILE $bit_file [current_hw_device]
    program_hw_devices [current_hw_device]
} errmsg]} {
    puts "${C_RED}ERROR: download FAILED or no FPGA connected: $errmsg${C_RESET}"
    exit 1
}

catch {close_hw_manager}
puts "${C_GREEN}==> Download OK. FPGA programmed.${C_RESET}"
exit 0
