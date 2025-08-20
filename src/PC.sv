module program_ctr #(parameter WIDTH = 64)(
    input logic clk_i,
    input logic reset_i,
    input logic [WIDTH-1:0] PcNext,
    output logic [WIDTH-1:0] Pc_o
);

    logic [WIDTH-1:0] pc_reg;

    always_ff @(posedge clk_i) begin
        if (reset_i)
            pc_reg <= 64'h0; 
        else
            pc_reg <= PcNext;
    end

    assign Pc_o = pc_reg;
endmodule
