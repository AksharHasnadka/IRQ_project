module mux (
	input logic [7:0] vector_i,
	input logic [63:0] sepc_i,
	input logic pc_sel_i,
	output logic[63:0] pc_mux_o
);

logic [63:0] stvec;

always_comb begin
    stvec = {56'b0,vector_i};
	case(pc_sel_i)
		1'b0: pc_mux_o = sepc_i;
		1'b1: pc_mux_o = stvec;
		default: pc_mux_o = 64'h0;
	endcase
	$display("pc_sel:%0h, pc_mux_o = %0h",pc_sel_i,pc_mux_o);end
	
endmodule

