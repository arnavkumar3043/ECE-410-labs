-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : multi_cycle_riscv.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : Top-level RISC-V CPU combining multi-cycle datapath and control logic.
--                Executes basic load, store, and arithmetic instructions.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY multi_cycle_riscv IS
    PORT (
        clock  : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        reset  : IN STD_LOGIC; -- 1 restarts the PC/FSM immediately; RAM and general registers are retained.
        result : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- Selected result bus in HALTED; Z while executing.
    );
END ENTITY;

-- STD_LOGIC is one control/status bit; STD_LOGIC_VECTOR is a group of bits (a bus).
-- [4:0] holds a register number 0..31; [31:0] holds a data value or byte address.
-- A VHDL SIGNAL connects blocks; storage comes from clocked logic, not the SIGNAL keyword.
ARCHITECTURE structural OF multi_cycle_riscv IS
    SIGNAL zero_flag   : STD_LOGIC := '0'; -- 1 when the ALU result is zero; after SUB this means the operands were equal.
    SIGNAL adr_src     : STD_LOGIC; -- Shared-memory address choice: 0=PC for fetch, 1=result bus for LW/SW.
    SIGNAL pc_write    : STD_LOGIC; -- 1 lets PC take the result bus on the next rising edge; 0 holds PC.
    SIGNAL ir_write    : STD_LOGIC; -- 1 saves a new instruction and its original PC on the rising edge; 0 holds both.
    SIGNAL mem_write   : STD_LOGIC; -- 1 stores saved rs2 data at the selected RAM address on the rising edge.
    SIGNAL reg_write   : STD_LOGIC; -- 1 writes the result bus into the instruction's rd register on the rising edge.
    SIGNAL funct7_bit5 : STD_LOGIC; -- Instruction bit 30: distinguishes ADD (0) from SUB (1) for funct3=000.
    SIGNAL output_en   : STD_LOGIC; -- 1 passes the input/result bus to the output; 0 disconnects it with Z.
    SIGNAL result_src  : STD_LOGIC_VECTOR(1 DOWNTO 0); -- Result-bus choice: 00=saved ALU value, 01=live ALU output, 10=saved memory data.
    SIGNAL alu_src_a   : STD_LOGIC_VECTOR(1 DOWNTO 0); -- ALU first-input choice: 00=saved instruction PC, 01=current PC, 10=saved rs1.
    SIGNAL alu_src_b   : STD_LOGIC_VECTOR(1 DOWNTO 0); -- ALU second-input choice: 00=saved rs2, 01=extended immediate, 10=constant 4.
    SIGNAL funct3      : STD_LOGIC_VECTOR(2 DOWNTO 0); -- Instruction bits [14:12]: operation detail (000=ADD/SUB/ADDI/BEQ, 111=AND here).
    SIGNAL imm_sel     : STD_LOGIC_VECTOR(2 DOWNTO 0); -- Immediate-format code: 010=I (LW/ADDI), 100=S (SW), 101=B (BEQ).
    SIGNAL alu_ctrl    : STD_LOGIC_VECTOR(2 DOWNTO 0); -- ALU function selector: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.
    SIGNAL op_code     : STD_LOGIC_VECTOR(6 DOWNTO 0); -- Instruction bits [6:0]: identifies which instruction family to execute.

BEGIN

    -- Parts 2 and 3 share this CPU; each project selects its own program memory.
    -- result stays Z until HALTED; inspect datapath.result_mux_o for execution values.
    datapath : ENTITY work.multi_cycle_datapath(structural)
        PORT MAP(
            clock       => clock,
            reset       => reset,
            adr_src     => adr_src,
            pc_write    => pc_write,
            ir_write    => ir_write,
            mem_write   => mem_write,
            reg_write   => reg_write,
            output_en   => output_en,
            result_src  => result_src,
            imm_sel     => imm_sel,
            alu_src_a   => alu_src_a,
            alu_src_b   => alu_src_b,
            alu_ctrl    => alu_ctrl,
            op_code     => op_code,
            funct3      => funct3,
            funct7_bit5 => funct7_bit5,
            zero_flag   => zero_flag,
            dp_out      => result

        );

    -- The FSM spreads one instruction over several clocks and controls every write enable.
    control_unit : ENTITY work.multi_cycle_controller(behavioral)
        PORT MAP(
            clock       => clock,
            reset       => reset,
            op_code     => op_code,
            funct3      => funct3,
            funct7_bit5 => funct7_bit5,
            zero_flag   => zero_flag,
            output_en   => output_en,
            adr_src     => adr_src,
            pc_write    => pc_write,
            ir_write    => ir_write,
            mem_write   => mem_write,
            reg_write   => reg_write,
            result_src  => result_src,
            imm_sel     => imm_sel,
            alu_src_a   => alu_src_a,
            alu_src_b   => alu_src_b,
            alu_ctrl    => alu_ctrl
        );
END structural;
