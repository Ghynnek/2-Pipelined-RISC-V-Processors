-------------------------------------------------------------------------
-- tb_fetch_logic_hw.vhd
-- Self-checking test of fetch_logic_hw: reset to 0x00400000, sequential
-- fetch, PC stall (i_pc_we = 0), taken / not-taken branches, jal, jalr,
-- and the o_redirect output used to flush IF/ID and ID/EX.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity tb_fetch_logic_hw is
end tb_fetch_logic_hw;

architecture behavior of tb_fetch_logic_hw is
  constant cPER : time := 20 ns;
  signal clk : std_logic := '0';
  signal reset, pc_we : std_logic := '1';
  signal branch_pc, imm, alu_result : std_logic_vector(31 downto 0) := (others => '0');
  signal zero : std_logic := '0';
  signal funct3 : std_logic_vector(2 downto 0) := "000";
  signal Branch, Jump, JumpReg : std_logic := '0';
  signal pc, pc_plus4 : std_logic_vector(31 downto 0);
  signal redirect : std_logic;
begin
  clk <= not clk after cPER / 2;

  DUT: entity work.fetch_logic_hw port map(
    clk => clk, reset => reset, i_pc_we => pc_we, branch_pc => branch_pc, imm => imm,
    alu_result => alu_result, zero => zero, funct3 => funct3, Branch => Branch,
    Jump => Jump, JumpReg => JumpReg, pc => pc, pc_plus4 => pc_plus4, o_redirect => redirect);

  P_TEST: process
    variable errors : integer := 0;
    procedure expect(name : string; exp_pc : std_logic_vector(31 downto 0); exp_rd : std_logic) is
    begin
      if pc /= exp_pc then
        errors := errors + 1;
        report "FAIL: " & name & " pc=" & to_hstring(pc) & " expected " & to_hstring(exp_pc) severity error;
      else
        report "ok  : " & name & " pc=" & to_hstring(pc);
      end if;
      if redirect /= exp_rd then
        errors := errors + 1;
        report "FAIL: " & name & " redirect=" & std_logic'image(redirect) severity error;
      end if;
    end procedure;
    procedure clock is begin wait until rising_edge(clk); wait for 1 ns; end procedure;
  begin
    reset <= '1'; pc_we <= '1';
    wait for 1 ns;
    expect("reset value", x"00400000", '0');
    wait until falling_edge(clk); reset <= '0';
    clock; expect("sequential +4", x"00400004", '0');
    clock; expect("sequential +4", x"00400008", '0');

    -- stall: PC holds
    pc_we <= '0';
    clock; expect("stall holds PC", x"00400008", '0');
    clock; expect("stall holds PC (2nd cycle)", x"00400008", '0');
    pc_we <= '1';
    clock; expect("resume after stall", x"0040000C", '0');

    -- beq taken (zero=1) : target = branch_pc + imm  (branch_pc = EX instruction PC)
    branch_pc <= x"00400004"; imm <= x"00000020"; Branch <= '1'; funct3 <= "000"; zero <= '1';
    wait for 1 ns; assert redirect = '1' report "FAIL: beq taken redirect" severity error;
    if redirect /= '1' then errors := errors + 1; end if;
    clock; expect("beq taken -> EX.pc+imm", x"00400024", '1');
    -- beq not taken
    zero <= '0';
    wait for 1 ns; clock; expect("beq not taken -> +4", x"00400028", '0');
    -- bne taken (zero = 0)
    funct3 <= "001"; branch_pc <= x"00400028"; imm <= x"FFFFFFF8"; -- -8
    wait for 1 ns; clock; expect("bne taken, negative offset", x"00400020", '1');
    -- blt taken (slt result = 1)
    funct3 <= "100"; alu_result <= x"00000001"; branch_pc <= x"00400020"; imm <= x"00000010";
    wait for 1 ns; clock; expect("blt taken", x"00400030", '1');
    -- bge not taken (slt result = 1)
    funct3 <= "101";
    wait for 1 ns; clock; expect("bge not taken", x"00400034", '0');
    -- bltu not taken / bgeu taken (sltu result = 0)
    alu_result <= x"00000000"; funct3 <= "110";
    wait for 1 ns; clock; expect("bltu not taken", x"00400038", '0');
    funct3 <= "111"; branch_pc <= x"00400038"; imm <= x"00000100";
    wait for 1 ns; clock; expect("bgeu taken", x"00400138", '1');
    Branch <= '0';
    -- jal
    Jump <= '1'; branch_pc <= x"00400138"; imm <= x"00000008";
    wait for 1 ns; clock; expect("jal", x"00400140", '1');
    Jump <= '0';
    -- jalr: target = (rs1+imm) & ~1
    JumpReg <= '1'; alu_result <= x"00400205";
    wait for 1 ns; clock; expect("jalr clears bit 0", x"00400204", '1');
    -- redirect while stalled: redirect must still update PC (hazard unit sets pc_we=1)
    JumpReg <= '0';
    clock; expect("sequential after jalr", x"00400208", '0');

    if errors = 0 then report "tb_fetch_logic_hw: PASS";
    else report "tb_fetch_logic_hw: FAIL " & integer'image(errors) severity error; end if;
    std.env.stop;
    wait;
  end process;
end behavior;
