-------------------------------------------------------------------------
-- tb_forwarding_unit.vhd
-- Self-checking unit test for forwarding_unit:
--   fwd_a/fwd_b : 00 = no forward, 01 = EX/MEM -> EX, 10 = MEM/WB -> EX
--   byp_a/byp_b : WB -> ID register-file bypass
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_forwarding_unit is
end tb_forwarding_unit;

architecture behavior of tb_forwarding_unit is
  signal ex_rs1, ex_rs2, id_rs1, id_rs2, mem_rd, wb_rd : std_logic_vector(4 downto 0) := (others => '0');
  signal mem_we, wb_we : std_logic := '0';
  signal fwd_a, fwd_b : std_logic_vector(1 downto 0);
  signal byp_a, byp_b : std_logic;
  signal vec_name : string(1 to 40) := (others => ' ');
begin
  DUT: entity work.forwarding_unit port map(
    i_ex_rs1 => ex_rs1, i_ex_rs2 => ex_rs2, i_id_rs1 => id_rs1, i_id_rs2 => id_rs2,
    i_mem_rd => mem_rd, i_mem_reg_write => mem_we, i_wb_rd => wb_rd, i_wb_reg_write => wb_we,
    o_fwd_a => fwd_a, o_fwd_b => fwd_b, o_byp_a => byp_a, o_byp_b => byp_b);

  P_TEST: process
    variable errors : integer := 0;
    function r(i : integer) return std_logic_vector is
    begin return std_logic_vector(to_unsigned(i, 5)); end function;
    procedure vec(name : string; ers1, ers2, irs1, irs2, mrd : integer; mwe : std_logic;
                  wrd : integer; wwe : std_logic;
                  e_fa, e_fb : std_logic_vector(1 downto 0); e_ba, e_bb : std_logic) is
    begin
      vec_name <= (others => ' '); vec_name(1 to name'length) <= name;
      ex_rs1 <= r(ers1); ex_rs2 <= r(ers2); id_rs1 <= r(irs1); id_rs2 <= r(irs2);
      mem_rd <= r(mrd); mem_we <= mwe; wb_rd <= r(wrd); wb_we <= wwe;
      wait for 10 ns;
      if fwd_a /= e_fa or fwd_b /= e_fb or byp_a /= e_ba or byp_b /= e_bb then
        errors := errors + 1;
        report "FAIL: " & name & " fwd_a=" & to_string(fwd_a) & " fwd_b=" & to_string(fwd_b) &
               " byp_a=" & std_logic'image(byp_a) & " byp_b=" & std_logic'image(byp_b) severity error;
      else
        report "ok  : " & name;
      end if;
    end procedure;
  begin
    --   name                               exrs1 exrs2 idrs1 idrs2 mrd mwe  wrd wwe  fa    fb   ba   bb
    vec("no dependence",                     1,    2,    3,    4,   5, '1',  6, '1', "00", "00", '0', '0');
    vec("EX/MEM -> EX rs1",                  5,    2,    3,    4,   5, '1',  6, '1', "01", "00", '0', '0');
    vec("EX/MEM -> EX rs2",                  1,    5,    3,    4,   5, '1',  6, '1', "00", "01", '0', '0');
    vec("MEM/WB -> EX rs1",                  6,    2,    3,    4,   5, '1',  6, '1', "10", "00", '0', '0');
    vec("MEM/WB -> EX rs2",                  1,    6,    3,    4,   5, '1',  6, '1', "00", "10", '0', '0');
    vec("both operands, different stages",   5,    6,    3,    4,   5, '1',  6, '1', "01", "10", '0', '0');
    vec("both operands same reg (EX/MEM)",   5,    5,    3,    4,   5, '1',  6, '1', "01", "01", '0', '0');
    vec("EX/MEM wins over MEM/WB (same rd)", 7,    7,    3,    4,   7, '1',  7, '1', "01", "01", '0', '0');
    vec("rd = x0 never forwarded",           0,    0,    0,    0,   0, '1',  0, '1', "00", "00", '0', '0');
    vec("EX/MEM no RegWrite (store/branch)", 5,    5,    3,    4,   5, '0',  6, '1', "00", "00", '0', '0');
    vec("MEM/WB no RegWrite",                6,    6,    6,    6,   5, '1',  6, '0', "00", "00", '0', '0');
    vec("no RegWrite at MEM falls to WB",    7,    1,    3,    4,   7, '0',  7, '1', "10", "00", '0', '0');
    vec("WB -> ID bypass rs1",               1,    2,    6,    4,   5, '1',  6, '1', "00", "00", '1', '0');
    vec("WB -> ID bypass rs2",               1,    2,    3,    6,   5, '1',  6, '1', "00", "00", '0', '1');
    vec("WB -> ID and WB -> EX together",    6,    2,    6,    6,   5, '1',  6, '1', "10", "00", '1', '1');

    if errors = 0 then report "tb_forwarding_unit: PASS";
    else report "tb_forwarding_unit: FAIL " & integer'image(errors) severity error; end if;
    std.env.stop;
    wait;
  end process;
end behavior;
