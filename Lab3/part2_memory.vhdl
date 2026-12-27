-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Based on the supplied memory template by Antonio Alejandro Andara Lara.
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY combined_mem IS
 PORT (clock : IN std_logic; write_en : IN std_logic; -- clock: Timing input; rising edges commit enabled writes. write_en: 1 permits a write on the rising edge; 0 preserves the stored value.
        address, write_data : IN std_logic_vector(31 DOWNTO 0); -- address: 32-bit byte address, not a word index; word accesses must be multiples of four. write_data: 32-bit input value to save when writing is enabled.
        data : OUT std_logic_vector(31 DOWNTO 0)); -- 32-bit value read out of this block.
END;

ARCHITECTURE rtl OF combined_mem IS
 -- 1 KiB of byte-addressed memory; each 32-bit word occupies four consecutive bytes.
 TYPE memory_data IS ARRAY(0 TO 1023) OF std_logic_vector(7 DOWNTO 0);
 SIGNAL RAM : memory_data := ( -- Stored bytes holding data (and instructions in the combined memories); SW updates four bytes.
 -- This project compiles this combined_mem instead of part3_memory.vhdl.
 -- Program checks ADDI/ADD/SUB/AND, memory, both BEQ outcomes, then HALT.
-- BEGIN PROGRAM IMAGE
  0 => x"93", 1 => x"00", 2 => x"70", 3 => x"00", -- addi x1, x0, 7
  4 => x"13", 5 => x"01", 6 => x"30", 7 => x"00", -- addi x2, x0, 3
  8 => x"B3", 9 => x"81", 10 => x"20", 11 => x"00", -- add x3, x1, x2
  12 => x"33", 13 => x"82", 14 => x"20", 15 => x"40", -- sub x4, x1, x2
  16 => x"B3", 17 => x"F2", 18 => x"20", 19 => x"00", -- and x5, x1, x2
  20 => x"23", 21 => x"20", 22 => x"30", 23 => x"10", -- sw x3, 256(x0)
  24 => x"03", 25 => x"25", 26 => x"00", 27 => x"10", -- lw x10, 256(x0)
  28 => x"63", 29 => x"04", 30 => x"35", 31 => x"00", -- beq x10, x3, 8
  32 => x"23", 33 => x"22", 34 => x"10", 35 => x"10", -- sw x1, 260(x0)
  36 => x"63", 37 => x"84", 38 => x"20", 39 => x"00", -- beq x1, x2, 8
  40 => x"23", 41 => x"22", 42 => x"40", 43 => x"10", -- sw x4, 260(x0)
  44 => x"0B", 45 => x"00", 46 => x"00", 47 => x"00", -- halt
  48 => x"23", 49 => x"20", 50 => x"10", 51 => x"10", -- sw x1, 256(x0)
  OTHERS => (OTHERS=>'0')
-- END PROGRAM IMAGE
 );
 SIGNAL addr_int : integer := 0; -- Byte-array index of the selected 32-bit word.
BEGIN
 -- Use the word-address bits of the 1 KiB memory; the low two byte-offset bits are unused.
 -- This keeps reads within the array even while the ALU is doing non-memory arithmetic.
 addr_int <= to_integer(unsigned(address(9 DOWNTO 2))) * 4;
 -- Only a rising edge with write_en=1 stores a word; split it into little-endian bytes.
 PROCESS(clock)
 BEGIN
  IF rising_edge(clock) AND write_en='1' THEN
    RAM(addr_int)   <= write_data(7 DOWNTO 0);
    RAM(addr_int+1) <= write_data(15 DOWNTO 8);
    RAM(addr_int+2) <= write_data(23 DOWNTO 16);
    RAM(addr_int+3) <= write_data(31 DOWNTO 24);
  END IF;
 END PROCESS;
 -- Asynchronous little-endian read: the lowest address holds the least significant byte.
 data <= RAM(addr_int+3) & RAM(addr_int+2) & RAM(addr_int+1) & RAM(addr_int);
END;
