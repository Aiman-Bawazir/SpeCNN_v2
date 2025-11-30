`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/05/2025 03:07:59 PM
// Design Name: 
// Module Name: tb_spectral_cnn_layer_simple
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module tb_spectral_cnn_layer_simple;

    // Parameters
    localparam CLK_PERIOD = 10; // ns
    localparam NUM_KERNEL_WORDS_TO_LOAD = 2; // Load only first 2 32-bit kernel words for simplicity
                                          // Full kernel SRAM is 96 words (32-bit)

    // Testbench signals
    reg clk;
    reg reset;
    reg top_start_tb;
    reg load_kernel_en_tb;
    reg [15:0] kernel_data_in_bus_tb;
    reg [6:0] kernel_load_addr_bus_tb; // Addresses 0-95 for 32-bit words

    // Individual raw input data signals for the DUT
    reg [15:0] raw_tb_0,  raw_tb_1,  raw_tb_2,  raw_tb_3;
    reg [15:0] raw_tb_4,  raw_tb_5,  raw_tb_6,  raw_tb_7;
    reg [15:0] raw_tb_8,  raw_tb_9,  raw_tb_10, raw_tb_11;
    reg [15:0] raw_tb_12, raw_tb_13, raw_tb_14, raw_tb_15;

    wire top_layer_done_dut;

    // Instantiate the DUT
    spectral_cnn_layer dut (
        .clk(clk),
        .reset(reset),
        .top_start(top_start_tb),
        .load_kernel_en(load_kernel_en_tb),
        .kernel_data_in_bus(kernel_data_in_bus_tb),
        .kernel_load_addr_bus(kernel_load_addr_bus_tb),
        .raw_input_data_0(raw_tb_0),   .raw_input_data_1(raw_tb_1),
        .raw_input_data_2(raw_tb_2),   .raw_input_data_3(raw_tb_3),
        .raw_input_data_4(raw_tb_4),   .raw_input_data_5(raw_tb_5),
        .raw_input_data_6(raw_tb_6),   .raw_input_data_7(raw_tb_7),
        .raw_input_data_8(raw_tb_8),   .raw_input_data_9(raw_tb_9),
        .raw_input_data_10(raw_tb_10), .raw_input_data_11(raw_tb_11),
        .raw_input_data_12(raw_tb_12), .raw_input_data_13(raw_tb_13),
        .raw_input_data_14(raw_tb_14), .raw_input_data_15(raw_tb_15),
        .top_layer_done(top_layer_done_dut)
    );

    // Clock generation
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Task to load a few kernel words
    task load_simple_kernels;
        integer i;
        begin
            $display("[%0t ns] TB: Starting Simple Kernel Load...", $time);
            load_kernel_en_tb = 1'b1;
            for (i = 0; i < NUM_KERNEL_WORDS_TO_LOAD; i = i + 1) begin
                kernel_load_addr_bus_tb = i; // Address for the 32-bit word
                // Example: K[i] = (i+1) + j(i+2) in Q1.15 for real/imag parts
                // LSB (Real part)
                kernel_data_in_bus_tb = $signed((i+1) * 100); // Small Q1.15 value
                @(posedge clk);
                // MSB (Imaginary part)
                kernel_data_in_bus_tb = $signed((i+2) * 100); // Small Q1.15 value
                @(posedge clk); // CU will perform write on this edge
                $display("[%0t ns] TB: Kernel load cycle for word addr %0d completed (data driven: LSB=%d, MSB=%d)",
                         $time, i, $signed((i+1)*100), $signed((i+2)*100));
            end
            load_kernel_en_tb = 1'b0;
            kernel_load_addr_bus_tb = 7'd0;
            kernel_data_in_bus_tb = 16'sd0;
            @(posedge clk);
            $display("[%0t ns] TB: Simple Kernel Load Finished.", $time);
        end
    endtask

    // Main test sequence
    initial begin
        $display("====================================================");
        $display("[%0t ns] Starting SIMPLE Top-Level Testbench", $time);
        $display("====================================================");

        // Initialize signals
        reset = 1'b1;
        top_start_tb = 1'b0;
        load_kernel_en_tb = 1'b0;
        kernel_data_in_bus_tb = 16'sd0;
        kernel_load_addr_bus_tb = 7'd0;

        // Simple raw input data (e.g., all 0.1 in Q0.15 for unsigned)
        // 0.1 as unsigned 16-bit: 0.1 * 2^16 = 6553. This example may not be ideal for Q1.15 interpretation by FFT
        // For simplicity, use small integer-like unsigned values
        raw_tb_0  = 16'd1; raw_tb_1  = 16'd2; raw_tb_2  = 16'd3; raw_tb_3  = 16'd4;
        raw_tb_4  = 16'd1; raw_tb_5  = 16'd2; raw_tb_6  = 16'd3; raw_tb_7  = 16'd4;
        raw_tb_8  = 16'd1; raw_tb_9  = 16'd2; raw_tb_10 = 16'd3; raw_tb_11 = 16'd4;
        raw_tb_12 = 16'd1; raw_tb_13 = 16'd2; raw_tb_14 = 16'd3; raw_tb_15 = 16'd4;

        // Apply reset
        #(CLK_PERIOD * 5);
        reset = 1'b0;
        #(CLK_PERIOD * 2);
        $display("[%0t ns] TB: Reset Released.", $time);

        // Load a few simple kernels
        load_simple_kernels();
        #(CLK_PERIOD * 2);

        // Start Layer Processing
        $display("[%0t ns] TB: Asserting top_start_tb.", $time);
        top_start_tb = 1'b1;
        @(posedge clk);
        top_start_tb = 1'b0;
        $display("[%0t ns] TB: De-asserted top_start_tb. Waiting for layer completion...", $time);

        // Wait for top_layer_done or timeout
        begin : wait_for_full_done
            integer timeout_cycles_top;
            timeout_cycles_top = 0;
            // Estimate: FFT(~20) + EWM(96*9=~864) + SRAM stores (~32+~96) ~ 1000-1200 cycles
            while (!top_layer_done_dut && timeout_cycles_top < 2000) begin
                @(posedge clk);
                timeout_cycles_top = timeout_cycles_top + 1;
            end

            if (top_layer_done_dut) begin
                $display("[%0t ns] TB: SUCCESS! top_layer_done asserted after %0d cycles.", $time, timeout_cycles_top);
                // Display first few values from output SRAM for a basic check
                #(CLK_PERIOD); // Allow signals to settle for display
                $display("Output SRAM Addr 0: Data=0x%h", dut.output_sram_inst_top_level.mem[0]);
                $display("Output SRAM Addr 1: Data=0x%h", dut.output_sram_inst_top_level.mem[1]);
            end else begin
                $error("[%0t ns] TB: TIMEOUT! top_layer_done did not assert after %0d cycles.", $time, timeout_cycles_top);
            end
        end

        #(CLK_PERIOD * 10);
        $display("====================================================");
        $display("[%0t ns] SIMPLE Top-Level Testbench Finished.", $time);
        $display("====================================================");
        $finish;
    end

endmodule
