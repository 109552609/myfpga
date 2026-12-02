//-----------------------------------------------------------------------------
//-- inv.v  Puerta NOT (NOT gate / 非门)
//-- (c) BQ August 2015. Written by Juan Gonzalez (Obijuan)
//-- GPL v2 License
//-----------------------------------------------------------------------------
//-- A NOT gate example: one input, one output. It is a combinational circuit.
//-- 非门示例：一个输入、一个输出，属于组合逻辑电路（无时钟、无状态）。
//-----------------------------------------------------------------------------


//-- Declare the module with one input and one output.
//-- 定义模块，带一个输入 A 和一个输出 B。
module inv(input A, output B);

//-- Both the input and the output are "wires".
//-- 输入和输出都是"线"（wire，表示直接的电气连接，不存储状态）。

  //-- Assign the inverted input to the output.
  //-- 把取反后的输入赋给输出：B = NOT A。
  assign B = ~A;

endmodule
