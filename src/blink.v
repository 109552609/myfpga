`timescale 1ns/1ps

// LED blinker: divides the board clock down to a visible toggle rate.
// LED 闪烁器：把板载时钟分频到肉眼可见的翻转频率。
module blink #(
    // Board clock frequency in Hz.
    // 板载时钟频率，单位 Hz。
    parameter integer CLK_HZ   = 12_000_000,
    // Desired blink frequency in Hz.
    // 期望的闪烁频率，单位 Hz。
    parameter integer BLINK_HZ = 1
) (
    input  wire clk,    // Clock. 时钟。
    input  wire rst_n,  // Reset, active low. 复位信号，低电平有效。
    output reg  led     // LED output. LED 输出。
);

    // Toggle every HALF clock cycles, so a full on/off period is 2*HALF.
    // 每 HALF 个时钟翻转一次，因此完整的亮灭周期是 2*HALF 个时钟。
    localparam integer HALF = CLK_HZ / (2 * BLINK_HZ);

    // Clock divider counter. 分频计数器。
    reg [31:0] cnt;

    always @(posedge clk) begin
        if (!rst_n) begin
            cnt <= 32'd0;       // Clear the counter. 计数器清零。
            led <= 1'b0;        // LED off. 复位时 LED 熄灭。
        end else if (cnt >= HALF - 1) begin
            cnt <= 32'd0;       // Half period elapsed, restart. 计满半周期，重新开始。
            led <= ~led;        // Toggle the LED. 翻转 LED。
        end else begin
            cnt <= cnt + 32'd1; // Keep counting. 继续计数。
        end
    end

endmodule
