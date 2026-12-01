-------------------------------------------------------------------------
-- hazard_detection_unit.vhd
-- Stall / flush control for the hardware-scheduled pipeline.
--
-- Data hazard (the only one forwarding cannot cover): LOAD-USE
--   A load in EX whose rd is read by the instruction in ID.
--   load_use = ex_mem_read & (ex_rd /= x0) &
--              ((id_uses_rs1 & ex_rd = id_rs1) | (id_uses_rs2 & ex_rd = id_rs2))
--   Action : hold PC, hold IF/ID, flush ID/EX (insert one bubble).
--   After the 1-cycle bubble the load is in WB and the value is forwarded
--   MEM/WB -> EX by the forwarding unit.
--
-- Control hazard: branches, jal and jalr resolve in EX (ex_redirect = 1).
--   Action : load the new PC, flush IF/ID and ID/EX (squash the two
--   wrong-path instructions). No prediction, no delay slots.
--
-- Which ID instructions actually read rs1 / rs2 is decoded from the opcode
-- so that lui/auipc/jal (whose rs fields are immediate bits) never cause a
-- false stall.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity hazard_detection_unit is
  port (
    i_id_inst     : in  std_logic_vector(31 downto 0); -- instruction in ID
    i_ex_mem_read : in  std_logic;                     -- EX instr is a load
    i_ex_rd       : in  std_logic_vector(4 downto 0);
    i_ex_redirect : in  std_logic;                     -- EX instr changes the PC
    o_pc_we       : out std_logic;                     -- 0 = stall PC
    o_ifid_stall  : out std_logic;
    o_ifid_flush  : out std_logic;
    o_idex_flush  : out std_logic;
    o_load_use    : out std_logic                      -- for waveforms / debug
  );
end entity;

architecture dataflow of hazard_detection_unit is
  signal opcode              : std_logic_vector(6 downto 0);
  signal id_rs1, id_rs2      : std_logic_vector(4 downto 0);
  signal uses_rs1, uses_rs2  : std_logic;
  signal hit1, hit2, load_use: std_logic;
begin
  opcode <= i_id_inst(6 downto 0);
  id_rs1 <= i_id_inst(19 downto 15);
  id_rs2 <= i_id_inst(24 downto 20);

  -- rs1 read by: R, I-ALU, load, store, branch, jalr
  uses_rs1 <= '1' when opcode = "0110011" or opcode = "0010011" or opcode = "0000011" or
                       opcode = "0100011" or opcode = "1100011" or opcode = "1100111"
              else '0';
  -- rs2 read by: R, store (data), branch
  uses_rs2 <= '1' when opcode = "0110011" or opcode = "0100011" or opcode = "1100011"
              else '0';

  hit1 <= '1' when uses_rs1 = '1' and i_ex_rd = id_rs1 else '0';
  hit2 <= '1' when uses_rs2 = '1' and i_ex_rd = id_rs2 else '0';

  load_use <= '1' when i_ex_mem_read = '1' and i_ex_rd /= "00000" and (hit1 = '1' or hit2 = '1')
              else '0';

  -- A redirect and a load-use can never coincide (the EX instruction cannot
  -- be both a load and a branch/jump) but the redirect is given priority.
  o_pc_we      <= '1' when i_ex_redirect = '1' else not load_use;
  o_ifid_stall <= load_use and not i_ex_redirect;
  o_ifid_flush <= i_ex_redirect;
  o_idex_flush <= i_ex_redirect or load_use;
  o_load_use   <= load_use;
end architecture;
