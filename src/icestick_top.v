`timescale 1ns/1ps

// Board wrapper for the iCEstick (iCE40-HX1K-TQ144).
// iCEstick（iCE40-HX1K-TQ144）的板级包装。
// The iCEstick has no reset button, so rst_n is tied high: iCE40 registers
// power up at 0, which leaves the counter and LED in a valid initial state.
// iCEstick 没有复位按键，所以把 rst_n 直接接高：iCE40 的寄存器上电为 0，
// 这使计数器和 LED 处于合法的初始状态。
module icestick_top (
    input  wire clk,   // 12 MHz board oscillator. 12 MHz 板载晶振。
    output wire led    // LED D1. LED D1。
);

    blink #(
        .CLK_HZ  (12_000_000),  // 12 MHz. 12 MHz。
        .BLINK_HZ(1)            // 1 Hz blink. 每秒闪烁 1 次。
    ) u_blink (
        .clk  (clk),
        .rst_n(1'b1),           // No reset button, tie high. 无复位按键，接高。
        .led  (led)
    );

endmodule
