-------------------------------------------------------------------------
-- store_align.vhd
-- MEM-stage store byte-enable and data-lane alignment (sb / sh / sw).
-- Same logic the team placed inline in the software-scheduled top level,
-- moved into its own entity so the hardware-scheduled top level stays
-- structural.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity store_align is
  port (
    i_addr   : in  std_logic_vector(1 downto 0);  -- byte offset (alu_result(1:0))
    i_funct3 : in  std_logic_vector(2 downto 0);  -- 000 sb, 001 sh, 010 sw
    i_data   : in  std_logic_vector(31 downto 0); -- rs2 value
    o_be     : out std_logic_vector(3 downto 0);
    o_data   : out std_logic_vector(31 downto 0)
  );
end entity;

architecture dataflow of store_align is
  signal sb_be, sh_be     : std_logic_vector(3 downto 0);
  signal sb_data, sh_data : std_logic_vector(31 downto 0);
begin
  with i_addr select
    sb_be <= "0001" when "00", "0010" when "01", "0100" when "10", "1000" when others;
  sh_be <= "0011" when i_addr(1) = '0' else "1100";
  with i_funct3 select
    o_be <= sb_be when "000", sh_be when "001", "1111" when others;

  with i_addr select
    sb_data <= x"000000" & i_data(7 downto 0)            when "00",
               x"0000" & i_data(7 downto 0) & x"00"      when "01",
               x"00" & i_data(7 downto 0) & x"0000"      when "10",
               i_data(7 downto 0) & x"000000"            when others;
  sh_data <= x"0000" & i_data(15 downto 0) when i_addr(1) = '0' else
             i_data(15 downto 0) & x"0000";
  with i_funct3 select
    o_data <= sb_data when "000", sh_data when "001", i_data when others;
end architecture;
