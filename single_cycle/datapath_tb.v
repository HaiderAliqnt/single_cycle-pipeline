`timescale 1ns / 1ps

module tb_RISC_V();

    reg clk;
    reg reset;

    RISC_V_Processor dut (
        .clk(clk),
        .reset(reset)
    );

    always #5 clk = ~clk;

    initial begin
    clk = 0;
    reset = 1;
    $dumpfile("single_cycle.vcd");
    $dumpvars(0, tb_RISC_V);
    $readmemh("program.mem", dut.IM.memory); 

    // Debug: check if memory was loaded
    $display("Memory at addr 0: %h", dut.IM.memory[0]);
    $display("Memory at addr 1: %h", dut.IM.memory[1]);
    $display("Memory at addr 2: %h", dut.IM.memory[2]);
    $display("Memory at addr 3: %h", dut.IM.memory[3]);
    #20;
    reset = 0;
    #20;  
    
    $finish;
end


initial begin
    repeat(5) @(posedge clk) 
        $display("Cycle: %d | PC: %h | Instr: %h | Mem[0-3]: %h %h %h %h", $time/10, dut.pc, dut.instruction, 
                 dut.IM.memory[0], dut.IM.memory[1], dut.IM.memory[2], dut.IM.memory[3]);
end

endmodule