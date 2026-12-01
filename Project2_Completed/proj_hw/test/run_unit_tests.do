# run_unit_tests.do -- runs every self-checking unit testbench in batch.
# QuestaSim: cd to proj_hw, then   do test/run_unit_tests.do
# Each prints "<name>: PASS" in the transcript (FAIL lines on error).
do test/compile_hw.do
foreach t {tb_pipeline_regs tb_hazard_detection_unit tb_forwarding_unit tb_fetch_logic_hw} {
  vsim -voptargs=+acc work.$t
  run -all
  quit -sim
}
