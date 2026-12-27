-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : alu.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : 32-bit ALU performing AND, OR, XOR, ADD, and SUB
--                3-bit control signal (alu_ctrl).
--                'zero_flag' = '1' when result = 0.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY alu IS
    PORT (
        src_a     : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit value used as the ALU first operand, not a register number.
        src_b     : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit value used as the ALU second operand, not a mux select.
        alu_ctrl  : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- ALU function selector: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.
        result    : OUT STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit arithmetic/logic answer; zero_flag tests this value.
        zero_flag : OUT STD_LOGIC -- 1 when the ALU result is zero; after SUB this means the operands were equal.
    );
END ENTITY;

ARCHITECTURE Behavioral OF alu IS
    SIGNAL alu_out : STD_LOGIC_VECTOR(31 DOWNTO 0) := (OTHERS => '0'); -- Combinational operation result used both for result output and the zero test.
BEGIN
    result    <= alu_out;

    -- BEQ selects SUB: equal operands give zero, which the controller uses to branch.
    zero_flag <= '1' WHEN alu_out = x"00000000" ELSE '0';

    -- Combinational ALU: no clock or storage. AND masks bits; ADD/SUB use 32-bit wraparound.
    -- Two's-complement negative values use the same ADD/SUB hardware; no overflow trap.
    WITH alu_ctrl SELECT
        alu_out <=
        src_a AND src_b                                     WHEN "001",
        src_a OR src_b                                      WHEN "010",
        src_a XOR src_b                                     WHEN "011",
        STD_LOGIC_VECTOR(UNSIGNED(src_a) + UNSIGNED(src_b)) WHEN "100",
        STD_LOGIC_VECTOR(UNSIGNED(src_a) - UNSIGNED(src_b)) WHEN "101",
        (OTHERS => '0') WHEN OTHERS;

END Behavioral;
