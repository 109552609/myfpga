`timescale 1ns/1ps

// LED blinker: divides the board clock down to a visible toggle rate.
module blink #(
    parameter integer CLK_HZ   = 12_000_000,
    parameter integer BLINK_HZ = 1
) (
    input  wire clk,
    input  wire rst_n,
    output reg  led
);

    localparam integer HALF = CLK_HZ / (2 * BLINK_HZ);

    reg [31:0] cnt;

    always @(posedge clk) begin
        if (!rst_n) begin
            cnt <= 32'd0;
            led <= 1'b0;
        end else if (cnt >= HALF - 1) begin
            cnt <= 32'd0;
            led <= ~led;
        end else begin
            cnt <= cnt + 32'd1;
        end
    end

endmodule
