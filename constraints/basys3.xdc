## Basys 3 constraints for BoardTop (course project: 1 MHz processor clock derived from the 100 MHz oscillator)

## Configuration bank voltage (Basys 3 standard; clears DRC warning CFGBVS-1)
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

## 100 MHz oscillator
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -period 10.000 -name sys_clk_pin -waveform {0 5} [get_ports clk]

## 1 MHz processor clock (divide-by-100 register in BoardTop)
create_generated_clock -name cpu_clk -source [get_ports clk] -divide_by 100 [get_pins clk_div_reg/Q]

## Reset = centre push button (btnC)
set_property PACKAGE_PIN U18 [get_ports pbin]
set_property IOSTANDARD LVCMOS33 [get_ports pbin]

## Slide switches SW0..SW15 -> physical_sw[0..15]
set_property PACKAGE_PIN V17 [get_ports {physical_sw[0]}]
set_property PACKAGE_PIN V16 [get_ports {physical_sw[1]}]
set_property PACKAGE_PIN W16 [get_ports {physical_sw[2]}]
set_property PACKAGE_PIN W17 [get_ports {physical_sw[3]}]
set_property PACKAGE_PIN W15 [get_ports {physical_sw[4]}]
set_property PACKAGE_PIN V15 [get_ports {physical_sw[5]}]
set_property PACKAGE_PIN W14 [get_ports {physical_sw[6]}]
set_property PACKAGE_PIN W13 [get_ports {physical_sw[7]}]
set_property PACKAGE_PIN V2  [get_ports {physical_sw[8]}]
set_property PACKAGE_PIN T3  [get_ports {physical_sw[9]}]
set_property PACKAGE_PIN T2  [get_ports {physical_sw[10]}]
set_property PACKAGE_PIN R3  [get_ports {physical_sw[11]}]
set_property PACKAGE_PIN W2  [get_ports {physical_sw[12]}]
set_property PACKAGE_PIN U1  [get_ports {physical_sw[13]}]
set_property PACKAGE_PIN T1  [get_ports {physical_sw[14]}]
set_property PACKAGE_PIN R2  [get_ports {physical_sw[15]}]

## LEDs LD0..LD15 -> physical_leds[0..15]
set_property PACKAGE_PIN U16 [get_ports {physical_leds[0]}]
set_property PACKAGE_PIN E19 [get_ports {physical_leds[1]}]
set_property PACKAGE_PIN U19 [get_ports {physical_leds[2]}]
set_property PACKAGE_PIN V19 [get_ports {physical_leds[3]}]
set_property PACKAGE_PIN W18 [get_ports {physical_leds[4]}]
set_property PACKAGE_PIN U15 [get_ports {physical_leds[5]}]
set_property PACKAGE_PIN U14 [get_ports {physical_leds[6]}]
set_property PACKAGE_PIN V14 [get_ports {physical_leds[7]}]
set_property PACKAGE_PIN V13 [get_ports {physical_leds[8]}]
set_property PACKAGE_PIN V3  [get_ports {physical_leds[9]}]
set_property PACKAGE_PIN W3  [get_ports {physical_leds[10]}]
set_property PACKAGE_PIN U3  [get_ports {physical_leds[11]}]
set_property PACKAGE_PIN P3  [get_ports {physical_leds[12]}]
set_property PACKAGE_PIN N3  [get_ports {physical_leds[13]}]
set_property PACKAGE_PIN P1  [get_ports {physical_leds[14]}]
set_property PACKAGE_PIN L1  [get_ports {physical_leds[15]}]

set_property IOSTANDARD LVCMOS33 [get_ports {physical_sw[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {physical_leds[*]}]
