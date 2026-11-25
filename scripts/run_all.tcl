# ==============================================================================
# 一键编译、时序检查、归档与下载脚本 (Vivado TCL)
#
# 流程:
#   1. 检查并打开 prj/pwm.xpr (若不存在则自动调用 create_prj.tcl 重建)
#   2. 综合 (synth_1)
#   3. 实现与生成比特流 (impl_1 -> write_bitstream)
#   4. 时序收敛检查 (WNS >= 0) 并归档产物 (.bit / .rpt) 到 output/
#   5. 尝试连接 JTAG 下载到 FPGA
# ==============================================================================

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

set jobs         8
set prj_name     "zynq_test"
set top_name     "top"

set script_dir   [file normalize [file dirname [info script]]]
set root_dir     [file normalize [file join $script_dir ".."]]
set prj_dir      [file join $root_dir "prj"]
set project_file [file join $prj_dir "$prj_name.xpr"]
set output_dir   [file join $root_dir "output"]

# ---------- 1. 检查/创建并打开工程 ----------
if {![file exists $project_file]} {
    puts "${C_YELLOW}==> Project not found, creating from scripts/create_prj.tcl ...${C_RESET}"
    source [file join $script_dir "create_prj.tcl"]
}

puts ""
puts "${C_CYAN}========================================================${C_RESET}"
puts "${C_CYAN}  [1/5] OPEN PROJECT${C_RESET}"
puts "${C_CYAN}  $project_file${C_RESET}"
puts "${C_CYAN}========================================================${C_RESET}"
open_project $project_file
puts "${C_GREEN}  -> project opened.${C_RESET}"

# ---------- 2. 综合 ----------
puts ""
puts "${C_YELLOW}========================================================${C_RESET}"
puts "${C_YELLOW}  [2/5] SYNTHESIS (synth_1) ...${C_RESET}"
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
puts "${C_MAGENTA}  [3/5] IMPLEMENTATION & WRITE_BITSTREAM (impl_1) ...${C_RESET}"
puts "${C_MAGENTA}========================================================${C_RESET}"
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    puts "${C_RED}ERROR: implementation/write_bitstream FAILED, check run logs.${C_RESET}"
    exit 1
}

set impl_dir [get_property DIRECTORY [get_runs impl_1]]
set bit_file [file join $impl_dir "$top_name.bit"]
if {![file exists $bit_file]} {
    puts "${C_RED}ERROR: bitstream not found: $bit_file${C_RESET}"
    exit 1
}

# ---------- 4. 时序检查与产物归档 ----------
puts ""
puts "${C_CYAN}========================================================${C_RESET}"
puts "${C_CYAN}  [4/5] TIMING CHECK & ARCHIVE TO output/${C_RESET}"
puts "${C_CYAN}========================================================${C_RESET}"
set wns [get_property STATS.WNS [get_runs impl_1]]
set tns [get_property STATS.TNS [get_runs impl_1]]
set whs [get_property STATS.WHS [get_runs impl_1]]
puts "  Timing summary: WNS=${wns} ns, TNS=${tns} ns, WHS=${whs} ns"

if {$wns < 0.0 || $whs < 0.0} {
    puts "${C_RED}ERROR: Timing NOT met (WNS=$wns, WHS=$whs)! Please fix timing before downloading.${C_RESET}"
    exit 1
}

file mkdir $output_dir
set out_bit [file join $output_dir "$top_name.bit"]
file copy -force $bit_file $out_bit

foreach rpt_name [list "${top_name}_timing_summary_routed.rpt" "${top_name}_utilization_placed.rpt"] {
    set src_rpt [file join $impl_dir $rpt_name]
    if {[file exists $src_rpt]} {
        file copy -force $src_rpt [file join $output_dir $rpt_name]
    }
}
puts "${C_GREEN}  -> timing closed and artifacts archived to: $output_dir${C_RESET}"

# ---------- 5. 下载到 FPGA ----------
puts ""
puts "${C_BLUE}========================================================${C_RESET}"
puts "${C_BLUE}  [5/5] CONNECT HARDWARE & PROGRAM DEVICE ...${C_RESET}"
puts "${C_BLUE}========================================================${C_RESET}"
set download_ok 1
if {[catch {
    open_hw_manager
    connect_hw_server
    open_hw_target
    refresh_hw_device
    set_property PROGRAM.FILE $out_bit [current_hw_device]
    program_hw_devices [current_hw_device]
    puts "${C_GREEN}  -> download OK.${C_RESET}"
} errmsg]} {
    puts "${C_YELLOW}WARNING: download FAILED or no FPGA connected: $errmsg${C_RESET}"
    puts "${C_YELLOW}WARNING: download skipped, bitstream archived at: $out_bit${C_RESET}"
    set download_ok 0
}

if {$download_ok} {
    catch {close_hw_manager}
}
close_project

puts ""
puts "============================================================"
if {$download_ok} {
    puts "${C_GREEN}ALL DONE: build / timing check / archive / download OK.${C_RESET}"
} else {
    puts "${C_YELLOW}BUILD DONE (timing OK, archived to output/), download skipped.${C_RESET}"
}
puts "============================================================"
exit 0
