-------------------------------------------------------------------------
-- wb_bypass.vhd
-- WB -> ID register-file bypass for one read port.
-- If the register being written in WB this cycle is the one being read in
-- ID, pass the write data through instead of the (old) register-file value.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity wb_bypass is
  port (
    i_wr_en   : in  std_logic;                      -- s_RegWr
    i_wr_addr : in  std_logic_vector(4 downto 0);   -- s_RegWrAddr
    i_wr_data : in  std_logic_vector(31 downto 0);  -- s_RegWrData
    i_rs      : in  std_logic_vector(4 downto 0);   -- register read in ID
    i_rf_data : in  std_logic_vector(31 downto 0);  -- register-file output
    o_data    : out std_logic_vector(31 downto 0)   -- value to use in ID
  );
end entity;

architecture dataflow of wb_bypass is
begin
  o_data <= i_wr_data when (i_wr_en = '1' and i_wr_addr /= "00000" and i_wr_addr = i_rs) else i_rf_data;
end architecture;
