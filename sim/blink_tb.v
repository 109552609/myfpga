`timescale 1ns/1ps

// Self-checking testbench for blink.
// blink 的自检测试平台：跑完会自己判断对错。
module blink_tb;

    // Shrink the parameters so a full toggle period fits in a few dozen cycles.
    // 缩小参数，让一个完整周期只需几十个时钟周期。
    localparam integer CLK_HZ   = 16;
    localparam integer BLINK_HZ = 4;
    // Half period in clocks: 16 / (2*4) = 2.
    // 半周期（以时钟周期计）：16 / (2*4) = 2。
    localparam integer HALF     = CLK_HZ / (2 * BLINK_HZ);
    // Number of clocks to observe.
    // 要观察的时钟周期数。
    localparam integer CYCLES   = 40;

    reg  clk   = 1'b0;
    reg  rst_n = 1'b0;
    wire led;

    // Device under test.
    // 待测设计（DUT）。
    blink #(
        .CLK_HZ  (CLK_HZ),
        .BLINK_HZ(BLINK_HZ)
    ) dut (
        .clk  (clk),
        .rst_n(rst_n),
        .led  (led)
    );

    // 10 ns clock period (5 ns half period).
    // 时钟周期 10 ns（半周期 5 ns）。
    always #5 clk = ~clk;

    integer toggles  = 0;      // Number of LED transitions. LED 翻转次数。
    reg     led_prev = 1'b0;
    integer errors   = 0;      // Failure counter. 失败计数。

    // Count LED transitions on the falling edge, only after reset is released.
    // 在时钟下降沿统计 LED 翻转，且只在复位释放之后统计。
    always @(negedge clk) begin
        if (rst_n && led !== led_prev) begin
            toggles = toggles + 1;
            $display("[%0t] led -> %b", $time, led);
        end
        led_prev = led;
    end

    initial begin
        $dumpfile("build/blink.vcd");   // Waveform output. 波形输出文件。
        $dumpvars(0, blink_tb);

        // Hold reset for 3 clocks, then release it.
        // 复位保持 3 个时钟，然后释放。
        repeat (3) @(posedge clk);
        rst_n = 1'b1;

        repeat (CYCLES) @(posedge clk);

        // Check 1: the LED must never be unknown.
        // 检查 1：LED 不能是未知态 x。
        if (led === 1'bx) begin
            $display("FAIL: led is X");
            errors = errors + 1;
        end
        // Check 2: the number of transitions must be exactly CYCLES/HALF.
        // 检查 2：翻转次数必须正好等于 CYCLES/HALF。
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
