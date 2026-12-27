-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Reconstruct and sign-extend the immediate field.
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY extend_unit IS
 PORT (instr : IN std_logic_vector(31 DOWNTO 7); -- Instruction bits [31:7] containing the immediate pieces, not the full instruction.
       imm_sel : IN std_logic_vector(2 DOWNTO 0); -- Immediate format: 010=I, 011=U, 100=S, 101=B, 110=J.
       imm_ext : OUT std_logic_vector(31 DOWNTO 0)); -- 32-bit reconstructed immediate: a constant/byte offset, not data read from a register.
END;

ARCHITECTURE behavioral OF extend_unit IS
 CONSTANT I_TYPE : std_logic_vector(2 DOWNTO 0) := "010";
 CONSTANT U_TYPE : std_logic_vector(2 DOWNTO 0) := "011";
 CONSTANT S_TYPE : std_logic_vector(2 DOWNTO 0) := "100";
 CONSTANT B_TYPE : std_logic_vector(2 DOWNTO 0) := "101";
 CONSTANT J_TYPE : std_logic_vector(2 DOWNTO 0) := "110";
BEGIN
 PROCESS(instr, imm_sel)
 BEGIN
  CASE imm_sel IS
   -- LW/ADDI: contiguous 12-bit immediate; repeat the sign bit to preserve negatives.
   WHEN I_TYPE => imm_ext <= (31 DOWNTO 12 => instr(31)) & instr(31 DOWNTO 20);
   -- U/J formats are supported here, but these CPU controllers do not execute U/J instructions.
   WHEN U_TYPE => imm_ext <= instr(31 DOWNTO 12) & x"000";
   -- SW splits its offset around the register fields; join the pieces before sign extension.
   WHEN S_TYPE => imm_ext <= (31 DOWNTO 12 => instr(31)) & instr(31 DOWNTO 25) & instr(11 DOWNTO 7);
   -- BEQ shuffles offset bits; append the implicit low zero to obtain a byte offset.
   WHEN B_TYPE => imm_ext <= (31 DOWNTO 13 => instr(31)) & instr(31) & instr(7) &
                            instr(30 DOWNTO 25) & instr(11 DOWNTO 8) & '0';
   WHEN J_TYPE => imm_ext <= (31 DOWNTO 21 => instr(31)) & instr(31) & instr(19 DOWNTO 12) &
                            instr(20) & instr(30 DOWNTO 21) & '0';
   WHEN OTHERS => imm_ext <= (OTHERS=>'0');
  END CASE;
 END PROCESS;
END;
