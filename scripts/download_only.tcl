# ==============================================================================
# 只下载 bitstream 到 FPGA (不重新编译)
# 优先从 output/top.bit 读取，若不存在则回退到 prj/pwm.runs/impl_1/top.bit
# ==============================================================================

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

set top_name    "top"

set script_dir  [file normalize [file dirname [info script]]]
set root_dir    [file normalize [file join $script_dir ".."]]
set out_bit     [file join $root_dir "output" "$top_name.bit"]
set impl_bit    [file join $root_dir "prj" "zynq_test.runs" "impl_1" "$top_name.bit"]

if {[file exists $out_bit] && [file exists $impl_bit]} {
    if {[file mtime $impl_bit] > [file mtime $out_bit]} {
        set bit_file $impl_bit
        puts "${C_YELLOW}==> Note: prj/zynq_test.runs/impl_1/top.bit is newer than output/top.bit, using the newer one.${C_RESET}"
    } else {
        set bit_file $out_bit
    }
} elseif {[file exists $out_bit]} {
    set bit_file $out_bit
} elseif {[file exists $impl_bit]} {
    set bit_file $impl_bit
} else {
    puts "${C_RED}ERROR: bitstream not found in output/ or prj/zynq_test.runs/impl_1/.${C_RESET}"
    puts "${C_YELLOW}HINT: please run build.bat first to generate the bitstream.${C_RESET}"
    exit 1
}
puts "${C_BLUE}==> Using bitstream: $bit_file${C_RESET}"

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
