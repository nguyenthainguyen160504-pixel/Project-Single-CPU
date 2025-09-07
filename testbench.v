`timescale 1ns / 100ps
module testbench;
 // Testbench signals
reg clk;
 reg reset;
 // Instantiate the processor module (uut stands for Unit Under Test)
 processor uut (
 .clk(clk),
 .reset(reset)
 );
 // Clock generation (10ns period => 100MHz clock)
 always begin
 #5 clk = ~clk; // Clock toggles every 5ns (10ns period)
 end
 // Test procedure
 initial begin
 // Initialize the signals
 clk = 0;
 reset = 1;
 // Apply reset to the processor
 #10 reset = 0; // Release reset after 10ns
 #10 reset = 0;
 // Wait
 #10;

 // Wait some time for the processor to execute some instructions
 #350; // 350ns, enough time for processor execution (35 cycles with 10ns clock)
 // Finish the simulation
 $stop;
 end
 // Monitor the outputs: PC, instruction, and some registers like $t0-$t8
 initial begin
 $monitor("Time = %0t | PC = %h | Instr = %h | $t0 = %h | $t1 = %h | $t2 = %h | $t3 = %h | $t4 = %h | $t5 = %h | $t6 = %h | $t7 = %h | $t8 = %h |",
 $time,
 uut.pc, // Program counter (PC)
 uut.Inst.rom[uut.pc >> 2], // Instruction at the current PC
 uut.RF.rf[8], // $t0
 uut.RF.rf[9], // $t1
 uut.RF.rf[10], // $t2
uut.RF.rf[11], // $t3
 uut.RF.rf[12], // $t4
 uut.RF.rf[13], // $t5
 uut.RF.rf[14], // $t6
 uut.RF.rf[15], // $t7
 uut.RF.rf[24] // $t8
 );
 end
endmodule
