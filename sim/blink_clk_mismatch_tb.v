`timescale 1ns/1ps

// 复现"时钟参数写错"这一类 bug。
// Reproduce the classic "wrong clock parameter" bug.
//
// 设计里写的是 CLK_HZ = 12_000_000，但板子上的真实时钟是 50 MHz。
// 参数是设计者对环境的一个"声明"，仿真里改环境（时钟周期）就能复现它写错时的后果。
// The design *believes* CLK_HZ; the testbench drives the *real* board clock.
// Nothing inside the DUT knows the difference — that is the whole point.
module blink_clk_mismatch_tb;

    // ---- 两个开关 --------------------------------------------------------
    // SCALE: 1 = 真实频率（12 MHz / 50 MHz，要跑 1200 万个时钟，慢）
    //        1000 = 等比缩小 1000 倍，频率比例完全不变，跑得飞快
    parameter integer SCALE = 1000;

    // SWAP: 0 = 写 12 MHz、板子是 50 MHz（闪得太快）
    //       1 = 写 50 MHz、板子是 12 MHz（闪得太慢）
    parameter integer SWAP = 0;

    // ---- 设计的假设 vs 板子的现实 ----------------------------------------
    localparam integer BELIEVED_HZ = (SWAP ? 50_000_000 : 12_000_000) / SCALE;
    localparam integer ACTUAL_HZ   = (SWAP ? 12_000_000 : 50_000_000) / SCALE;
    localparam integer BLINK_HZ    = 1;

    // 真实时钟周期（ns）。50 MHz -> 20 ns，12 MHz -> 83.333 ns。
    localparam real ACTUAL_PERIOD_NS = 1.0e9 / ACTUAL_HZ;

    reg  clk   = 1'b0;
    reg  rst_n = 1'b0;
    wire led;

    // 设计以为自己跑在 BELIEVED_HZ —— 这就是要复现的那个错误参数。
    blink #(
        .CLK_HZ  (BELIEVED_HZ),
        .BLINK_HZ(BLINK_HZ)
    ) dut (
        .clk  (clk),
        .rst_n(rst_n),
        .led  (led)
    );

    always #(ACTUAL_PERIOD_NS / 2.0) clk = ~clk;

    // 复位：iCE40 上电寄存器为 0，仿真里必须显式复位，否则计数器从 x 开始。
    initial begin
        repeat (4) @(posedge clk);
        rst_n <= 1'b1;
    end

    time t_rise, t_fall;
    real measured_ns, expected_ns, ratio, measured_hz;

    initial begin
        $display("");
        $display("  设计假设 CLK_HZ = %0d Hz, BLINK_HZ = %0d Hz", BELIEVED_HZ, BLINK_HZ);
        $display("  板子实际       = %0d Hz (周期 %0.3f ns)", ACTUAL_HZ, ACTUAL_PERIOD_NS);
        if (SCALE != 1)
            $display("  [已等比缩小 %0d 倍，比例关系与真实频率一致]", SCALE);

        // 量一个完整周期：LED 从"亮"到下一次"亮"。
        @(posedge led);  t_rise = $time;
        @(negedge led);  t_fall = $time;
        measured_ns = 2.0 * (t_fall - t_rise);   // 半个周期 x2

        // 设计自认为的输出周期：BLINK_HZ 决定的，与时钟真值无关。
        expected_ns = 1.0e9 / BLINK_HZ;
        measured_hz = 1.0e9 / measured_ns;
        ratio       = expected_ns / measured_ns;  // >1 表示闪得快

        $display("");
        $display("  设计期望周期   = %0.3f ns  (%0d Hz)", expected_ns, BLINK_HZ);
        $display("  实测 LED 周期  = %0.3f ns  (%0.3f Hz)", measured_ns, measured_hz);
        if (ratio > 1.0)
            $display("  结论: 实际比设计意图快 %0.3f 倍 —— LED 闪得太快", ratio);
        else
            $display("  结论: 实际比设计意图慢 %0.3f 倍 —— LED 闪得太慢", 1.0 / ratio);

        // 自检：偏差必须等于两个时钟频率之比，这才是物理上正确的结果。
        // Self-check: the error factor must equal ACTUAL_HZ / BELIEVED_HZ.
        if ((ratio - (1.0 * ACTUAL_HZ / BELIEVED_HZ)) < 0.001
            && ((1.0 * ACTUAL_HZ / BELIEVED_HZ) - ratio) < 0.001) begin
            $display("  PASS: 偏差 %0.4f = 实际时钟/设计时钟 (%0d/%0d)",
                     ratio, ACTUAL_HZ, BELIEVED_HZ);
        end else begin
            $display("  FAIL: 偏差 %0.4f 与时钟比 %0.4f 不符",
                     ratio, 1.0 * ACTUAL_HZ / BELIEVED_HZ);
        end
        $display("");
        $finish;
    end

endmodule
