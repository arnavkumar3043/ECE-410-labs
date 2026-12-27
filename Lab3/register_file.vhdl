-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : register_file.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : RISC-V register file with 32 registers (x0–x31), two read ports,
--                and one synchronous write port. x0 remains constant at zero.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY register_file IS
    PORT (
        clock    : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        rs1_addr : IN STD_LOGIC_VECTOR(4 DOWNTO 0); -- 5-bit number (0..31) of the first source register to read.
        rs2_addr : IN STD_LOGIC_VECTOR(4 DOWNTO 0); -- 5-bit number (0..31) of the second source register to read.
        rd_addr  : IN STD_LOGIC_VECTOR(4 DOWNTO 0); -- 5-bit number (0..31) of the destination register to write.
        rd_data  : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit value to write into the destination register.
        rs1_data : OUT STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit contents of the register selected by rs1_addr.
        rs2_data : OUT STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit contents of the register selected by rs2_addr; also used as SW data.
        rd_we    : IN STD_LOGIC -- 1 permits the rd_data write at the rising edge, unless rd_addr selects x0.
    );
END ENTITY;

ARCHITECTURE behavioral OF register_file IS

    TYPE register_array IS ARRAY (0 TO 31) OF STD_LOGIC_VECTOR(31 DOWNTO 0);
    SIGNAL reg_file : register_array := (OTHERS => (OTHERS => '0')); -- Stored contents of x0..x31, each 32 bits; x0 stays zero.

BEGIN
    -- Synchronous write
    PROCESS (clock) IS
    BEGIN
        IF rising_edge(clock) THEN
            -- Ignore writes to x0, so its initialized zero value never changes.
            IF rd_we = '1' AND rd_addr /= "00000" THEN
                reg_file(to_integer(unsigned(rd_addr))) <= rd_data;
            END IF;
        END IF;
    END PROCESS;

    -- Combinational reads
    rs1_data <= reg_file(to_integer(unsigned(rs1_addr)));
    rs2_data <= reg_file(to_integer(unsigned(rs2_addr)));

END behavioral;
