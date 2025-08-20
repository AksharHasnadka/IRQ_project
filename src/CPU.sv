module csr_module (
	input logic clk_i,
	input logic rst_i,
	input logic intr_pending,
	input logic [3:0] cause_code,
	input logic [63:0] current_pc,
	input logic sret_i,
	output logic [63:0] sepc,
	output logic inta_o,
	output logic eoi_o,
	output logic pc_sel
);

logic [3:0] scause;
logic [1:0] inta_count;
logic inta_enable;

always_ff @(posedge clk_i) begin
	if(rst_i) begin
		scause     <= 4'd0;
		sepc       <= 64'd0;
		pc_sel     <= 1'b0;
		inta_o     <= 1'b0;
		inta_count <= 2'd0;
		inta_enable <= 1'b0;
		eoi_o      <= 1'b0;
	end else begin

		// SEPC update and enter trap
		if(intr_pending && !inta_enable) begin
			scause     <= cause_code;
			sepc       <= current_pc;
			pc_sel     <= 1'b1;
			inta_enable <= 1'b1; // Start INTA sequence
			inta_count <= 2'd0;
		end

		// 3-cycle INTA pulse generator
if (inta_enable) begin
    inta_o <= 1'b1;
    inta_count <= inta_count + 1;
    if (inta_count == 2'd3) begin
        inta_o <= 1'b0;
        inta_enable <= 1'b0;
    end
end else begin
    inta_o <= 1'b0;
end

		// EOI signal (could also use your FSM, here we tie to sret)
		if(sret_i) begin
			eoi_o <= 1'b1;
			pc_sel <= 1'b0;
		end else begin
			eoi_o <= 1'b0;
		end
	end
end

endmodule

