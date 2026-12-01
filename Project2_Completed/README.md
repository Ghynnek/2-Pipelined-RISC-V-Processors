# CprE 3810 Project Part 2: completed project

Team E_08. This folder is separate from the team's repository. Team files
were copied here unchanged, and new work sits next to them.

## 1. What the team had already finished

| Spec item | Status in the team repo |
|---|---|
| 1.a/1.b Software-scheduled pipeline (`pipeline_regs.vhd`, `fetch_logic_sw.vhd`, SW `RISCV_Processor.vhd`) | Done |
| 1.c SW-scheduled programs (`riscv/sw/*_sw.s`: base, cf, mergesort, extrasort, grendel) | Done. base / cf / mergesort / grendel pass the toolflow (`output/`, `.wlf` present). extrasort_sw has no saved toolflow run. |
| 1.d SW synthesis | Done: 51.16 MHz (`temp/timing.txt`) |
| 2.a Pipeline registers with stall + flush | RTL done (in `pipeline_regs.vhd`). **Testbench missing** |
| 2.b Forwarding unit / hazard detection unit | **Missing** |
| 2.c Control-hazard handling | **Missing** |
| 2.d Hardware-scheduled top level | **Missing** |
| 2.e HW tests + coverage spreadsheets | **Missing** |
| 2.f HW synthesis | **Missing** (needs a lab machine) |
| Report / team contract | Blank templates |

## 2. Folder layout

```
2-Pipelined-RISC-V-Processors-main (New Branch)/
  proj_sw/   exact copy of the team's cpre3810-toolflow/proj (software-scheduled, untouched)
  proj_hw/   hardware-scheduled pipeline
    src/       team files (unchanged copies) + NEW files listed below
    test/      team unit testbenches (copies) + NEW testbenches and .do scripts
    riscv/     team/course programs (unmodified) + NEW riscv/hw_tests/*.s
    hex/       pre-assembled imem/dmem hex for every program (used by demo_hw.do)
  docs/      coverage spreadsheet (xlsx + CSV)
```

### New files (everything else is a team or course file)

| File | Purpose |
|---|---|
| `proj_hw/src/hazard_detection_unit.vhd` | load-use stall, branch/jump flush |
| `proj_hw/src/forwarding_unit.vhd` | EX/MEM→EX, MEM/WB→EX forwarding, WB→ID bypass |
| `proj_hw/src/fetch_logic_hw.vhd` | team's fetch_logic_sw + PC write enable + redirect output |
| `proj_hw/src/store_align.vhd` | sb/sh/sw lane logic moved out of the top level |
| `proj_hw/src/TopLevel/RISCV_Processor.vhd` | **HW-scheduled top level** (replaces the SW one *in this copy only*) |
| `proj_hw/test/tb_pipeline_regs.vhd` (+ `.do`) | **2.a.iii**: all 4 registers, 4-cycle latency, per-register stall/flush |
| `proj_hw/test/tb_hazard_detection_unit.vhd` | 16 self-checking vectors |
| `proj_hw/test/tb_forwarding_unit.vhd` | 15 self-checking vectors |
| `proj_hw/test/tb_fetch_logic_hw.vhd` | PC reset, stall, every branch type, jal, jalr |
| `proj_hw/test/tb_hw_demo.vhd` | team's tb_sw_demo with the entity renamed, for waveforms |
| `proj_hw/test/compile_hw.do`, `demo_hw.do`, `run_unit_tests.do` | QuestaSim scripts |
| `proj_hw/riscv/hw_tests/*.s` | 16 hazard test programs (7 data, 9 control) |
| `docs/data_hazard_coverage.csv`, `docs/control_hazard_coverage.csv` | 2.e.i / 2.e.ii spreadsheets |

## 3. Design summary (hardware-scheduled)

* Branches, jal and jalr resolve in **EX**. A taken branch or jump flushes IF/ID + ID/EX (2-cycle penalty). No prediction and no delay slots.
* Forwarding into both EX operands from EX/MEM and MEM/WB. The rs2 forward sits before the ALUSrc mux, so store data is forwarded too.
* A load followed directly by a use stalls **1 cycle** (PC + IF/ID held, ID/EX bubble).
* WB→ID register-file bypass is done with muxes in front of the team's unmodified register file.
* `s_Halt` comes from MEM/WB, and a `wfi` on a squashed path never halts.

## 4. How to get your QuestaSim screenshots

In QuestaSim: `cd` to `2-Pipelined-RISC-V-Processors-main (New Branch)/proj_hw`, then

```
do test/run_unit_tests.do                       # all unit TBs print PASS
do test/tb_pipeline_regs.do                     # 2.a.iii waveform
set program hw_load_use;   do test/demo_hw.do   # any name in hex/
set program proj1_mergesort; do test/demo_hw.do
```

`demo_hw.do` adds **Hazard** and **Forwarding** wave groups, so stalls,
flushes and forward selects are visible.

### Running the official toolflow (compare against RARS)

The toolflow always uses the folder named `proj`. To test the HW design:
1. Rename the team's `cpre3810-toolflow/proj` to `proj_sw_backup` (or copy it elsewhere).
2. Copy `2-Pipelined-RISC-V-Processors-main (New Branch)/proj_hw` to `cpre3810-toolflow/proj`.
3. `./3810_tf.sh test proj/riscv/hw_tests/*.s proj/riscv/proj1_*.s proj/riscv/grendel.s`
4. `./3810_tf.sh synth` gives the 2.f FMax (`temp/timing.txt`).
5. `./3810_tf.sh submit hw` builds `submit_proj2_hw.zip`. Repeat with `proj_sw` and `submit sw`.

## 5. What was verified, and what was not

Verified against RARS with the toolflow's `dump_compare.py`, and run in
QuestaSim (report Figures 1-10). Synthesized with Quartus via `3810_tf.sh synth`. Still for the team to do: the report,
schematic drawings, team contract, and 2.f synthesis.
