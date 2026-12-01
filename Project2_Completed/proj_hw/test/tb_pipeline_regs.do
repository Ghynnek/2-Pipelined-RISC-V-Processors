# tb_pipeline_regs.do -- section 2.a.iii waveform (all four pipeline registers)
# QuestaSim: cd to proj_hw, then   do test/tb_pipeline_regs.do
# Transcript ends with "tb_pipeline_regs: PASS (248 stage checks)".
do test/compile_hw.do
vsim -voptargs=+acc -wlf tb_pipeline_regs.wlf work.tb_pipeline_regs
log -r /*
set tb sim:/tb_pipeline_regs
add wave $tb/clk $tb/rst
add wave -ascii $tb/test_phase
add wave -unsigned $tb/cycle
add wave -group Controls -label "stall(IF/ID,ID/EX,EX/MEM,MEM/WB)" $tb/stall
add wave -group Controls -label "flush(IF/ID,ID/EX,EX/MEM,MEM/WB)" $tb/flush
add wave -unsigned -group IF_ID  -label "input tag" $tb/f_pc
add wave -unsigned -group IF_ID  -label "IF/ID tag" $tb/d_pc
add wave -hex      -group IF_ID  $tb/d_inst
add wave -unsigned -group ID_EX  -label "ID/EX tag" $tb/e_pc
add wave           -group ID_EX  -label "ID/EX valid" $tb/e_reg_write
add wave -unsigned -group EX_MEM -label "EX/MEM tag" $tb/m_alu
add wave           -group EX_MEM -label "EX/MEM valid" $tb/m_reg_write
add wave -unsigned -group MEM_WB -label "MEM/WB tag" $tb/w_alu
add wave           -group MEM_WB -label "MEM/WB valid" $tb/w_reg_write
run -all
wave zoom full
