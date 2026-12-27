# Lab 2: Clock and Pseudo-Random Number Generation

This project implements a 32-bit pseudo-random number generator (PRNG) and supporting digital hardware for a Zybo Z7-based system. The design combines generator state machines, clock control, byte multiplexing, and hexadecimal seven-segment display logic using VHDL.

## System Architecture

```text
Board clock (125 MHz)
  -> manual_clock / clock_divider (optional 20 Hz stepping)
  -> Tausworthe generators
  -> XOR of three 32-bit generator states
  -> byte mux
  -> seven-segment display controller
```

The byte counter controls display rotation while the display controller sends one byte at a time and alternates the active digit-nibble selection.

## Files

| File | Role |
|---|---|
| [`tausworthe.vhdl`](tausworthe.vhdl) | Parameterized 32-bit Tausworthe-style generator. It shifts and XORs the current state, applies the generic mask `C`, and loads `SEED` on reset. |
| [`taus88.vhdl`](taus88.vhdl) | Instantiates three differently configured `tausworthe` units and combines their states with XOR. This is the combined 32-bit Taus88 output. |
| [`taus88_top.vhdl`](taus88_top.vhdl) | Structural top-level module for board integration. It connects the PRNG-style data path, manual clock, byte counter, byte mux, and display driver. |
| [`clock_divider.vhdl`](clock_divider.vhdl) | Generic clock divider controlled by `freq_in` and `freq_out`. It toggles `clock_div` after the calculated number of input clock cycles. |
| [`manual_clock.vhdl`](manual_clock.vhdl) | Produces a debounced/slow manual clock concept using a 20 Hz divided clock and a button level. The output is asserted while the button is high on a divided-clock edge. |
| [`byte_counter.vhdl`](byte_counter.vhdl) | Starts on `start`, remains busy for four display intervals, and cycles a two-bit byte index from 0 through 3. |
| [`lab2_mux.vhdl`](lab2_mux.vhdl) | 32-bit-to-byte 4:1 multiplexer. Select 0 returns bits 31:24, 1 returns 23:16, 2 returns 15:8, and 3 returns 7:0. |
| [`display_controller.vhdl`](display_controller.vhdl) | Refreshes two hexadecimal nibbles and converts them to active-low-style seven-segment patterns on `segments`. It also produces `display_select`. |
| [`taus88_constr.xdc`](taus88_constr.xdc) | Zybo Z7 pin constraints for the 125 MHz system clock, start/button inputs, LEDs, busy signal, display select, and segment outputs. |

## Implementation Detail

The Tausworthe module models a 32-bit state register and computes its next state using parameterized shifts, XOR operations, and a mask:

```vhdl
SHIFT_RIGHT(SHIFT_LEFT(state_reg, S1) XOR state_reg, S2)
    XOR SHIFT_LEFT(state_reg AND C, S3)
```

- `clk` advances the state on a rising edge.
- `reset` is asynchronous and reloads the generic `SEED`.
- `q` exposes the current state.
- `S1`, `S2`, `S3`, `C`, and `SEED` are configured independently for each instance.

`taus88.vhdl` combines three differently seeded and configured generators through `q1 XOR q2 XOR q3`. The state is advanced synchronously, while reset loads the generic seed asynchronously.

The manual clock divides the board clock to 20 Hz and samples the button state on divided-clock edges. The byte counter sequences four display phases. The 32-bit mux routes the appropriate byte to the display controller, which refreshes hexadecimal nibbles and drives the board output.

