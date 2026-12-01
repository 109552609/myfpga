`timescale 1ns/1ps

module blink_tb;

    localparam integer CLK_HZ   = 16;
    localparam integer BLINK_HZ = 4;
    localparam integer HALF     = CLK_HZ / (2 * BLINK_HZ);
    localparam integer CYCLES   = 40;

    reg  clk   = 1'b0;
    reg  rst_n = 1'b0;
    wire led;

    blink #(
        .CLK_HZ  (CLK_HZ),
        .BLINK_HZ(BLINK_HZ)
    ) dut (
        .clk  (clk),
        .rst_n(rst_n),
        .led  (led)
    );

    always #5 clk = ~clk;

    integer toggles  = 0;
    reg     led_prev = 1'b0;
    integer errors   = 0;

    always @(negedge clk) begin
        if (rst_n && led !== led_prev) begin
            toggles = toggles + 1;
            $display("[%0t] led -> %b", $time, led);
        end
        led_prev = led;
    end

    initial begin
        $dumpfile("build/blink.vcd");
        $dumpvars(0, blink_tb);

        repeat (3) @(posedge clk);
        rst_n = 1'b1;

        repeat (CYCLES) @(posedge clk);

        if (led === 1'bx) begin
            $display("FAIL: led is X");
            errors = errors + 1;
        end
        if (toggles !== CYCLES / HALF) begin
            $display("FAIL: expected %0d toggles, got %0d", CYCLES / HALF, toggles);
            errors = errors + 1;
        end
        if (errors == 0)
            $display("PASS: %0d toggles in %0d clocks (half period %0d clocks)",
                     toggles, CYCLES, HALF);
        $finish;
    end

endmodule
