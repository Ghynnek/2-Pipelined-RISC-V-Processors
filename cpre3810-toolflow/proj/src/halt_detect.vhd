-------------------------------------------------------------------------
-- halt_detect.vhd
-- Flags the halt instruction (wfi = 0x10500073) in the ID stage.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity halt_detect is
  port (
    i_inst : in  std_logic_vector(31 downto 0);
    o_halt : out std_logic
  );
end entity;

architecture dataflow of halt_detect is
begin
  o_halt <= '1' when i_inst = x"10500073" else '0';
end architecture;
