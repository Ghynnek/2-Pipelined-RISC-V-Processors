-------------------------------------------------------------------------
-- fetch_logic_hw.vhd
-- Hardware-scheduled pipeline fetch logic.
-- Same datapath as the team's fetch_logic_sw (PC register built from
-- dffg/dffg_set, PC+4 and branch-target Adder_N), with two additions:
--   i_pc_we    : PC write enable (0 = stall the PC on a load-use hazard)
--   o_redirect : 1 when the instruction in EX changes the PC (taken branch,
--                jal, jalr). The hazard unit uses this to flush IF/ID, ID/EX.
-- Branches/jumps are resolved in EX, so branch_pc/imm/alu_result/funct3 and
-- the Branch/Jump/JumpReg controls all come from the ID/EX register.
-------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity fetch_logic_hw is
  port (
    clk, reset            : in  std_logic;
    i_pc_we               : in  std_logic;
    branch_pc             : in  std_logic_vector(31 downto 0);
    imm                   : in  std_logic_vector(31 downto 0);
    alu_result            : in  std_logic_vector(31 downto 0);
    zero                  : in  std_logic;
    funct3                : in  std_logic_vector(2 downto 0);
    Branch, Jump, JumpReg : in  std_logic;
    pc                    : out std_logic_vector(31 downto 0);
    pc_plus4              : out std_logic_vector(31 downto 0);
    o_redirect            : out std_logic
  );
end entity;

architecture rtl of fetch_logic_hw is
  signal pc_reg, pc4, target, jalr_t, next_pc : std_logic_vector(31 downto 0);
  signal cond, taken : std_logic;
  signal pcsrc : std_logic_vector(1 downto 0);
  signal s_Cout4, s_CoutImm : std_logic;

  component Adder_N
    generic(N : integer := 32);
    port(i_A    : in  std_logic_vector(N-1 downto 0);
         i_B    : in  std_logic_vector(N-1 downto 0);
         i_Cin  : in  std_logic;
         o_S    : out std_logic_vector(N-1 downto 0);
         o_Cout : out std_logic);
  end component;

  component dffg
    port(i_CLK : in std_logic; i_RST : in std_logic; i_WE : in std_logic;
         i_D   : in std_logic; o_Q   : out std_logic);
  end component;

  component dffg_set
    port(i_CLK : in std_logic; i_RST : in std_logic; i_WE : in std_logic;
         i_D   : in std_logic; o_Q   : out std_logic);
  end component;
begin
  PCADD4: Adder_N generic map(N => 32)
    port map(i_A => pc_reg, i_B => x"00000004", i_Cin => '0', o_S => pc4, o_Cout => s_Cout4);

  -- Branch / jal target = PC of the instruction in EX + its immediate
  PCADDIMM: Adder_N generic map(N => 32)
    port map(i_A => branch_pc, i_B => imm, i_Cin => '0', o_S => target, o_Cout => s_CoutImm);

  jalr_t <= alu_result(31 downto 1) & '0';

  -- beq/bne use zero (sub); blt/bge/bltu/bgeu use slt/sltu result bit 0
  cond  <= alu_result(0) when funct3(2) = '1' else zero;
  taken <= Branch and (funct3(0) xor cond);

  pcsrc <= "10" when JumpReg = '1' else
           "01" when (Jump = '1' or taken = '1') else
           "00";

  o_redirect <= pcsrc(1) or pcsrc(0);

  with pcsrc select
    next_pc <= pc4    when "00",
               target when "01",
               jalr_t when others;

  -- PC register: reset value 0x00400000 (bit 22 uses the set flip-flop).
  -- A redirect always wins over a stall so a taken branch is never lost.
  G_PC: for i in 0 to 31 generate
    G_CLR: if i /= 22 generate
      PC_FF: dffg port map(i_CLK => clk, i_RST => reset,
                           i_WE => i_pc_we, i_D => next_pc(i), o_Q => pc_reg(i));
    end generate G_CLR;
    G_SET: if i = 22 generate
      PC_FF_SET: dffg_set port map(i_CLK => clk, i_RST => reset,
                                   i_WE => i_pc_we, i_D => next_pc(i), o_Q => pc_reg(i));
    end generate G_SET;
  end generate G_PC;

  pc <= pc_reg;
  pc_plus4 <= pc4;
end architecture;
