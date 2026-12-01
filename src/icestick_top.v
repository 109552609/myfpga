`timescale 1ns/1ps

// Board wrapper for the iCEstick (iCE40-HX1K-TQ144).
// The iCEstick has no reset button, so rst_n is tied high: iCE40 registers
// power up at 0, which leaves the counter and LED in a valid initial state.
module icestick_top (
    input  wire clk,   // 12 MHz
    output wire led
);

    blink #(
        .CLK_HZ  (12_000_000),
        .BLINK_HZ(1)
    ) u_blink (
        .clk  (clk),
        .rst_n(1'b1),
        .led  (led)
    );

endmodule
