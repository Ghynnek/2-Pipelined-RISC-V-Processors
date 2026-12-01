-------------------------------------------------------------------------
-- tb_pipeline_regs.vhd   (Project Part 2, section 2.a.iii)
--
-- Instantiates ALL FOUR pipeline registers (IF/ID -> ID/EX -> EX/MEM ->
-- MEM/WB) chained together in a single design and shows:
--   1. A value stored in IF/ID is available at the MEM/WB output exactly
--      four cycles later.
--   2. A new value can be inserted every single cycle.
--   3. Each register can be individually STALLED (holds its value).
--   4. Each register can be individually FLUSHED (becomes a bubble/NOP).
--
-- Each value is a "tag" carried as the PC field. Stage observations:
--   IF/ID  : o_pc            ID/EX : o_pc
--   EX/MEM : o_alu_result    MEM/WB: o_alu_result
-- A valid bit rides along in reg_write (IF/ID uses inst /= NOP); a flushed
-- register therefore shows tag 0 / valid 0.
--
-- The testbench keeps a golden model of the four stages, compares every
-- cycle, and prints PASS/FAIL. In QuestaSim look at the "IF_ID", "ID_EX",
-- "EX_MEM", "MEM_WB" and "Controls" wave groups (see test/tb_pipeline_regs.do).
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_pipeline_regs is
end tb_pipeline_regs;

architecture behavior of tb_pipeline_regs is

  constant cCLK_PER : time := 20 ns;
  constant NOP      : std_logic_vector(31 downto 0) := x"00000013";

  signal clk, rst : std_logic := '0';
  -- per-register controls
  signal stall, flush : std_logic_vector(0 to 3) := (others => '0');  -- 0=IF/ID .. 3=MEM/WB
  signal cycle : integer := 0;
  signal test_phase : string(1 to 32) := (others => ' ');

  -- IF/ID
  signal f_pc, f_pc4, f_inst : std_logic_vector(31 downto 0) := (others => '0');
  signal d_pc, d_pc4, d_inst : std_logic_vector(31 downto 0);
  signal d_valid : std_logic;
  -- ID/EX
  signal e_reg_write, e_alu_src, e_auipc, e_mem_write, e_mem_to_reg, e_branch,
         e_jump, e_jump_reg, e_lui, e_halt : std_logic;
  signal e_alu_ctrl : std_logic_vector(3 downto 0);
  signal e_pc, e_pc4, e_rr1, e_rr2, e_imm : std_logic_vector(31 downto 0);
  signal e_funct3 : std_logic_vector(2 downto 0);
  signal e_rs1, e_rs2, e_rd : std_logic_vector(4 downto 0);
  -- EX/MEM
  signal m_reg_write, m_mem_write, m_mem_to_reg, m_jump, m_jump_reg, m_lui, m_halt : std_logic;
  signal m_pc4, m_alu, m_rr2, m_imm : std_logic_vector(31 downto 0);
  signal m_funct3 : std_logic_vector(2 downto 0);
  signal m_rd : std_logic_vector(4 downto 0);
  -- MEM/WB
  signal w_reg_write, w_mem_to_reg, w_jump, w_jump_reg, w_lui, w_halt : std_logic;
  signal w_pc4, w_alu, w_dmem, w_imm : std_logic_vector(31 downto 0);
  signal w_funct3 : std_logic_vector(2 downto 0);
  signal w_rd : std_logic_vector(4 downto 0);

begin

  clk <= not clk after cCLK_PER / 2;

  d_valid <= '0' when d_inst = NOP else '1';

  U_IF_ID: entity work.reg_IF_ID port map(
    i_clk => clk, i_rst => rst, i_stall => stall(0), i_flush => flush(0),
    i_pc => f_pc, i_pc_plus4 => f_pc4, i_inst => f_inst,
    o_pc => d_pc, o_pc_plus4 => d_pc4, o_inst => d_inst);

  U_ID_EX: entity work.reg_ID_EX port map(
    i_clk => clk, i_rst => rst, i_stall => stall(1), i_flush => flush(1),
    i_reg_write => d_valid, i_alu_src => d_valid, i_auipc => '0', i_mem_write => d_valid,
    i_mem_to_reg => d_valid, i_branch => '0', i_jump => '0', i_jump_reg => '0',
    i_lui => '0', i_halt => '0', i_alu_ctrl => "0000",
    i_pc => d_pc, i_pc_plus4 => d_pc4, i_reg_read1 => d_pc, i_reg_read2 => d_inst,
    i_imm => d_inst, i_funct3 => d_inst(14 downto 12), i_rs1 => d_inst(19 downto 15),
    i_rs2 => d_inst(24 downto 20), i_rd => d_inst(11 downto 7),
    o_reg_write => e_reg_write, o_alu_src => e_alu_src, o_auipc => e_auipc,
    o_mem_write => e_mem_write, o_mem_to_reg => e_mem_to_reg, o_branch => e_branch,
    o_jump => e_jump, o_jump_reg => e_jump_reg, o_lui => e_lui, o_halt => e_halt,
    o_alu_ctrl => e_alu_ctrl, o_pc => e_pc, o_pc_plus4 => e_pc4,
    o_reg_read1 => e_rr1, o_reg_read2 => e_rr2, o_imm => e_imm, o_funct3 => e_funct3,
    o_rs1 => e_rs1, o_rs2 => e_rs2, o_rd => e_rd);

  U_EX_MEM: entity work.reg_EX_MEM port map(
    i_clk => clk, i_rst => rst, i_stall => stall(2), i_flush => flush(2),
    i_reg_write => e_reg_write, i_mem_write => e_mem_write, i_mem_to_reg => e_mem_to_reg,
    i_jump => '0', i_jump_reg => '0', i_lui => '0', i_halt => '0',
    i_pc_plus4 => e_pc4, i_alu_result => e_pc, i_reg_read2 => e_rr2, i_imm => e_imm,
    i_funct3 => e_funct3, i_rd => e_rd,
    o_reg_write => m_reg_write, o_mem_write => m_mem_write, o_mem_to_reg => m_mem_to_reg,
    o_jump => m_jump, o_jump_reg => m_jump_reg, o_lui => m_lui, o_halt => m_halt,
    o_pc_plus4 => m_pc4, o_alu_result => m_alu, o_reg_read2 => m_rr2, o_imm => m_imm,
    o_funct3 => m_funct3, o_rd => m_rd);

  U_MEM_WB: entity work.reg_MEM_WB port map(
    i_clk => clk, i_rst => rst, i_stall => stall(3), i_flush => flush(3),
    i_reg_write => m_reg_write, i_mem_to_reg => m_mem_to_reg, i_jump => '0',
    i_jump_reg => '0', i_lui => '0', i_halt => '0',
    i_pc_plus4 => m_pc4, i_alu_result => m_alu, i_dmem_out => m_rr2, i_imm => m_imm,
    i_funct3 => m_funct3, i_rd => m_rd,
    o_reg_write => w_reg_write, o_mem_to_reg => w_mem_to_reg, o_jump => w_jump,
    o_jump_reg => w_jump_reg, o_lui => w_lui, o_halt => w_halt,
    o_pc_plus4 => w_pc4, o_alu_result => w_alu, o_dmem_out => w_dmem, o_imm => w_imm,
    o_funct3 => w_funct3, o_rd => w_rd);

  P_TEST: process
    type tag_arr is array(0 to 3) of integer;
    variable model, nxt : tag_arr := (others => 0);   -- 0 = bubble
    variable next_tag : integer := 1;
    variable errors   : integer := 0;
    variable checks   : integer := 0;

    function to_slv(t : integer) return std_logic_vector is
    begin return std_logic_vector(to_unsigned(t, 32)); end function;
    function inst_of(t : integer) return std_logic_vector is
    begin return std_logic_vector(to_unsigned(t * 128 + 16#33#, 32)); end function; -- R-type pattern, never the NOP

    procedure check(name : string; got : std_logic_vector; exp : integer;
                    vgot : std_logic; stage : string) is
      variable expv : std_logic;
    begin
      checks := checks + 1;
      if exp = 0 then expv := '0'; else expv := '1'; end if;
      if unsigned(got) /= to_unsigned(exp, 32) or vgot /= expv then
        errors := errors + 1;
        report "MISMATCH cycle " & integer'image(cycle) & " " & stage & ": got tag " &
               integer'image(to_integer(unsigned(got))) & " valid " & std_logic'image(vgot) &
               ", expected tag " & integer'image(exp) severity error;
      end if;
    end procedure;

    -- drive inputs for one cycle, clock it, update model, compare all stages
    procedure tick(st, fl : std_logic_vector(0 to 3); phase : string) is
    begin
      test_phase <= (others => ' ');
      test_phase(1 to phase'length) <= phase;
      stall <= st; flush <= fl;
      f_pc   <= to_slv(next_tag);
      f_pc4  <= to_slv(next_tag + 4);
      f_inst <= inst_of(next_tag);
      wait until rising_edge(clk);
      -- golden model (flush has priority over stall, like the RTL)
      if fl(0) = '1' then nxt(0) := 0; elsif st(0) = '1' then nxt(0) := model(0); else nxt(0) := next_tag; end if;
      for i in 1 to 3 loop
        if fl(i) = '1' then nxt(i) := 0; elsif st(i) = '1' then nxt(i) := model(i); else nxt(i) := model(i-1); end if;
      end loop;
      model := nxt;
      if st(0) = '0' then next_tag := next_tag + 1; end if;  -- IF/ID stalled -> same value re-offered
      wait for 1 ns;
      cycle <= cycle + 1;
      check("IF/ID",  d_pc,  model(0), d_valid,     "IF/ID ");
      check("ID/EX",  e_pc,  model(1), e_reg_write, "ID/EX ");
      check("EX/MEM", m_alu, model(2), m_reg_write, "EX/MEM");
      check("MEM/WB", w_alu, model(3), w_reg_write, "MEM/WB");
      wait until falling_edge(clk);
    end procedure;

    constant NONE : std_logic_vector(0 to 3) := "0000";
  begin
    -- Reset clears all four registers
    rst <= '1';
    wait for 2 * cCLK_PER;
    wait until falling_edge(clk);
    rst <= '0';

    -- 1) Insert a new value every cycle; value entering IF/ID appears at
    --    MEM/WB four cycles later.
    for i in 1 to 8 loop
      tick(NONE, NONE, "1 new value every cycle");
    end loop;
    -- Explicit 4-cycle latency demonstration
    report "Latency check: tag " & integer'image(to_integer(unsigned(w_alu))) &
           " is now at the MEM/WB output. It was presented to IF/ID 4 clock edges ago" &
           " (IF/ID -> ID/EX -> EX/MEM -> MEM/WB); IF/ID now holds tag " &
           integer'image(to_integer(unsigned(d_pc)));
    assert to_integer(unsigned(d_pc)) - to_integer(unsigned(w_alu)) = 3
      report "4-cycle latency check failed" severity error;

    -- 2) Stall each register individually (one cycle each, then run 2 cycles)
    tick("1000", NONE, "2 stall IF/ID");      tick(NONE, NONE, "2 run"); tick(NONE, NONE, "2 run");
    tick("0100", NONE, "2 stall ID/EX");      tick(NONE, NONE, "2 run"); tick(NONE, NONE, "2 run");
    tick("0010", NONE, "2 stall EX/MEM");     tick(NONE, NONE, "2 run"); tick(NONE, NONE, "2 run");
    tick("0001", NONE, "2 stall MEM/WB");     tick(NONE, NONE, "2 run"); tick(NONE, NONE, "2 run");
    -- multi-cycle stall (IF/ID held 3 cycles)
    tick("1000", NONE, "2 stall IF/ID x3"); tick("1000", NONE, "2 stall IF/ID x3"); tick("1000", NONE, "2 stall IF/ID x3");
    for i in 1 to 4 loop tick(NONE, NONE, "2 run"); end loop;

    -- 3) Flush each register individually (bubble travels down the pipe)
    tick(NONE, "1000", "3 flush IF/ID");      for i in 1 to 4 loop tick(NONE, NONE, "3 run"); end loop;
    tick(NONE, "0100", "3 flush ID/EX");      for i in 1 to 4 loop tick(NONE, NONE, "3 run"); end loop;
    tick(NONE, "0010", "3 flush EX/MEM");     for i in 1 to 4 loop tick(NONE, NONE, "3 run"); end loop;
    tick(NONE, "0001", "3 flush MEM/WB");     for i in 1 to 4 loop tick(NONE, NONE, "3 run"); end loop;

    -- 4) Combinations used by the hazard unit
    tick("1000", "0100", "4 load-use stall+bubble"); for i in 1 to 4 loop tick(NONE, NONE, "4 run"); end loop;
    tick(NONE, "1100", "4 branch flush IF/ID,ID/EX"); for i in 1 to 4 loop tick(NONE, NONE, "4 run"); end loop;
    tick("1111", "1111", "4 flush beats stall");     for i in 1 to 4 loop tick(NONE, NONE, "4 run"); end loop;

    -- 5) Asynchronous reset in the middle clears everything
    rst <= '1'; wait for 1 ns;
    assert unsigned(d_pc) = 0 and d_inst = NOP and e_reg_write = '0' and m_reg_write = '0' and w_reg_write = '0'
      report "Reset did not clear the pipeline registers" severity error;
    if not (unsigned(d_pc) = 0 and d_inst = NOP and e_reg_write = '0' and m_reg_write = '0' and w_reg_write = '0') then
      errors := errors + 1;
    end if;
    wait until falling_edge(clk); rst <= '0';

    if errors = 0 then
      report "tb_pipeline_regs: PASS (" & integer'image(checks) & " stage checks)" severity note;
    else
      report "tb_pipeline_regs: FAIL, " & integer'image(errors) & " errors" severity error;
    end if;
    std.env.stop;
    wait;
  end process;
end behavior;
