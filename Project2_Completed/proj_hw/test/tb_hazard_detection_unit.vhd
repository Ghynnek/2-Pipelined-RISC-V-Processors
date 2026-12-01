-------------------------------------------------------------------------
-- tb_hazard_detection_unit.vhd
-- Self-checking unit test for hazard_detection_unit (load-use stall and
-- branch/jump flush). Each vector prints its name; FAIL lines on error.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_hazard_detection_unit is
end tb_hazard_detection_unit;

architecture behavior of tb_hazard_detection_unit is
  signal id_inst  : std_logic_vector(31 downto 0) := x"00000013";
  signal ex_mr    : std_logic := '0';
  signal ex_rd    : std_logic_vector(4 downto 0) := "00000";
  signal redirect : std_logic := '0';
  signal pc_we, ifid_stall, ifid_flush, idex_flush, load_use : std_logic;
  signal vec_name : string(1 to 40) := (others => ' ');

  -- RISC-V encodings used as the instruction in ID
  constant ADD_X3_X1_X2  : std_logic_vector(31 downto 0) := x"002081B3"; -- add  x3,x1,x2
  constant ADD_X3_X2_X1  : std_logic_vector(31 downto 0) := x"001101B3"; -- add  x3,x2,x1
  constant ADDI_X3_X1_5  : std_logic_vector(31 downto 0) := x"00508193"; -- addi x3,x1,5
  constant SW_X1_0_X2    : std_logic_vector(31 downto 0) := x"00112023"; -- sw   x1,0(x2)  rs1=x2 rs2=x1
  constant SW_X2_0_X1    : std_logic_vector(31 downto 0) := x"0020A023"; -- sw   x2,0(x1)  rs1=x1 rs2=x2
  constant BEQ_X1_X2     : std_logic_vector(31 downto 0) := x"00208463"; -- beq  x1,x2,8
  constant JALR_X0_X1    : std_logic_vector(31 downto 0) := x"00008067"; -- jalr x0,0(x1)
  constant LUI_X3        : std_logic_vector(31 downto 0) := x"000081B7"; -- lui  x3,8 (bits 19:15 = 1)
  constant JAL_X1        : std_logic_vector(31 downto 0) := x"0010A0EF"; -- jal  (rs fields = imm bits)
  constant LW_X3_0_X1    : std_logic_vector(31 downto 0) := x"0000A183"; -- lw   x3,0(x1)
  constant ADD_X3_X0_X0  : std_logic_vector(31 downto 0) := x"000001B3"; -- add  x3,x0,x0
begin
  DUT: entity work.hazard_detection_unit port map(
    i_id_inst => id_inst, i_ex_mem_read => ex_mr, i_ex_rd => ex_rd, i_ex_redirect => redirect,
    o_pc_we => pc_we, o_ifid_stall => ifid_stall, o_ifid_flush => ifid_flush,
    o_idex_flush => idex_flush, o_load_use => load_use);

  P_TEST: process
    variable errors : integer := 0;
    procedure vec(name : string; inst : std_logic_vector(31 downto 0); mr : std_logic;
                  rd : integer; rdir : std_logic;
                  e_pcwe, e_ifst, e_iffl, e_idfl : std_logic) is
      variable rdv : std_logic_vector(4 downto 0);
    begin
      vec_name <= (others => ' '); vec_name(1 to name'length) <= name;
      rdv := std_logic_vector(to_unsigned(rd, 5));
      id_inst <= inst; ex_mr <= mr; ex_rd <= rdv; redirect <= rdir;
      wait for 10 ns;
      if pc_we /= e_pcwe or ifid_stall /= e_ifst or ifid_flush /= e_iffl or idex_flush /= e_idfl then
        errors := errors + 1;
        report "FAIL: " & name & " pc_we=" & std_logic'image(pc_we) & " ifid_stall=" &
               std_logic'image(ifid_stall) & " ifid_flush=" & std_logic'image(ifid_flush) &
               " idex_flush=" & std_logic'image(idex_flush) severity error;
      else
        report "ok  : " & name;
      end if;
    end procedure;
  begin
    --   name                                inst          ld  rd rdir  pcwe stall iffl idfl
    vec("no hazard (ALU in EX)",            ADD_X3_X1_X2, '0', 1, '0', '1', '0', '0', '0');
    vec("load-use on rs1 (R-type)",         ADD_X3_X1_X2, '1', 1, '0', '0', '1', '0', '1');
    vec("load-use on rs2 (R-type)",         ADD_X3_X2_X1, '1', 1, '0', '0', '1', '0', '1');
    vec("load-use on rs1 (I-type)",         ADDI_X3_X1_5, '1', 1, '0', '0', '1', '0', '1');
    vec("load, different rd -> no stall",   ADD_X3_X1_X2, '1', 7, '0', '1', '0', '0', '0');
    vec("load rd=x0 -> no stall",           ADD_X3_X0_X0, '1', 0, '0', '1', '0', '0', '0');
    vec("load -> store data (rs2)",         SW_X1_0_X2,   '1', 1, '0', '0', '1', '0', '1');
    vec("load -> store address (rs1)",      SW_X2_0_X1,   '1', 1, '0', '0', '1', '0', '1');
    vec("load -> branch operand",           BEQ_X1_X2,    '1', 2, '0', '0', '1', '0', '1');
    vec("load -> jalr base",                JALR_X0_X1,   '1', 1, '0', '0', '1', '0', '1');
    vec("load -> load base (lw x3,0(x1))",  LW_X3_0_X1,   '1', 1, '0', '0', '1', '0', '1');
    vec("lui: rs field match, no stall",    LUI_X3,       '1', 1, '0', '1', '0', '0', '0');
    vec("jal: rs field match, no stall",    JAL_X1,       '1', 1, '0', '1', '0', '0', '0');
    vec("I-type: imm bits in rs2 field",    ADDI_X3_X1_5, '1', 5, '0', '1', '0', '0', '0');
    vec("taken branch/jump in EX -> flush", ADD_X3_X1_X2, '0', 1, '1', '1', '0', '1', '1');
    vec("redirect has priority over stall", ADD_X3_X1_X2, '1', 1, '1', '1', '0', '1', '1');

    if errors = 0 then report "tb_hazard_detection_unit: PASS";
    else report "tb_hazard_detection_unit: FAIL " & integer'image(errors) severity error; end if;
    std.env.stop;
    wait;
  end process;
end behavior;
