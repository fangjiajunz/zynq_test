# ==============================================================================
# 时序约束
# ==============================================================================

# 50 MHz 主时钟周期约束 (20.000 ns)
create_clock -period 20.000 -name sys_clk [get_ports clk]

# 异步复位按键、普通按键、低速 LED 与 I2C 引脚不参与常规同步 IO 时序检查
set_false_path -from [get_ports rst_n]
set_false_path -from [get_ports button]
set_false_path -to   [get_ports {led[*]}]
set_false_path -from [get_ports {scl sda}]
set_false_path -to   [get_ports {scl sda}]
