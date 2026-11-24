# ==============================================================================
# 物理引脚与电气标准约束 (xc7z010clg400-1 / ZYNQ_ECO_R6)
#
# 说明:
#   - XDC 中约束的所有 PACKAGE_PIN 均属于 ZYNQ 的 PL 端 (FPGA 部分: Bank 34 / Bank 35, 3.3V)
#   - ZYNQ 的 PS 端 (ARM 部分: MIO Bank 500/501) 引脚为硬核固定映射，在 Block Design
#     的 ZYNQ7 Processing System IP 中配置，不需要也不应该在 XDC 里写 PACKAGE_PIN
# ==============================================================================

# [PL - Bank 35] 50MHz 系统时钟 (板载 50M 晶振 X1，注：PS 端时钟是固定的 33.3333MHz @ E7)
set_property PACKAGE_PIN K17 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]

# [PL - Bank 35] 异步复位按键 (对应板载 K2 按键 FPGA_PL_KEY2，低电平有效；注：K1 按键 E6 属于 PS MIO0)
set_property PACKAGE_PIN M19 [get_ports rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports rst_n]

# [PL - Bank 35] 用户按键输入 (对应板载 K3 按键 FPGA_PL_KEY1，按下为低电平 0，松开为高电平 1)
set_property PACKAGE_PIN M20 [get_ports button]
set_property IOSTANDARD LVCMOS33 [get_ports button]

# [PL - Bank 34] 4 颗板载用户 LED (D2~D5，高电平点亮)
set_property PACKAGE_PIN T12 [get_ports {led[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[0]}]

set_property PACKAGE_PIN U12 [get_ports {led[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[1]}]

set_property PACKAGE_PIN V12 [get_ports {led[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[2]}]

set_property PACKAGE_PIN W13 [get_ports {led[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[3]}]

# [PL - Bank 34] 串口 (引出至板子右上角 EXT IO 排针第2排，需外接 USB-TTL 模块；
#                 注意：板载底部 Type-C UART 口接在 PS 端 MIO48/49，不经过 P15/U15)
set_property PACKAGE_PIN P15 [get_ports rxd]
set_property IOSTANDARD LVCMOS33 [get_ports rxd]
set_property PACKAGE_PIN U15 [get_ports txd]
set_property IOSTANDARD LVCMOS33 [get_ports txd]

# [PL - Bank 35] 板载 EEPROM AT24C02 (U16, I2C 开漏双向，启用片内上拉确保 SCL/SDA 释放时为高电平)
set_property PACKAGE_PIN G18 [get_ports scl]
set_property IOSTANDARD LVCMOS33 [get_ports scl]
set_property PULLUP true [get_ports scl]

set_property PACKAGE_PIN G17 [get_ports sda]
set_property IOSTANDARD LVCMOS33 [get_ports sda]
set_property PULLUP true [get_ports sda]
