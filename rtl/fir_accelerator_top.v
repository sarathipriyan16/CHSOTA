`timescale 1ns / 1ps

module fir_accelerator_top #(
    parameter NUM_TAPS    = 32,
    parameter NUM_SAMPLES = 256
)(
    input wire clk,
    input wire rst_n,

    // =========================================================
    // CONTROL
    // =========================================================

    input wire start,

    output wire busy,
    output wire done,

    // =========================================================
    // INPUT SAMPLE BRAM WRITE
    // =========================================================

    input wire sample_write_enable,
    input wire [11:0] sample_write_address,
    input wire signed [31:0] sample_write_data,

    // =========================================================
    // COEFFICIENT BRAM WRITE
    // =========================================================

    input wire coefficient_write_enable,
    input wire [9:0] coefficient_write_address,
    input wire signed [31:0] coefficient_write_data,

    // =========================================================
    // OUTPUT BRAM READ
    // =========================================================

    input wire output_read_enable,
    input wire [11:0] output_read_address,
    output wire signed [63:0] output_read_data
);

    // =========================================================
    // SAMPLE BRAM READ CONNECTIONS
    // =========================================================

    wire sample_read_enable;

    wire [11:0] sample_read_address;

    wire signed [31:0] sample_read_data;

    // =========================================================
    // COEFFICIENT BRAM READ CONNECTIONS
    // =========================================================

    wire coefficient_read_enable;

    wire [9:0] coefficient_read_address;

    wire signed [31:0] coefficient_read_data;

    // =========================================================
    // OUTPUT BRAM WRITE CONNECTIONS
    // =========================================================

    wire output_write_enable;

    wire [11:0] output_write_address;

    wire signed [63:0] output_write_data;

    // =========================================================
    // MAC CONNECTIONS
    // =========================================================

    wire signed [63:0] mac_accumulator_in;

    wire signed [63:0] mac_product;

    wire signed [63:0] mac_scaled_product;

    wire signed [63:0] mac_accumulator_out;


    // =========================================================
    // INPUT SAMPLE BRAM
    //
    // 4096 × 32-bit
    // =========================================================

    fir_input_buffer #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(12),
        .DEPTH(4096)
    ) u_input_buffer (

        .clk(clk),
        .rst_n(rst_n),

        .write_enable(
            sample_write_enable
        ),

        .write_address(
            sample_write_address
        ),

        .write_data(
            sample_write_data
        ),

        .read_enable(
            sample_read_enable
        ),

        .read_address(
            sample_read_address
        ),

        .read_data(
            sample_read_data
        )

    );


    // =========================================================
    // COEFFICIENT BRAM
    //
    // 1024 × 32-bit
    // =========================================================

    fir_coefficient_buffer #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(10),
        .DEPTH(1024)
    ) u_coefficient_buffer (

        .clk(clk),
        .rst_n(rst_n),

        .write_enable(
            coefficient_write_enable
        ),

        .write_address(
            coefficient_write_address
        ),

        .write_data(
            coefficient_write_data
        ),

        .read_enable(
            coefficient_read_enable
        ),

        .read_address(
            coefficient_read_address
        ),

        .read_data(
            coefficient_read_data
        )

    );


    // =========================================================
    // OUTPUT BRAM
    //
    // 4096 × 64-bit
    // =========================================================

    fir_output_buffer #(
        .DATA_WIDTH(64),
        .ADDR_WIDTH(12),
        .DEPTH(4096)
    ) u_output_buffer (

        .clk(clk),
        .rst_n(rst_n),

        .write_enable(
            output_write_enable
        ),

        .write_address(
            output_write_address
        ),

        .write_data(
            output_write_data
        ),

        .read_enable(
            output_read_enable
        ),

        .read_address(
            output_read_address
        ),

        .read_data(
            output_read_data
        )

    );


    // =========================================================
    // FIR MAC ENGINE
    // =========================================================

    fir_mac_engine #(
        .SAMPLE_WIDTH(32),
        .COEFF_WIDTH(32),
        .ACC_WIDTH(64)
    ) u_mac_engine (

        .sample_data(
            sample_read_data
        ),

        .coefficient_data(
            coefficient_read_data
        ),

        .accumulator_in(
            mac_accumulator_in
        ),

        .product(
            mac_product
        ),

        .scaled_product(
            mac_scaled_product
        ),

        .accumulator_out(
            mac_accumulator_out
        )

    );


    // =========================================================
    // FIR CONTROLLER
    // =========================================================

    fir_controller #(
        .NUM_TAPS(NUM_TAPS),
        .NUM_SAMPLES(NUM_SAMPLES),
        .ADDR_WIDTH(12),
        .COEFF_ADDR_WIDTH(10),
        .ACC_WIDTH(64)
    ) u_fir_controller (

        .clk(clk),
        .rst_n(rst_n),

        .start(start),

        .busy(busy),
        .done(done),

        // -----------------------------------------------------
        // SAMPLE BRAM
        // -----------------------------------------------------

        .sample_read_enable(
            sample_read_enable
        ),

        .sample_read_address(
            sample_read_address
        ),

        .sample_read_data(
            sample_read_data
        ),

        // -----------------------------------------------------
        // COEFFICIENT BRAM
        // -----------------------------------------------------

        .coefficient_read_enable(
            coefficient_read_enable
        ),

        .coefficient_read_address(
            coefficient_read_address
        ),

        .coefficient_read_data(
            coefficient_read_data
        ),

        // -----------------------------------------------------
        // MAC
        // -----------------------------------------------------

        .mac_accumulator_in(
            mac_accumulator_in
        ),

        .mac_accumulator_out(
            mac_accumulator_out
        ),

        // -----------------------------------------------------
        // OUTPUT BRAM
        // -----------------------------------------------------

        .output_write_enable(
            output_write_enable
        ),

        .output_write_address(
            output_write_address
        ),

        .output_write_data(
            output_write_data
        )

    );

endmodule