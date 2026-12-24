
`timescale 1ns/1ps

module uart_core #(
    parameter integer CLOCK_FREQ = 50000000,
    parameter integer BAUD_RATE  = 9600,
    parameter integer PARITY_MODE = 0
)(
    input wire clk,
    input wire reset,

    // Transmitter interface
    input wire tx_start,
    input wire [7:0] tx_data,
    output wire tx_serial,
    output wire tx_busy,
    output wire tx_done,

    // Receiver interface
    input wire rx_serial,
    output wire [7:0] rx_data,
    output wire rx_valid,
    output wire rx_busy,
    output wire framing_error,
    output wire parity_error
);

    // Internal baud tick
    wire baud_tick;

    // Baud generator
    baud_generator #(
        .CLOCK_FREQ(CLOCK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) baud_gen (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick)
    );

    // UART transmitter
    uart_tx #(
        .PARITY_MODE(PARITY_MODE)
    ) transmitter (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // UART receiver
    uart_rx #(
        .CLOCK_FREQ(CLOCK_FREQ),
        .BAUD_RATE(BAUD_RATE),
        .PARITY_MODE(PARITY_MODE)
    ) receiver (
        .clk(clk),
        .reset(reset),
        .rx_serial(rx_serial),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_busy(rx_busy),
        .framing_error(framing_error),
        .parity_error(parity_error)
    );

endmodule
