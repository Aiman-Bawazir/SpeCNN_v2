`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/03/2025 04:37:29 PM
// Design Name: 
// Module Name: tb_sram_sync_single_port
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

module tb_sram_sync_single_port;

    // Parameters
    localparam DATA_WIDTH = 16;
    localparam ADDR_WIDTH = 3; // 8 locations
    localparam DEPTH = 1 << ADDR_WIDTH;

    // DUT signals
    reg clk;
    reg reset;
    reg write_enable;
    reg read_enable;
    reg [ADDR_WIDTH-1:0] address;
    reg [DATA_WIDTH-1:0] data_in;
    wire [DATA_WIDTH-1:0] data_out;

    // Instantiate DUT
    sram_sync_single_port #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .write_enable(write_enable),
        .read_enable(read_enable),
        .address(address),
        .data_in(data_in),
        .data_out(data_out)
    );

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk; // 10 ns clock period

    // Test sequence
    initial begin
        // Init
        reset = 1;
        write_enable = 0;
        read_enable = 0;
        address = 0;
        data_in = 0;

        // Apply reset for one clock cycle
        @(posedge clk);
        reset = 0;

        // Write to addresses 0 to 3
        @(posedge clk);
        write_enable = 1;
        data_in = 16'hAAAA; address = 3'd0;
        @(posedge clk);
        data_in = 16'hBBBB; address = 3'd1;
        @(posedge clk);
        data_in = 16'hCCCC; address = 3'd2;
        @(posedge clk);
        data_in = 16'hDDDD; address = 3'd3;
        @(posedge clk);
        write_enable = 0;

        // Wait before reading
        #10;

        // Read from address 0
        @(posedge clk);
        read_enable = 1;
        address = 3'd0;
        @(posedge clk); $display("Read from 0: %h (Expected: AAAA)", data_out);

        // Read from address 1
        @(posedge clk);
        address = 3'd1;
        @(posedge clk); $display("Read from 1: %h (Expected: BBBB)", data_out);

        // Read from address 2
        @(posedge clk);
        address = 3'd2;
        @(posedge clk); $display("Read from 2: %h (Expected: CCCC)", data_out);

        // Read from address 3
        @(posedge clk);
        address = 3'd3;
        @(posedge clk); $display("Read from 3: %h (Expected: DDDD)", data_out);

        // Done
        @(posedge clk);
        read_enable = 0;

        #20;
        $finish;
    end

endmodule


