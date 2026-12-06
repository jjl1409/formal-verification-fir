`timescale 1ns/1ps

module testbench;

  // ============================================================
  // Clock: 1 MHz, period 1 us
  // ============================================================
  reg clk;

  // ============================================================
  // DUT inputs
  // ============================================================
  reg rst_n;
  reg cload;

  // FIFO write interface
  reg        valid_in;
  reg signed [15:0] fifo_din;

  // CMEM load (clk domain)
  reg signed [15:0] cmem_cin;
  reg [5:0]         cmem_caddr;

  // ============================================================
  // DUT outputs
  // ============================================================
  wire               wr_ready;
  wire signed [15:0] alu_dout;
  wire               alu_valid_out;

  // ============================================================
  // File handles / temp
  // ============================================================
  integer i;
  integer fd_data;
  integer fd_cmem;
  integer r;
  integer fout;
  reg signed [15:0] tmp;

  // ============================================================
  // DUT
  // ============================================================
  top_module dut (
    .clk            (clk),
    .rst_n          (rst_n),
    .cload          (cload),
    .cin            (cmem_cin),
    .caddr          (cmem_caddr),
    .wr_valid       (valid_in),
    .din            (fifo_din),
    .wr_ready       (wr_ready),
    .dout           (alu_dout),
    .valid_out      (alu_valid_out)
  );

  // ============================================================
  // Clock generation
  // ============================================================
  initial begin
    clk = 1'b0;
    forever #500 clk = ~clk;
  end

  // ============================================================
  // Main stimulus (NO labels / NO disable)
  //   Assumes:
  //     - CMEM.txt has >= 64 lines
  //     - DATA.txt has >= 500 lines
  // ============================================================
  initial begin
    // init
    rst_n      = 1'b0;
    cload      = 1'b0;
    valid_in   = 1'b0;
    fifo_din   = 16'sd0;
    cmem_cin   = 16'sd0;
    cmem_caddr = 6'd0;

    // open files
    fd_cmem = $fopen("CMEM.txt", "r");
    if (fd_cmem == 0) begin
      $display("ERROR: cannot open CMEM.txt");
      $finish;
    end

    fd_data = $fopen("DATA.txt", "r");
    if (fd_data == 0) begin
      $display("ERROR: cannot open DATA.txt");
      $finish;
    end

    fout = $fopen("alu_out.txt", "w");
    if (fout == 0) begin
      $display("ERROR: cannot open alu_out.txt");
      $finish;
    end

    // reset
    repeat (5) @(negedge clk);
    rst_n = 1'b1;
    $display("[%0t] rst_n released", $time);

    // ----------------------------
    // CMEM load (64 values)
    // ----------------------------
    for (i = 0; i < 64; i = i + 1) begin
      r = $fscanf(fd_cmem, "%16b\n", tmp);
      if (r != 1) begin
        $display("ERROR: CMEM.txt ended early at index %0d", i);
        $finish;
      end

      @(negedge clk);
      if (i == 0) $display("[%0t] cload=1, start CMEM load", $time);
      cload      = 1'b1;
      cmem_caddr = i[5:0];
      cmem_cin   = tmp;

      @(posedge clk); // CMEM captures here
    end

    @(negedge clk);
    cload = 1'b0;
    $display("[%0t] cload=0, CMEM load done", $time);

    // ----------------------------
    // FIFO streaming (500 values)
    // Hold each input until the FIFO accepts it.
    // ----------------------------
    $display("[%0t] start FIFO streaming", $time);

    for (i = 0; i < 500; i = i + 1) begin
      // Read next data value
      r = $fscanf(fd_data, "%16b\n", tmp);
      if (r != 1) begin
        $display("ERROR: DATA.txt ended early at sample %0d", i);
        $finish;
      end

      @(negedge clk);
      valid_in = 1'b1;
      fifo_din = tmp;

      do @(posedge clk); while (!wr_ready);
    end

    // stop writes
    @(negedge clk);
    valid_in = 1'b0;
    fifo_din = 16'sd0;

    $display("[%0t] FIFO streaming done", $time);

    // let core run a while
    repeat (50000) @(posedge clk);

    // close files
    $fclose(fd_data);
    $fclose(fd_cmem);
    $fclose(fout);

    $display("[%0t] SIM FINISH", $time);
    $finish;
  end

  // ============================================================
  // Capture ALU output
  // ============================================================
  always @(posedge clk) begin
    if (alu_valid_out) begin
      $fwrite(fout, "%0t %016b\n", $time, alu_dout);
    end
  end

endmodule
