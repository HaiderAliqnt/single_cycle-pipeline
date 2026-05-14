//HAIDER ALI
//2024385


module pc (
    input[31:0] pc_in,
    input clk, 
    input reset,
    output reg[31:0] pc_out
);

always @(posedge clk or posedge reset) begin

    if(reset) 
        pc_out <= 32'b0;
    else 
    pc_out <= pc_in;
    
end
    
endmodule

module adder (
    input[31:0] A,
    input[31:0] B,
    output [31:0] sum
);

assign sum = A+B;

endmodule

module ins_mem (
    input[31:0] read_add,
    input reset,
    output[31:0] instruction_code
);

reg[7:0] memory[1023:0];

assign instruction_code = {memory[read_add+3], memory[read_add+2], memory[read_add+1], memory[read_add]};

initial begin
    for (integer j=0; j<1024 ; j=j+1) begin
        memory[j] = 8'b0 ;
    end
end
    
endmodule


module regfile(
    input[4:0] read_add1,
    input[4:0] read_add2,
    input[4:0] write_add,
    input[31:0] write_data,
    input regWrite,
    input clk,
    input reset,
    output [31:0] read_data1,
    output [31:0] read_data2
);

reg[31:0] registers[31:0];
integer j;


assign read_data1 = registers[read_add1] ;
assign read_data2 = registers[read_add2] ;


always @(posedge clk or posedge reset) begin

    if (reset ==1) begin
        for(j=0 ; j<32 ; j++) begin
            registers[j] = 32'b0;
        end
    end

    else if(regWrite ==1) begin
        if(write_add!=5'b0) 
            registers[write_add] <= write_data;
    end
    
end


endmodule

module ALU (
    input [3:0] ALUControl,
    input [31:0] A,
    input [31:0] B,
    output reg [31:0] result,
    output zero
);

always @(*) begin
    case (ALUControl)
        4'b0000: result = A & B;
        4'b0001: result = A | B;
        4'b0010: result = A + B;
        4'b0110: result = A - B;
        default: result = 32'b0;
    endcase
end

assign zero = (result == 0);

endmodule


module data_memory (
    input[31:0] address,
    input[31:0] write_data,
    input memWrite,
    input memRead,
    input clk,
    output reg[31:0] read_data
);

reg[7:0] memory[16383:0];

always @(address,memRead) begin
    if(memRead == 1)
        read_data = {memory[address+3], memory[address+2], memory[address+1], memory[address]}; 
    else 
        read_data = 32'b0;
end

always @(posedge clk) begin
    if (memWrite) begin
            memory[address]   <= write_data[7:0];
            memory[address+1] <= write_data[15:8];
            memory[address+2] <= write_data[23:16];
            memory[address+3] <= write_data[31:24];
    end    
end
    
endmodule


module ImmGen (
    input [31:0] instr,
    output reg [31:0] immediate
);

always @(*) begin
    case(instr[6:0])

    7'b0000011 :
        immediate = {{20{instr[31]}}, instr[31:20]} ;

    7'b0010011:
        immediate = {{20{instr[31]}}, instr[31:20]} ;

    7'b0100011: 
        immediate = {{20{instr[31]}}, instr[31:25], instr[11:7]};

    7'b1100011: 
        immediate = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};

    default: immediate= 32'b0 ; 

endcase 
        
end

    
endmodule

module ControlUnit (
    input [6:0] opcode,
    output reg RegWrite,
    output reg MemRead,
    output reg MemWrite,
    output reg MemtoReg,
    output reg ALUSrc,
    output reg Branch,
    output reg [1:0] ALUOp
);

always @(*) begin
    case(opcode)

        // R-type (add, sub, and, or)
        7'b0110011: begin
            RegWrite = 1;
            MemRead  = 0;
            MemWrite = 0;
            MemtoReg = 0;
            ALUSrc   = 0;
            Branch   = 0;
            ALUOp    = 2'b10;
        end

        // I-type immediate (addi, andi, ori, etc.)
        7'b0010011: begin
            RegWrite = 1;
            MemRead  = 0;
            MemWrite = 0;
            MemtoReg = 0;
            ALUSrc   = 1;
            Branch   = 0;
            ALUOp    = 2'b11;
        end

        // lw
        7'b0000011: begin
            RegWrite = 1;
            MemRead  = 1;
            MemWrite = 0;
            MemtoReg = 1;
            ALUSrc   = 1;
            Branch   = 0;
            ALUOp    = 2'b00;
        end

        // sw
        7'b0100011: begin
            RegWrite = 0;
            MemRead  = 0;
            MemWrite = 1;
            MemtoReg = 0;
            ALUSrc   = 1;
            Branch   = 0;
            ALUOp    = 2'b00;
        end

        // beq
        7'b1100011: begin
            RegWrite = 0;
            MemRead  = 0;
            MemWrite = 0;
            MemtoReg = 0;
            ALUSrc   = 0;
            Branch   = 1;
            ALUOp    = 2'b01;
        end

        default: begin
            RegWrite = 0;
            MemRead  = 0;
            MemWrite = 0;
            MemtoReg = 0;
            ALUSrc   = 0;
            Branch   = 0;
            ALUOp    = 2'b00;
        end
    endcase
end

endmodule

module ALUControl (
    input [1:0] ALUOp,
    input [2:0] funct3,
    input [6:0] funct7,
    output reg [3:0] ALUCtrl
);

always @(*) begin
    case(ALUOp)

        // lw/sw → ADD
        2'b00: ALUCtrl = 4'b0010;

        // beq → SUB
        2'b01: ALUCtrl = 4'b0110;

        // R-type
        2'b10: begin
            case({funct7, funct3})
                10'b0000000_000: ALUCtrl = 4'b0010; // add
                10'b0100000_000: ALUCtrl = 4'b0110; // sub
                10'b0000000_111: ALUCtrl = 4'b0000; // and
                10'b0000000_110: ALUCtrl = 4'b0001; // or
                default:         ALUCtrl = 4'b0000;
            endcase
        end

        // I-type immediate (addi, andi, ori)
        2'b11: begin
            case(funct3)
                3'b000: ALUCtrl = 4'b0010; // addi
                3'b111: ALUCtrl = 4'b0000; // andi
                3'b110: ALUCtrl = 4'b0001; // ori
                default: ALUCtrl = 4'b0000;
            endcase
        end

        default: ALUCtrl = 4'b0000;
    endcase
end

endmodule


module mux2(
    input [31:0] a,
    input [31:0] b,
    input sel,
    output [31:0] y
);

assign y = (sel) ? b : a;

endmodule


module RISC_V_Processor (
    input clk,
    input reset
);


wire [31:0] pc, pc_next, pc_plus4, branch_target;
wire [31:0] instruction;

wire [31:0] read_data1, read_data2, write_data;
wire [31:0] imm;

wire [31:0] alu_in2, alu_result;
wire zero;

wire [31:0] mem_read_data;

// Control signals
wire RegWrite, MemRead, MemWrite, MemtoReg, ALUSrc, Branch;
wire [1:0] ALUOp;
wire [3:0] ALUCtrl;

//PC 
pc PC (
    .pc_in(pc_next),
    .clk(clk),
    .reset(reset),
    .pc_out(pc)
);

//Instruction Memory
ins_mem IM (
    .read_add(pc),
    .reset(reset),
    .instruction_code(instruction)
);

//Control Unit
ControlUnit CU (
    .opcode(instruction[6:0]),
    .RegWrite(RegWrite),
    .MemRead(MemRead),
    .MemWrite(MemWrite),
    .MemtoReg(MemtoReg),
    .ALUSrc(ALUSrc),
    .Branch(Branch),
    .ALUOp(ALUOp)
);

//Register File
regfile RF (
    .read_add1(instruction[19:15]),
    .read_add2(instruction[24:20]),
    .write_add(instruction[11:7]),
    .write_data(write_data),
    .regWrite(RegWrite),
    .clk(clk),
    .reset(reset),
    .read_data1(read_data1),
    .read_data2(read_data2)
);

// Immediate Generator
ImmGen IG (
    .instr(instruction),
    .immediate(imm)
);

//ALU Control
ALUControl ALUCTRL (
    .ALUOp(ALUOp),
    .funct3(instruction[14:12]),
    .funct7(instruction[31:25]),
    .ALUCtrl(ALUCtrl)
);

//ALU Source MUX
mux2 ALU_MUX (
    .a(read_data2),
    .b(imm),
    .sel(ALUSrc),
    .y(alu_in2)
);

//ALU
ALU ALU1 (
    .ALUControl(ALUCtrl),
    .A(read_data1),
    .B(alu_in2),
    .result(alu_result),
    .zero(zero)
);

//Data Memory
data_memory DM (
    .address(alu_result),
    .write_data(read_data2),
    .memWrite(MemWrite),
    .memRead(MemRead),
    .clk(clk),
    .read_data(mem_read_data)
);

//Write Back MUX
mux2 WB_MUX (
    .a(alu_result),
    .b(mem_read_data),
    .sel(MemtoReg),
    .y(write_data)
);

//PC + 4 
assign pc_plus4 = pc + 4;

//Branch Target
assign branch_target = pc + imm;

//Next PC
assign pc_next = (Branch && zero) ? branch_target : pc_plus4;

endmodule