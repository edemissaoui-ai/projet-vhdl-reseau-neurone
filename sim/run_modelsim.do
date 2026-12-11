set current_dir [file normalize [pwd]]
if {[file tail $current_dir] ne "sim"} {
    set sim_dir [file join $current_dir sim]
    if {![file isdirectory $sim_dir]} {
        error "Run this script from the project root or sim directory"
    }
    cd $sim_dir
}

if {![file exists work]} {
    vlib work
}
vmap work work

vcom -93 ../rtl/pkg/npu_pkg.vhd
vcom -93 ../rtl_generated/mnist_pkg.vhd
vcom -93 ../rtl/pkg/bias_data_pkg.vhd
vcom -93 ../rtl_generated/rom_images_pkg.vhd
vcom -93 ../rtl_generated/rom_weights_pkg.vhd

vcom -93 ../rtl/compute/mul8.vhd
vcom -93 ../rtl/compute/mac_unit.vhd
vcom -93 ../rtl/compute/neural_core.vhd
vcom -93 ../rtl/compute/argmax.vhd
vcom -93 ../rtl/control/controller_fsm.vhd
vcom -93 ../rtl/mem/rom_addr_gen.vhd
vcom -93 ../rtl/mem/rom_images.vhd
vcom -93 ../rtl/mem/rom_poids.vhd
vcom -93 ../rtl/top/mini_npu_core.vhd
vcom -93 ../rtl/top/top.vhd

vcom -93 ../tb/generated/tb_expected_pkg.vhd
vcom -93 ../tb/tb_rom.vhd

vsim work.tb_rom
run -all
quit -f
