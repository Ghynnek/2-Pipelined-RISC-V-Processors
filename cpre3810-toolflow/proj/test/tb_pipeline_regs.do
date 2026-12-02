# tb_pipeline_regs.do -- section 2.a.iii waveform (Andres's tb_pipeline_regs.vhd)
# QuestaSim: cd to cpre3810-toolflow/proj, then   do test/tb_pipeline_regs.do
# Transcript ends with "ALL PIPELINE REGISTER TESTS PASSED".
do test/compile_hw.do
vsim -voptargs=+acc -wlf tb_pipeline_regs.wlf work.tb_pipeline_regs
log -r /*
set t sim:/tb_pipeline_regs
add wave $t/s_clk $t/s_rst
add wave -label "stall IF/ID"  $t/s_stall_ifid
add wave -label "stall ID/EX"  $t/s_stall_idex
add wave -label "stall EX/MEM" $t/s_stall_exmem
add wave -label "stall MEM/WB" $t/s_stall_memwb
add wave -label "flush IF/ID"  $t/s_flush_ifid
add wave -label "flush ID/EX"  $t/s_flush_idex
add wave -label "flush EX/MEM" $t/s_flush_exmem
add wave -label "flush MEM/WB" $t/s_flush_memwb
add wave -unsigned -label "value in"      $t/s_in
add wave -unsigned -label "IF/ID out"     $t/s_ifid_out
add wave -unsigned -label "ID/EX out"     $t/s_idex_out
add wave -label "ID/EX valid"             $t/s_idex_rw
add wave -unsigned -label "EX/MEM out"    $t/s_exmem_out
add wave -label "EX/MEM valid"            $t/s_exmem_rw
add wave -unsigned -label "MEM/WB out"    $t/s_memwb_out
add wave -label "MEM/WB valid"            $t/s_memwb_rw
run 500 ns   ;# tb has no stop: tests finish by 451 ns
wave zoom full
