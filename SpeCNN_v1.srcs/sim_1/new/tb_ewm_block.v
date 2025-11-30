`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/04/2025 01:06:42 AM
// Design Name: 
// Module Name: tb_ewm_block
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


`timescale 1ns / 1ps

module tb_ewm_block;

    // Parameters
    localparam CLK_PERIOD = 10;
    localparam FFT_SRAM_ADDR_WIDTH = 4; // For 16 locations
    localparam FFT_SRAM_DEPTH = 1 << FFT_SRAM_ADDR_WIDTH;
    localparam KERNEL_SRAM_ADDR_WIDTH = 7; // For 96 locations (6 filters * 16 elements)
    localparam KERNEL_SRAM_DEPTH = 96;
    localparam SRAM_DATA_WIDTH = 32; // {imag_16b, real_16b}
    localparam NUM_OUTPUTS_EXPECTED = 96; // 6 filters * 16 elements

    // Testbench Signals
    reg clk;
    reg reset;
    reg start_ewm_process_tb;

    // FFT SRAM Interface (DUT reads from this)
    wire fft_sram_read_en_dut; // From EWM to FFT SRAM
    wire [FFT_SRAM_ADDR_WIDTH-1:0] fft_sram_addr_dut; // From EWM to FFT SRAM
    wire [SRAM_DATA_WIDTH-1:0] fft_sram_data_from_sram_tb; // From FFT SRAM to EWM

    // Kernel SRAM Interface (DUT reads from this)
    wire kernel_sram_read_en_dut; // From EWM to Kernel SRAM
    wire [KERNEL_SRAM_ADDR_WIDTH-1:0] kernel_sram_addr_dut; // From EWM to Kernel SRAM
    wire [SRAM_DATA_WIDTH-1:0] kernel_sram_data_from_sram_tb; // From Kernel SRAM to EWM

    // EWM Outputs to monitor
    wire ewm_data_out_valid_dut;
    wire signed [31:0] ewm_result_real_out_dut;
    wire signed [31:0] ewm_result_imag_out_dut;
    wire ewm_overall_done_dut;

    // Instantiate DUT (ewm_block - using the version you provided in Draft 6)
    ewm_block dut_ewm (
        .clk(clk),
        .reset(reset),
        .start_ewm_process(start_ewm_process_tb),
        .fft_sram_read_en(fft_sram_read_en_dut),
        .fft_sram_addr(fft_sram_addr_dut),
        .fft_sram_data_in(fft_sram_data_from_sram_tb), // DUT input connected to SRAM output
        .kernel_sram_read_en(kernel_sram_read_en_dut),
        .kernel_sram_addr(kernel_sram_addr_dut),
        .kernel_sram_data_in(kernel_sram_data_from_sram_tb), // DUT input connected to SRAM output
        .ewm_data_out_valid(ewm_data_out_valid_dut),
        .ewm_result_real_out(ewm_result_real_out_dut),
        .ewm_result_imag_out(ewm_result_imag_out_dut),
        .ewm_overall_done(ewm_overall_done_dut)
    );

    // Instantiate SRAM models for FFT output and Kernels
    // These will be initialized using .mem files
    sram_sync_single_port #(
        .DATA_WIDTH(SRAM_DATA_WIDTH),
        .ADDR_WIDTH(FFT_SRAM_ADDR_WIDTH),
        .DEPTH(FFT_SRAM_DEPTH),
        .INIT_FILE("fft_outputs_for_ewm_tb.mem") // Ensure this file exists
    ) fft_sram_inst (
        .clk(clk),
        .reset(reset), // Connect reset
        .write_enable(1'b0), // Testbench only reads from these SRAMs via EWM
        .read_enable(fft_sram_read_en_dut), // Driven by EWM
        .address(fft_sram_addr_dut),       // Driven by EWM
        .data_in({SRAM_DATA_WIDTH{1'b0}}), // Write data not used by TB for these
        .data_out(fft_sram_data_from_sram_tb) // Output to EWM
    );

    sram_sync_single_port #(
        .DATA_WIDTH(SRAM_DATA_WIDTH),
        .ADDR_WIDTH(KERNEL_SRAM_ADDR_WIDTH),
        .DEPTH(KERNEL_SRAM_DEPTH),
        .INIT_FILE("kernels_for_ewm_tb.mem") // Ensure this file exists
    ) kernel_sram_inst (
        .clk(clk),
        .reset(reset), // Connect reset
        .write_enable(1'b0), // Testbench only reads from these SRAMs via EWM
        .read_enable(kernel_sram_read_en_dut), // Driven by EWM
        .address(kernel_sram_addr_dut),       // Driven by EWM
        .data_in({SRAM_DATA_WIDTH{1'b0}}), // Write data not used by TB for these
        .data_out(kernel_sram_data_from_sram_tb) // Output to EWM
    );

    // Clock generation
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Expected results storage
    reg signed [31:0] expected_results_real [0:NUM_OUTPUTS_EXPECTED-1];
    reg signed [31:0] expected_results_imag [0:NUM_OUTPUTS_EXPECTED-1];
    integer output_count;
    integer errors;

    // Test Sequence
    initial begin
        $display("================================================");
        $display("[%0t ns] Starting EWM Block Testbench (Updated SRAM & Expected Vals)...", $time);
        $display("================================================");

        $display("[%0t ns] SRAMs will be initialized from files by SRAM modules.", $time);
        $display("Ensure 'fft_outputs_for_ewm_tb.mem' and 'kernels_for_ewm_tb.mem' are present and correct.");

        // Initialize expected results
                // FFT[0] = 0x20004000 = 0.5 + j0.25
        // K[0]   = 0x00004000 = 0.5 + j0.0
        // (0.5 + j0.25) * (0.5 + j0.0) = (0.25 + j0.125)
        expected_results_real[0] = 32'h10000000; // 0.25
        expected_results_imag[0] = 32'h08000000; // 0.125

        // FFT[1] = 0x00001000 = 0.125 + j0.0
        // K[1]   = 0x00001000 = 0.125 + j0.0
        // (0.125 + j0.0) * (0.125 + j0.0) = (0.015625 + j0.0)
        expected_results_real[1] = 32'h02000000; // 0.015625
        expected_results_imag[1] = 32'h00000000; // 0.0

        // FFT[2] = 0x40000000 = 0.0 + j0.5
        // K[2]   = 0x80002000 = 0.25 - j0.5
        // (0.0 + j0.5) * (0.25 - j0.5) = (0.25 + j0.125)
        expected_results_real[2] = 32'h10000000; // 0.25
        expected_results_imag[2] = 32'h08000000; // 0.125

        // FFT[3] = 0x00002000 = 0.25 + j0.0
        // K[3]   = 0x00002000 = 0.25 + j0.0
        // (0.25 + j0.0) * (0.25 + j0.0) = (0.0625 + j0.0)
        expected_results_real[3] = 32'h08000000; // 0.0625
        expected_results_imag[3] = 32'h00000000; // 0.0

        // FFT[4] = 0x20000000 = 0.0 + j0.25
        // K[4]   = 0x00000000 = 0.0 + j0.0
        // (0.0 + j0.25) * (0.0 + j0.0) = (0.0 + j0.0)
        expected_results_real[4] = 32'h00000000; // 0.0
        expected_results_imag[4] = 32'h00000000; // 0.0

        // FFT[5] = 0xC0004000 = 0.5 - j0.5
        // K[5]   = 0x00004000 = 0.5 + j0.0
        // (0.5 - j0.5) * (0.5 + j0.0) = (0.25 - j0.25)
        expected_results_real[5] = 32'h10000000; // 0.25
        expected_results_imag[5] = 32'hF0000000; // -0.25

        // expected_results_real[4] = ... ; expected_results_imag[4] = ... ;
        // ...
        // expected_results_real[95] = ... ; expected_results_imag[95] = ... ;
        // For now, other expected values will default to 0 if not explicitly set.

        // Initialize signals
        reset = 1'b1;
        start_ewm_process_tb = 1'b0;
        output_count = 0;
        errors = 0;

        #(CLK_PERIOD * 5);
        reset = 1'b0; // Release reset for DUT and SRAMs
        #(CLK_PERIOD * 2);
        $display("[%0t ns] Reset released.", $time);

        // Start EWM process
        start_ewm_process_tb = 1'b1;
        @(posedge clk);
        start_ewm_process_tb = 1'b0;
        $display("[%0t ns] EWM process started.", $time);

        // Monitor outputs
        fork
            begin : monitor_outputs_proc
                while (output_count < NUM_OUTPUTS_EXPECTED && !ewm_overall_done_dut) begin
                    @(posedge clk);
                    if (ewm_data_out_valid_dut) begin
                        $display("[%0t ns] EWM Output %0d: Real=0x%h (%d), Imag=0x%h (%d)",
                                 $time, output_count,
                                 ewm_result_real_out_dut, ewm_result_real_out_dut,
                                 ewm_result_imag_out_dut, ewm_result_imag_out_dut);

                        // Check against expected values if populated
                        if (output_count < 4) begin // Only check the first 4 for this example
                            if (ewm_result_real_out_dut !== expected_results_real[output_count] ||
                                ewm_result_imag_out_dut !== expected_results_imag[output_count]) begin
                                $error("Mismatch for output %0d! Expected R=0x%h (%d), I=0x%h (%d). Got R=0x%h (%d), I=0x%h (%d)",
                                       output_count,
                                       expected_results_real[output_count], expected_results_real[output_count],
                                       expected_results_imag[output_count], expected_results_imag[output_count],
                                       ewm_result_real_out_dut, ewm_result_real_out_dut,
                                       ewm_result_imag_out_dut, ewm_result_imag_out_dut);
                                errors = errors + 1;
                            end else begin
                                $display("Output %0d matches expected.", output_count);
                            end
                        end
                        output_count = output_count + 1;
                    end
                end
                if (ewm_overall_done_dut) begin
                    $display("[%0t ns] EWM overall done signal asserted.", $time);
                    if (output_count != NUM_OUTPUTS_EXPECTED) begin
                         $error("EWM done but received %0d outputs, expected %0d", output_count, NUM_OUTPUTS_EXPECTED);
                         errors = errors + 1;
                    end
                end
            end
            begin : timeout_proc // Timeout for overall EWM completion
                #(CLK_PERIOD * NUM_OUTPUTS_EXPECTED * 25); // Adjusted timeout (EWM takes ~9 cycles per output)
                if (!ewm_overall_done_dut) begin
                    $error("[%0t ns] TIMEOUT: EWM overall done not asserted!", $time);
                    errors = errors + 1;
                    disable monitor_outputs_proc;
                end
            end
        join

        #(CLK_PERIOD * 5);
        if (errors == 0 && ewm_overall_done_dut && output_count == NUM_OUTPUTS_EXPECTED) begin
            $display("[%0t ns] EWM Block Test: PASSED", $time);
        end else begin
            $display("[%0t ns] EWM Block Test: FAILED with %0d errors.", $time, errors);
        end
        $display("================================================");
        $display("[%0t ns] EWM Block Testbench Finished.", $time);
        $display("================================================");
        $finish;
    end

endmodule

