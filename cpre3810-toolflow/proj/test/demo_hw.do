# demo_hw.do -- run one program on the HARDWARE-scheduled pipeline with a flat,
# readable waveform (report section 2.e).
# QuestaSim: cd to cpre3810-toolflow/proj, then e.g.
#   set program hw_load_use
#   do test/demo_hw.do
# program = any folder name in hex/
# Forward select encoding (forwarding_unit): 10 = EX/MEM -> EX, 01 = MEM/WB -> EX, 00 = none
if {![info exists program]} {set program hw_load_use}
do test/compile_hw.do
vsim -voptargs=+acc -wlf ${program}.wlf work.tb_hw_demo
log -r /*
set c sim:/tb_hw_demo/MyRiscv
add wave $c/iCLK
add wave -hex -label "IF PC" $c/s_PC
add wave -hex -label "ID instr" $c/d_inst
add wave -label "LOAD-USE stall" $c/U_HAZARD/s_load_use
add wave -label "PC stall" $c/h_pc_stall
add wave -label "IF/ID stall" $c/h_ifid_stall
add wave -label "redirect (taken br/jump)" $c/f_redirect
add wave -label "IF/ID flush" $c/h_ifid_flush
add wave -label "ID/EX flush" $c/h_idex_flush
add wave -unsigned -label "EX rs1" $c/e_rs1
add wave -unsigned -label "EX rs2" $c/e_rs2
add wave -label "fwd_a (10=EX/MEM 01=MEM/WB)" $c/x_fwd_a
add wave -label "fwd_b (10=EX/MEM 01=MEM/WB)" $c/x_fwd_b
add wave -hex -label "ID rs1 regfile" $c/d_reg_read1
add wave -hex -label "ID rs1 after WB bypass" $c/d_rs1_val
add wave -hex -label "EX rs1 after fwd" $c/x_rs1_val
add wave -hex -label "EX rs2 after fwd" $c/x_rs2_val
add wave -hex -label "ALU result" $c/x_alu_result
add wave -label "MEM write" $c/s_DMemWr
add wave -label "WB RegWr" $c/s_RegWr
add wave -unsigned -label "WB reg" $c/s_RegWrAddr
add wave -hex -label "WB data" $c/s_RegWrData
add wave -label "halt" $c/s_Halt
mem load -infile hex/$program/imem.hex -format hex $c/IMem
if {[file size hex/$program/dmem.hex] > 0} {
  mem load -infile hex/$program/dmem.hex -format hex $c/DMem
}
run 10 ms
wave zoom full
