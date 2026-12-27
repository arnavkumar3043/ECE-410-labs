-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Based on the supplied memory template by Antonio Alejandro Andara Lara.
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY instr_mem IS
 PORT (address : IN std_logic_vector(31 DOWNTO 0); -- 32-bit byte address, not a word index; word accesses must be multiples of four.
        data : OUT std_logic_vector(31 DOWNTO 0)); -- 32-bit value read out of this block.
END;

ARCHITECTURE rtl OF instr_mem IS
 -- 1 KiB of byte-addressed memory; each 32-bit word occupies four consecutive bytes.
 TYPE memory_data IS ARRAY(0 TO 1023) OF std_logic_vector(7 DOWNTO 0);
 CONSTANT ROM : memory_data := (
 -- Part 1 ROM: load 0/1/5, count to five, reload the stored answer, then self-loop.
-- BEGIN PROGRAM IMAGE
  0 => x"03", 1 => x"23", 2 => x"C0", 3 => x"10", -- lw x6, 268(x0)
  4 => x"83", 5 => x"23", 6 => x"00", 7 => x"10", -- lw x7, 256(x0)
  8 => x"03", 9 => x"24", 10 => x"40", 11 => x"10", -- lw x8, 260(x0)
  12 => x"33", 13 => x"03", 14 => x"73", 15 => x"00", -- add x6, x6, x7
  16 => x"23", 17 => x"24", 18 => x"60", 19 => x"10", -- sw x6, 264(x0)
  20 => x"63", 21 => x"04", 22 => x"83", 23 => x"00", -- beq x6, x8, 8
  24 => x"E3", 25 => x"0A", 26 => x"00", 27 => x"FE", -- beq x0, x0, -12
  28 => x"03", 29 => x"25", 30 => x"80", 31 => x"10", -- lw x10, 264(x0)
  32 => x"63", 33 => x"00", 34 => x"00", 35 => x"00", -- beq x0, x0, 0
  OTHERS => (OTHERS=>'0')
-- END PROGRAM IMAGE
 );
 SIGNAL addr_int : integer := 0; -- Byte-array index of the selected 32-bit word.
BEGIN
 -- Use the word-address bits of the 1 KiB memory; the low two byte-offset bits are unused.
 -- This keeps reads within the array even while the ALU is doing non-memory arithmetic.
 addr_int <= to_integer(unsigned(address(9 DOWNTO 2))) * 4;
 -- Asynchronous little-endian read: the lowest address holds the least significant byte.
 data <= ROM(addr_int+3) & ROM(addr_int+2) & ROM(addr_int+1) & ROM(addr_int);
END;
