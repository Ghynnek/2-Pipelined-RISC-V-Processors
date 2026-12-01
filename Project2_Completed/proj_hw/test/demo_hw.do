# demo_hw.do -- run one program on the HARDWARE-scheduled pipeline with an
# organised waveform (for report screenshots, section 2.e).
# QuestaSim: cd to proj_hw, then e.g.
#   set program hw_load_use
#   do test/demo_hw.do
# program = any folder name in hex/ :
#   hw_fwd_exmem hw_fwd_memwb hw_load_use hw_fwd_store hw_fwd_special
#   hw_fwd_branch_jalr hw_data_combo hw_cf_beq hw_cf_bne hw_cf_blt hw_cf_bge
#   hw_cf_bltu hw_cf_bgeu hw_cf_jal hw_cf_jalr hw_cf_combo
#   proj1_base_test proj1_cf_test proj1_mergesort proj1_extrasort grendel
if {![info exists program]} {set program hw_load_use}
do test/compile_hw.do
vsim -voptargs=+acc -wlf ${program}.wlf work.tb_hw_demo
log -r /*
set cpu sim:/tb_hw_demo/MyRiscv
add wave -group Clock $cpu/iCLK $cpu/iRST
add wave -hex -group IF $cpu/s_PC $cpu/s_Inst
add wave -hex -group ID $cpu/d_pc $cpu/d_inst $cpu/d_rf_read1 $cpu/d_rf_read2 $cpu/d_reg_read1 $cpu/d_reg_read2
add wave -hex -group EX $cpu/e_pc $cpu/e_rs1 $cpu/e_rs2 $cpu/e_rd $cpu/e_reg_read1 $cpu/e_reg_read2 $cpu/x_rs1_val $cpu/x_rs2_val $cpu/x_alu_result
add wave -group EX $cpu/e_branch $cpu/e_jump $cpu/e_jump_reg $cpu/e_mem_to_reg
add wave -hex -group MEM $cpu/m_rd $cpu/m_reg_write $cpu/m_fwd_data $cpu/s_DMemWr $cpu/s_DMemAddr $cpu/s_DMemData $cpu/s_DMemBE
add wave -hex -group WB $cpu/s_RegWr $cpu/s_RegWrAddr $cpu/s_RegWrData $cpu/s_Halt
add wave -group Hazard $cpu/h_load_use $cpu/h_pc_we $cpu/h_ifid_stall $cpu/h_ifid_flush $cpu/h_idex_flush $cpu/x_redirect
add wave -group Forwarding $cpu/fwd_a $cpu/fwd_b $cpu/byp_a $cpu/byp_b
mem load -infile hex/$program/imem.hex -format hex $cpu/IMem
if {[file size hex/$program/dmem.hex] > 0} {
  mem load -infile hex/$program/dmem.hex -format hex $cpu/DMem
}
run 10 ms
wave zoom full
# Simulation stops when wfi reaches WB. The .wlf is saved in proj_hw.
