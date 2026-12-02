//-------------------------------------------------------------------
//-- inv_tb.v  Testbench for the inverter / 非门的测试平台
//-------------------------------------------------------------------
//-- (c) BQ August 2015. Written by Juan Gonzalez
//-------------------------------------------------------------------
//-- GPL LICENSE
//-------------------------------------------------------------------
//-- Test the inverter: instantiate it, connect a wire to its output and a
//-- register to its input, drive the input from the main program, and check
//-- that the output has the expected value.
//-- 测试非门：例化它，输出接一根线，输入接一个寄存器；
//-- 在主程序里给输入赋值，然后检查输出是否符合预期。
//-------------------------------------------------------------------
module inv_tb();


//-- 1-bit register connected to the inverter input.
//-- 1 位寄存器，接到非门的输入。
reg din;

//-- Wire connected to the inverter output.
//-- 一根线，接到非门的输出。
wire dout;

//-- Instantiate the inverter: din -> A, dout -> B.
//-- 例化非门：把 din 接到 A，把 dout 接到 B。
inv NOT1 (
 .A (din),
 .B (dout)
);

//-- Start the tests.
//-- 开始测试。
initial begin

        //-- File where the results are stored.
        //-- 存放仿真结果的波形文件。
        $dumpfile("inv_tb.vcd");
        $dumpvars(0, inv_tb);

        //-- Set the inverter input to 0.
  //-- NOTE: this happens at time 5. Before that the input is undefined,
  //-- so the output is undefined as well.
  //-- 把输入设为 0。注意：这是在时刻 5 才做的；
  //-- 在此之前输入是未定义态，输出自然也是未定义态。
        #5 din = 0;

        //-- 5 time units later, check the output.
        //-- 再过 5 个时间单位，检查输出。
        # 5 if (dout != 1)
         $display("---->¡ERROR! Esperado: 1. Leido: %d", dout);

  //-- 5 time units later, drive a 1 into the input.
  //-- 再过 5 个时间单位，把输入设为 1。
        # 5 din = 1;

        //-- 5 time units later, check that the output is 0.
        //-- 再过 5 个时间单位，检查输出是否为 0。
        # 5 if (dout != 0)
                                $display("---> ¡ERROR! Esperado: 0. Leido: %d", dout);

        # 5 $display("FIN de la simulacion");

  //-- End the simulation 10 time units later.
  //-- 再过 10 个时间单位结束仿真。
        # 10 $finish;
end

endmodule
