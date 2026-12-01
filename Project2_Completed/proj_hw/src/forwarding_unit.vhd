-------------------------------------------------------------------------
-- forwarding_unit.vhd
-- Forwarding (bypass) select logic for the hardware-scheduled pipeline.
--
-- EX-stage operand forwarding (o_fwd_a / o_fwd_b):
--   "01" EX/MEM -> EX : mem_reg_write & mem_rd /= 0 & mem_rd = ex_rs
--   "10" MEM/WB -> EX : wb_reg_write  & wb_rd  /= 0 & wb_rd  = ex_rs
--                       (and NOT the EX/MEM case -> most recent value wins)
--   "00" otherwise    : value read from the register file in ID
--   o_fwd_b is applied BEFORE the ALUSrc mux, so it also supplies the store
--   data (rs2) that travels to the MEM stage.
--
-- ID-stage register-file bypass (o_byp_a / o_byp_b):
--   The register file writes on the rising edge at the end of WB, so an
--   instruction in ID would read the stale value in the same cycle.
--   '1' when wb_reg_write & wb_rd /= 0 & wb_rd = id_rs  -> use WB data.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity forwarding_unit is
  port (
    i_ex_rs1       : in  std_logic_vector(4 downto 0);
    i_ex_rs2       : in  std_logic_vector(4 downto 0);
    i_id_rs1       : in  std_logic_vector(4 downto 0);
    i_id_rs2       : in  std_logic_vector(4 downto 0);
    i_mem_rd       : in  std_logic_vector(4 downto 0);
    i_mem_reg_write: in  std_logic;
    i_wb_rd        : in  std_logic_vector(4 downto 0);
    i_wb_reg_write : in  std_logic;
    o_fwd_a        : out std_logic_vector(1 downto 0);
    o_fwd_b        : out std_logic_vector(1 downto 0);
    o_byp_a        : out std_logic;
    o_byp_b        : out std_logic
  );
end entity;

architecture dataflow of forwarding_unit is
  signal mem_ok, wb_ok : std_logic;
begin
  mem_ok <= '1' when i_mem_reg_write = '1' and i_mem_rd /= "00000" else '0';
  wb_ok  <= '1' when i_wb_reg_write  = '1' and i_wb_rd  /= "00000" else '0';

  o_fwd_a <= "01" when mem_ok = '1' and i_mem_rd = i_ex_rs1 else
             "10" when wb_ok  = '1' and i_wb_rd  = i_ex_rs1 else
             "00";

  o_fwd_b <= "01" when mem_ok = '1' and i_mem_rd = i_ex_rs2 else
             "10" when wb_ok  = '1' and i_wb_rd  = i_ex_rs2 else
             "00";

  o_byp_a <= '1' when wb_ok = '1' and i_wb_rd = i_id_rs1 else '0';
  o_byp_b <= '1' when wb_ok = '1' and i_wb_rd = i_id_rs2 else '0';
end architecture;
