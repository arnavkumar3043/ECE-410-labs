-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : single_cycle_riscv.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : Top-level RISC-V CPU combining single-cycle datapath and control logic.
--                Executes basic load, store, and arithmetic instructions.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY single_cycle_riscv IS
    PORT (
        clock    : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        out_data : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- 32-bit result bus exposed for observation; its value depends on the instruction.
    );
END ENTITY;

-- STD_LOGIC is one control/status bit; STD_LOGIC_VECTOR is a group of bits (a bus).
-- [4:0] holds a register number 0..31; [31:0] holds a data value or byte address.
-- A VHDL SIGNAL connects blocks; storage comes from clocked logic, not the SIGNAL keyword.
ARCHITECTURE Structural OF single_cycle_riscv IS

    SIGNAL zero_flag            : STD_LOGIC := '0'; -- 1 when the ALU result is zero; after SUB this means the operands were equal.
    SIGNAL data_memory_write_en : STD_LOGIC; -- 1 permits SW to store rs2 data in RAM on the rising edge; 0 leaves RAM unchanged.
    SIGNAL register_write_en    : STD_LOGIC; -- 1 writes the selected result into rd on the rising edge; x0 ignores writes.
    SIGNAL alu_operand2_sel     : STD_LOGIC; -- ALU second-input choice: 0=rs2 value, 1=extended immediate.
    SIGNAL writeback_mux_sel    : STD_LOGIC; -- Value sent back to rd: 0=ALU result, 1=memory read value.
    SIGNAL output_bus_en        : STD_LOGIC; -- 1 exposes the result bus at out_data; 0 drives high impedance (Z).
    SIGNAL pc_src               : STD_LOGIC; -- Next instruction choice: 0=PC+4, 1=PC+branch offset (taken BEQ).

    SIGNAL instr_opcode         : STD_LOGIC_VECTOR(6 DOWNTO 0); -- Instruction bits [6:0]: identifies load, store, arithmetic or branch.
    SIGNAL instr_funct3         : STD_LOGIC_VECTOR(2 DOWNTO 0); -- Instruction bits [14:12]: selects an operation within the opcode family.
    SIGNAL instr_funct7_bit5    : STD_LOGIC; -- Instruction bit 30; the Part 1 ADD decoder requires 0.
    SIGNAL extend_ctrl          : STD_LOGIC_VECTOR(2 DOWNTO 0); -- Immediate format selector: 010=I, 011=U, 100=S, 101=B, 110=J.
    SIGNAL alu_op_select        : STD_LOGIC_VECTOR(2 DOWNTO 0); -- ALU operation code: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.

BEGIN

    -- Datapath moves/calculates values; the controller decides which paths can write.
    datapath : ENTITY work.lw_sw_datapath(structural)
        PORT MAP (
            clock                => clock,
            data_memory_write_en => data_memory_write_en,
            register_write_en    => register_write_en,
            alu_operand2_sel     => alu_operand2_sel,
            writeback_mux_sel    => writeback_mux_sel,
            output_bus_en        => output_bus_en,
            alu_op_select        => alu_op_select,
            instr_opcode         => instr_opcode,
            instr_funct3         => instr_funct3,
            instr_funct7_bit5    => instr_funct7_bit5,
            extend_ctrl          => extend_ctrl,
            zero_flag            => zero_flag,
            out_data             => out_data,
            pc_src               => pc_src
        );

    -- Opcode/funct fields identify the instruction; zero_flag feeds the BEQ decision.
    control_unit : ENTITY work.controller(Behavioral)
        PORT MAP (
            instr_opcode         => instr_opcode,
            instr_funct3         => instr_funct3,
            instr_funct7_bit5    => instr_funct7_bit5,
            zero_flag            => zero_flag,
            alu_operand2_sel     => alu_operand2_sel,
            writeback_mux_sel    => writeback_mux_sel,
            data_memory_write_en => data_memory_write_en,
            register_write_en    => register_write_en,
            output_bus_en        => output_bus_en,
            extend_ctrl          => extend_ctrl,
            alu_op_select        => alu_op_select,
            pc_src               => pc_src
        );

END Structural;
