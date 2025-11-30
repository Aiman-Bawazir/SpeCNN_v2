`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/04/2025 10:28:44 PM
// Design Name: 
// Module Name: tb_control_unit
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



module tb_control_unit;

    // Parameters
    localparam CLK_PERIOD = 10;
    localparam NUM_RAW_INPUTS = 16;
    localparam NUM_FFT_OUTPUT_PORTS = 16; // For real and for imag
    localparam KERNEL_LOAD_WORDS = 96; // Number of 32-bit words for kernel SRAM
    localparam NUM_EWM_OUTPUTS = 96;   // Number of complex outputs from EWM

    // Latency for mocked blocks
    localparam FFT_MOCK_LATENCY_CYCLES = 6;
    localparam EWM_MOCK_CYCLES_PER_OUTPUT = 9; // Approximate latency for one EWM output

    // Control Unit Inputs driven by Testbench
    reg clk;
    reg reset;
    reg top_start_tb;
    reg load_kernel_en_tb;
    reg [15:0] kernel_data_in_bus_tb;
    reg [6:0] kernel_load_addr_bus_tb;

    reg [15:0] raw_in_tb_0,  raw_in_tb_1,  raw_in_tb_2,  raw_in_tb_3;
    reg [15:0] raw_in_tb_4,  raw_in_tb_5,  raw_in_tb_6,  raw_in_tb_7;
    reg [15:0] raw_in_tb_8,  raw_in_tb_9,  raw_in_tb_10, raw_in_tb_11;
    reg [15:0] raw_in_tb_12, raw_in_tb_13, raw_in_tb_14, raw_in_tb_15;

    reg fft_overall_done_stim;

    reg signed [15:0] fft_out_r_stim [0:NUM_FFT_OUTPUT_PORTS-1];
    reg signed [15:0] fft_out_i_stim [0:NUM_FFT_OUTPUT_PORTS-1];

    reg ewm_overall_done_sig_stim;
    reg ewm_data_out_valid_sig_stim;
    reg signed [31:0] ewm_result_real_from_ewm_stim;
    reg signed [31:0] ewm_result_imag_from_ewm_stim;

    // Control Unit Outputs to be monitored
    wire fft_start_cmd_dut;
    wire [15:0] fft_din0_dut, fft_din1_dut, fft_din2_dut, fft_din3_dut;
    wire fft_sram_we_dut;
    wire [3:0] fft_sram_addr_dut;
    wire [31:0] fft_sram_data_out_dut;
    wire kernel_sram_we_dut;
    wire [6:0] kernel_sram_addr_dut;
    wire [31:0] kernel_sram_data_out_dut;
    wire ewm_start_cmd_dut;
    wire output_sram_we_dut;
    wire [6:0] output_sram_addr_dut;
    wire [63:0] output_sram_data_out_dut;
    wire top_layer_done_dut;

    // DUT Instantiation
    control_unit dut_cu (
        .clk(clk), .reset(reset),
        .top_start(top_start_tb), .load_kernel_en(load_kernel_en_tb),
        .kernel_data_in_bus(kernel_data_in_bus_tb), .kernel_load_addr_bus(kernel_load_addr_bus_tb),
        .raw_in_0(raw_in_tb_0),   .raw_in_1(raw_in_tb_1),   .raw_in_2(raw_in_tb_2),   .raw_in_3(raw_in_tb_3),
        .raw_in_4(raw_in_tb_4),   .raw_in_5(raw_in_tb_5),   .raw_in_6(raw_in_tb_6),   .raw_in_7(raw_in_tb_7),
        .raw_in_8(raw_in_tb_8),   .raw_in_9(raw_in_tb_9),   .raw_in_10(raw_in_tb_10), .raw_in_11(raw_in_tb_11),
        .raw_in_12(raw_in_tb_12), .raw_in_13(raw_in_tb_13), .raw_in_14(raw_in_tb_14), .raw_in_15(raw_in_tb_15),
        .fft_start_cmd(fft_start_cmd_dut), .fft_overall_done(fft_overall_done_stim),
        .fft_din0(fft_din0_dut), .fft_din1(fft_din1_dut), .fft_din2(fft_din2_dut), .fft_din3(fft_din3_dut),
        .fft_out_r0(fft_out_r_stim[0]),   .fft_out_r1(fft_out_r_stim[1]),   .fft_out_r2(fft_out_r_stim[2]),   .fft_out_r3(fft_out_r_stim[3]),
        .fft_out_r4(fft_out_r_stim[4]),   .fft_out_r5(fft_out_r_stim[5]),   .fft_out_r6(fft_out_r_stim[6]),   .fft_out_r7(fft_out_r_stim[7]),
        .fft_out_r8(fft_out_r_stim[8]),   .fft_out_r9(fft_out_r_stim[9]),   .fft_out_r10(fft_out_r_stim[10]), .fft_out_r11(fft_out_r_stim[11]),
        .fft_out_r12(fft_out_r_stim[12]), .fft_out_r13(fft_out_r_stim[13]), .fft_out_r14(fft_out_r_stim[14]), .fft_out_r15(fft_out_r_stim[15]),
        .fft_out_i0(fft_out_i_stim[0]),   .fft_out_i1(fft_out_i_stim[1]),   .fft_out_i2(fft_out_i_stim[2]),   .fft_out_i3(fft_out_i_stim[3]),
        .fft_out_i4(fft_out_i_stim[4]),   .fft_out_i5(fft_out_i_stim[5]),   .fft_out_i6(fft_out_i_stim[6]),   .fft_out_i7(fft_out_i_stim[7]),
        .fft_out_i8(fft_out_i_stim[8]),   .fft_out_i9(fft_out_i_stim[9]),   .fft_out_i10(fft_out_i_stim[10]), .fft_out_i11(fft_out_i_stim[11]),
        .fft_out_i12(fft_out_i_stim[12]), .fft_out_i13(fft_out_i_stim[13]), .fft_out_i14(fft_out_i_stim[14]), .fft_out_i15(fft_out_i_stim[15]),
        .fft_sram_we(fft_sram_we_dut), .fft_sram_addr(fft_sram_addr_dut), .fft_sram_data_out(fft_sram_data_out_dut),
        .kernel_sram_we(kernel_sram_we_dut), .kernel_sram_addr(kernel_sram_addr_dut), .kernel_sram_data_out(kernel_sram_data_out_dut),
        .ewm_start_cmd(ewm_start_cmd_dut), .ewm_overall_done_sig(ewm_overall_done_sig_stim),
        .ewm_data_out_valid_sig(ewm_data_out_valid_sig_stim),
        .ewm_result_real_from_ewm(ewm_result_real_from_ewm_stim), .ewm_result_imag_from_ewm(ewm_result_imag_from_ewm_stim),
        .output_sram_we(output_sram_we_dut), .output_sram_addr(output_sram_addr_dut), .output_sram_data_out(output_sram_data_out_dut),
        .top_layer_done(top_layer_done_dut)
    );

    // Clock generation
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    integer i;

    // Behavioral model for FFT done signal (Revised)
    reg fft_mock_busy;
    reg [2:0] fft_mock_latency_cnt; // For up to 2^3 - 1 = 7 cycles. FFT_MOCK_LATENCY_CYCLES = 6

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            fft_overall_done_stim <= 1'b0;
            fft_mock_busy         <= 1'b0;
            fft_mock_latency_cnt  <= 3'd0;
        end else begin
            if (fft_start_cmd_dut && !fft_mock_busy) begin // New start from CU
                fft_mock_busy         <= 1'b1;
                fft_mock_latency_cnt  <= 3'd0;
                fft_overall_done_stim <= 1'b0; // Ensure done is low when starting
            end else if (fft_mock_busy) begin
                if (fft_mock_latency_cnt == FFT_MOCK_LATENCY_CYCLES - 1) begin
                    fft_overall_done_stim <= 1'b1; // Assert done
                    fft_mock_busy         <= 1'b0; // Done with this FFT op
                    fft_mock_latency_cnt  <= 3'd0; // Reset counter
                end else begin
                    fft_overall_done_stim <= 1'b0; // Keep done low during processing
                    fft_mock_latency_cnt  <= fft_mock_latency_cnt + 1;
                end
            end else begin // Not busy and no new start
                fft_overall_done_stim <= 1'b0; // Ensure done stays low
            end
        end
    end

    // Behavioral model for EWM signals (Revised)
    reg ewm_mock_busy;
    reg [6:0] ewm_mock_output_count;         // Counts 0 to NUM_EWM_OUTPUTS-1 (0 to 95)
    reg [3:0] ewm_mock_cycle_count_per_output; // Counts up to EWM_MOCK_CYCLES_PER_OUTPUT

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            ewm_data_out_valid_sig_stim <= 1'b0;
            ewm_overall_done_sig_stim   <= 1'b0;
            ewm_result_real_from_ewm_stim <= 32'sd0;
            ewm_result_imag_from_ewm_stim <= 32'sd0;
            ewm_mock_busy                 <= 1'b0;
            ewm_mock_output_count         <= 7'd0;
            ewm_mock_cycle_count_per_output <= 4'd0;
        end else begin
            ewm_data_out_valid_sig_stim <= 1'b0; // Default to low, assert for one cycle when valid

            if (ewm_start_cmd_dut && !ewm_mock_busy) begin // New start from CU for EWM
                ewm_mock_busy                 <= 1'b1;
                ewm_mock_output_count         <= 7'd0;
                ewm_mock_cycle_count_per_output <= 4'd0;
                ewm_overall_done_sig_stim     <= 1'b0; // Ensure done is low at start
            end else if (ewm_mock_busy) begin
                if (ewm_mock_output_count < NUM_EWM_OUTPUTS) begin
                    if (ewm_mock_cycle_count_per_output == EWM_MOCK_CYCLES_PER_OUTPUT - 1) begin
                        ewm_data_out_valid_sig_stim   <= 1'b1; // Assert valid for one cycle
                        ewm_result_real_from_ewm_stim <= $signed(ewm_mock_output_count + 1000); // Mock data
                        ewm_result_imag_from_ewm_stim <= $signed(ewm_mock_output_count + 2000); // Mock data
                        ewm_mock_output_count         <= ewm_mock_output_count + 1;
                        ewm_mock_cycle_count_per_output <= 4'd0; // Reset for next output's latency
                    end else begin
                        ewm_mock_cycle_count_per_output <= ewm_mock_cycle_count_per_output + 1;
                    end
                end else begin // All NUM_EWM_OUTPUTS generated
                    if (!ewm_overall_done_sig_stim) begin // If done not yet asserted
                         ewm_overall_done_sig_stim <= 1'b1; // Assert done for one cycle
                    end else begin // Done was asserted in previous cycle
                         ewm_overall_done_sig_stim <= 1'b0; // De-assert done
                         ewm_mock_busy             <= 1'b0; // Finish EWM operation
                    end
                end
            end else begin // Not busy and no new start
                ewm_overall_done_sig_stim <= 1'b0; // Ensure EWM done stays low if idle
            end
        end
    end


    // Test Sequence
    initial begin
        $display("================================================");
        $display("[%0t ns] Starting Control Unit Testbench (Corrected Mock)...", $time);
        $display("================================================");

        reset = 1'b1;
        top_start_tb = 1'b0; load_kernel_en_tb = 1'b0;
        kernel_data_in_bus_tb = 16'sd0; kernel_load_addr_bus_tb = 7'd0;
        raw_in_tb_0=0; raw_in_tb_1=0; raw_in_tb_2=0; raw_in_tb_3=0; raw_in_tb_4=0; raw_in_tb_5=0; raw_in_tb_6=0; raw_in_tb_7=0;
        raw_in_tb_8=0; raw_in_tb_9=0; raw_in_tb_10=0;raw_in_tb_11=0;raw_in_tb_12=0;raw_in_tb_13=0;raw_in_tb_14=0;raw_in_tb_15=0;
        for (i=0; i<NUM_FFT_OUTPUT_PORTS; i=i+1) begin fft_out_r_stim[i]=0; fft_out_i_stim[i]=0; end

        #(CLK_PERIOD * 5); reset = 1'b0; #(CLK_PERIOD * 2);
        $display("[%0t ns] Reset Released.", $time);

        $display("[%0t ns] Test Case 1: Kernel Loading...", $time);
        load_kernel_en_tb = 1'b1;
        for (i = 0; i < KERNEL_LOAD_WORDS; i = i + 1) begin
            kernel_load_addr_bus_tb = i;
            kernel_data_in_bus_tb = $signed(i + 1); @(posedge clk); // LSB
            kernel_data_in_bus_tb = $signed(i + 1001); @(posedge clk); // MSB
        end
        load_kernel_en_tb = 1'b0;
        $display("[%0t ns] Kernel Loading Test Finished.", $time);
        #(CLK_PERIOD * 5);

        $display("[%0t ns] Test Case 2: Full Layer Processing...", $time);
        raw_in_tb_0=1; raw_in_tb_1=2; raw_in_tb_2=3; raw_in_tb_3=4;   raw_in_tb_4=5; raw_in_tb_5=6; raw_in_tb_6=7; raw_in_tb_7=8;
        raw_in_tb_8=9; raw_in_tb_9=10;raw_in_tb_10=11;raw_in_tb_11=12;raw_in_tb_12=13;raw_in_tb_13=14;raw_in_tb_14=15;raw_in_tb_15=16;
        for (i=0; i<NUM_FFT_OUTPUT_PORTS; i=i+1) begin fft_out_r_stim[i] = $signed(i*2); fft_out_i_stim[i] = $signed(i*2+1); end

        top_start_tb = 1'b1; @(posedge clk); top_start_tb = 1'b0;

        begin : wait_for_cu_done
            integer timeout_cu; timeout_cu = 0;
            while(!top_layer_done_dut && timeout_cu < (FFT_MOCK_LATENCY_CYCLES + 16 /*FFT Store*/ + NUM_EWM_OUTPUTS * EWM_MOCK_CYCLES_PER_OUTPUT + NUM_EWM_OUTPUTS /*Output Store*/ + 50 /*buffer*/ )) begin
                @(posedge clk);
                timeout_cu = timeout_cu + 1;
            end
            if(top_layer_done_dut) $display("[%0t ns] Control Unit Test: Layer processing DONE in %0d cycles.", $time, timeout_cu);
            else $error("[%0t ns] Control Unit Test: TIMEOUT for layer processing after %0d cycles.", $time, timeout_cu);
        end

        #(CLK_PERIOD * 10);
        $display("================================================");
        $display("[%0t ns] Control Unit Testbench Finished.", $time);
        $display("================================================");
        $finish;
    end
endmodule

