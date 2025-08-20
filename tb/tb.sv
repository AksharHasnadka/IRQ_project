module tb_top_final;

  // Parameters
  parameter NUM_INTR = 8;
  parameter VECTOR_BASE = 8'h40;

  // DUT I/O
  logic clk, rst;
  logic [NUM_INTR-1:0] intr_inputs;
  logic imr_wr_en;
  logic [NUM_INTR-1:0] mask;
  logic sret_i;
  logic [63:0] current_pc;
  logic [63:0] sepc;
  logic pc_sel;
  logic [7:0] vector_out;
  logic [3:0] cause_code;

  // MUX output
  logic [63:0] pc_mux_o;

  // Clock
  initial clk = 0;
  always #5 clk = ~clk;

  // Instantiate DUT
  top_icu_csr dut (
    .clk(clk),
    .rst(rst),
    .intr_inputs(intr_inputs),
    .imr_wr_en(imr_wr_en),
    .mask(mask),
    .sret_i(sret_i),
    .current_pc(current_pc),
    .sepc(sepc),
    .pc_sel(pc_sel),
    .vector_out(vector_out),
    .cause_code(cause_code)
  );

  // Instantiate MUX
  mux dut_mux (
    .vector_i(vector_out),
    .sepc_i(sepc),
    .pc_sel_i(pc_sel),
    .pc_mux_o(pc_mux_o)
  );

  // Monitor
  initial begin
    $display("Time | clk rst cause current_pc sret pc_sel sepc        vector_out");
    $monitor("%0t |  %b   %b   %h     %016h  %b     %b     %016h   %02h",
      $time, clk, rst, cause_code, current_pc, sret_i, pc_sel, sepc, vector_out);
  end

  // Stimulus
  initial begin
    // === Initialization ===
    rst = 1;
    intr_inputs = 8'b0;
    imr_wr_en = 0;
    mask = 8'b0;
    sret_i = 0;
    current_pc = 64'h0000;
    #20 rst = 0;

    // === Testcase 0: Mask IRQs 2–7, allow 0 & 1 ===
    $display("\n=== Testcase 0: Mask IRQs 2–7 ===");
    imr_wr_en = 1;
    mask = 8'b11111100; // Mask IRQs 2 to 7
    #10 imr_wr_en = 0;

    // === Testcase 1: Trigger IRQ 0 ===
    $display("\n=== Testcase 1: INT @ 0x1000, cause=0 ===");
    current_pc = 64'h1000;
    intr_inputs[0] = 1; #10;
    intr_inputs[0] = 0; #10;
    wait (sepc == 64'h1000); // Wait for SEPC to be saved
    #50;                     // Let INTA pulses complete

    // === Testcase 2: Trigger IRQ 1 ===
    $display("\n=== Testcase 2: INT @ 0x2000, cause=1 ===");
    current_pc = 64'h2000;
    intr_inputs[1] = 1; #10;
    intr_inputs[1] = 0; #10;
    wait (sepc == 64'h2000);
    #50;

    // === Testcase 3: SRET from IRQ1 ===
    $display("\n=== Testcase 3: SRET from IRQ1 ===");
    #10 sret_i = 1; #10 sret_i = 0;

    // === Testcase 4: Trigger IRQ 3 (should be masked) ===
    $display("\n=== Testcase 4: IRQ 3 masked ===");
    current_pc = 64'h3000;
    intr_inputs[3] = 1; #10;
    intr_inputs[3] = 0; #10;
    #30;

    // === Testcase 5: Unmask all and Trigger IRQ 4 ===
    $display("\n=== Testcase 5: IRQ 4 unmasked ===");
    imr_wr_en = 1;
    mask = 8'b00000000; // Unmask all
    #10 imr_wr_en = 0;
    current_pc = 64'h4000;
    intr_inputs[4] = 1; #10;
    intr_inputs[4] = 0; #10;
    wait (sepc == 64'h4000);
    #50;

    // === Testcase 6: Final SRET ===
    $display("\n=== Testcase 6: Final SRET ===");
    #10 sret_i = 1; #10 sret_i = 0;

    // === Testcase 7: First 4 masked, last 4 unmasked, trigger IRQs 4-7 ===
    $display("\n=== Testcase 7: Mask lower 4, unmask upper 4 ===");
    imr_wr_en = 1;
    mask = 8'b00001111;
    #10 imr_wr_en = 0;
    foreach (intr_inputs[i]) begin
      if (i >= 4) begin
        current_pc = 64'h5000 + i*16;
        intr_inputs[i] = 1; #10;
        intr_inputs[i] = 0; #10;
        wait (sepc == current_pc); // Wait until CPU traps
        #50;
        sret_i = 1; #10; sret_i = 0;
      end
    end

    // === Testcase 8: Mask IRQs 2,3,4 and trigger all ===
    $display("\n=== Testcase 8: Mask middle (2,3,4), trigger all ===");
    imr_wr_en = 1;
    mask = 8'b00011100;
    #10 imr_wr_en = 0;

    foreach (intr_inputs[i]) begin
      current_pc = 64'h6000 + i*16;
      intr_inputs[i] = 1; #10;
      intr_inputs[i] = 0; #10;

      if (i < 2 || i > 4) begin
        wait (sepc == current_pc);
        #50;
        sret_i = 1; #10; sret_i = 0;
      end else begin
        #30;
      end
    end

    $display("\n=== All Testcases Completed ===");
    #50 $finish;
  end

endmodule
