module processor (
    input clk,
    input reset
);
    // =====================
    // Wires & signals
    // =====================
    wire [31:0] pc;
    wire [31:0] pc_new;
    wire [5:0]  add;
    assign add = pc[7:2];

    wire [31:0] inst;
    ROM Inst(add, inst);

    // =====================
    // Control signals
    // =====================
    reg regDst, aluSrc, memToReg, regWrite, memRead, memWrite, branch, jump;
    reg [1:0] aluOp;

    // =====================
    // Main Control Unit
    // =====================
    always @(*) begin
        case (inst[31:26])
            6'b000000: begin // R-type
                regDst   = 1;
                aluSrc   = 0;
                memToReg = 0;
                regWrite = 1;
                memRead  = 0;
                memWrite = 0;
                branch   = 0;
                jump     = 0;
                aluOp    = 2'b10;
            end

            6'b100011: begin // LW
                regDst   = 0;
                aluSrc   = 1;
                memToReg = 1;
                regWrite = 1;
                memRead  = 1;
                memWrite = 0;
                branch   = 0;
                jump     = 0;
                aluOp    = 2'b00;
            end

            6'b101011: begin // SW
                regDst   = 0;
                aluSrc   = 1;
                memToReg = 0;
                regWrite = 0;
                memRead  = 0;
                memWrite = 1;
                branch   = 0;
                jump     = 0;
                aluOp    = 2'b00;
            end

            6'b000100: begin // BEQ
                regDst   = 0;
                aluSrc   = 0;
                memToReg = 0;
                regWrite = 0;
                memRead  = 0;
                memWrite = 0;
                branch   = 1;
                jump     = 0;
                aluOp    = 2'b01;
            end

            6'b000010: begin // JUMP
                regDst   = 0;
                aluSrc   = 0;
                memToReg = 0;
                regWrite = 0;
                memRead  = 0;
                memWrite = 0;
                branch   = 0;
                jump     = 1;
                aluOp    = 2'b00;
            end

            6'b001001: begin // ADDIU (li, addi, addiu)
                regDst   = 0; // Đích ghi là rt
                aluSrc   = 1; // Toán hạng B là immediate
                memToReg = 0; // Kết quả từ ALU
                regWrite = 1; // Cho phép ghi
                memRead  = 0;
                memWrite = 0;
                branch   = 0;
                jump     = 0;
                aluOp    = 2'b00; // ADD
            end

            default: begin
                regDst   = 0;
                aluSrc   = 0;
                memToReg = 0;
                regWrite = 0;
                memRead  = 0;
                memWrite = 0;
                branch   = 0;
                jump     = 0;
                aluOp    = 2'b00;
            end
        endcase
    end

    // =====================
    // ALU Control Unit
    // =====================
    reg [3:0] aluControl;
    always @(*) begin
        case (aluOp)
            2'b00: aluControl = 4'b0010; // ADD
            2'b01: aluControl = 4'b0110; // SUB
            2'b10: begin
                case (inst[5:0])
                    6'b100000, 6'b100001: aluControl = 4'b0101; // ADD
                    6'b100010, 6'b100011: aluControl = 4'b0110; // SUB
                    6'b100100: aluControl = 4'b0001; // AND
                    6'b100101: aluControl = 4'b0011; // OR
                    6'b100110: aluControl = 4'b0010; // XOR
                    6'b100111: aluControl = 4'b0000; // NOR (ở đây giả định là NOT A)
                    6'b101010, 6'b101011: aluControl = 4'b1000; // SLT
                    6'b000000: aluControl = 4'b1010; // SLL
                    6'b000010: aluControl = 4'b1011; // SRL
                    default:   aluControl = 4'bxxxx;
                endcase
            end
            default: aluControl = 4'bxxxx;
        endcase
    end

    // =====================
    // Register File
    // =====================
    wire [31:0] rd1, rd2, wd;
    wire [4:0]  writeReg = regDst ? inst[15:11] : inst[20:16];
    wire [4:0]  readReg1 = inst[25:21];
    wire [4:0]  readReg2 = inst[20:16];

    register_files RF (
        clk, reset, regWrite,
        readReg1, readReg2, writeReg,
        wd, rd1, rd2
    );

    // =====================
    // ALU & Immediate
    // =====================
    wire [31:0] signImm   = { {16{inst[15]}}, inst[15:0] };
    wire [31:0] aluSrcB   = aluSrc ? signImm : rd2;
    wire [31:0] aluResult;
    wire        zero;
    wire [4:0]  shiftAmount = inst[10:6];

    ALU alu (
        rd1, aluSrcB, aluControl, shiftAmount,
        aluResult, zero
    );

    // =====================
    // Data Memory
    // =====================
    wire [31:0] readData;
    RAM dmem (
        clk, memWrite,
        aluResult, rd2,
        readData
    );

    assign wd = memToReg ? readData : aluResult;

    // =====================
    // PC Update Logic
    // =====================
    wire [31:0] pcPlus4   = pc + 4;
    wire [31:0] branchAddr = pcPlus4 + (signImm << 2);
    wire [31:0] pcBranch   = (branch & zero) ? branchAddr : pcPlus4;
    wire [31:0] pcJump     = {pcPlus4[31:28], inst[25:0], 2'b00};
    assign pc_new = jump ? pcJump : pcBranch;

    register pc_i (
        clk, reset,
        pc_new, pc
    );
endmodule
