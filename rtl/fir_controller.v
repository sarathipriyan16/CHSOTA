`timescale 1ns / 1ps

module fir_controller #(
    parameter NUM_TAPS         = 32,
    parameter NUM_SAMPLES      = 256,
    parameter ADDR_WIDTH       = 12,
    parameter COEFF_ADDR_WIDTH = 10,
    parameter ACC_WIDTH        = 64
)(
    input wire clk,
    input wire rst_n,

    // =========================================================
    // CONTROL
    // =========================================================

    input wire start,
    output reg busy,
    output reg done,

    // =========================================================
    // SAMPLE BRAM READ
    // =========================================================

    output reg sample_read_enable,
    output reg [ADDR_WIDTH-1:0] sample_read_address,
    input wire signed [31:0] sample_read_data,

    // =========================================================
    // COEFFICIENT BRAM READ
    // =========================================================

    output reg coefficient_read_enable,
    output reg [COEFF_ADDR_WIDTH-1:0] coefficient_read_address,
    input wire signed [31:0] coefficient_read_data,

    // =========================================================
    // MAC
    // =========================================================

    output wire signed [ACC_WIDTH-1:0] mac_accumulator_in,

    input wire signed [ACC_WIDTH-1:0] mac_accumulator_out,

    // =========================================================
    // OUTPUT BRAM WRITE
    // =========================================================

    output reg output_write_enable,
    output reg [ADDR_WIDTH-1:0] output_write_address,
    output reg signed [ACC_WIDTH-1:0] output_write_data
);

    // =========================================================
    // STATES
    // =========================================================

    localparam STATE_IDLE   = 3'd0;
    localparam STATE_READ   = 3'd1;
    localparam STATE_WAIT   = 3'd2;
    localparam STATE_MAC    = 3'd3;
    localparam STATE_WRITE  = 3'd4;
    localparam STATE_FINISH = 3'd5;

    reg [2:0] state;

    // =========================================================
    // COUNTERS
    // =========================================================

    reg [ADDR_WIDTH-1:0] output_index;

    reg [COEFF_ADDR_WIDTH-1:0] tap_index;

    // =========================================================
    // ACCUMULATOR
    // =========================================================

    reg signed [ACC_WIDTH-1:0] accumulator;

    assign mac_accumulator_in = accumulator;

    // =========================================================
    // SAMPLE ADDRESS
    //
    // x[n-k]
    //
    // Circular addressing
    // =========================================================

    reg [ADDR_WIDTH-1:0] calculated_sample_address;

    always @(*) begin

        if (output_index >= tap_index) begin

            calculated_sample_address =
                output_index - tap_index;

        end
        else begin

            calculated_sample_address =
                output_index +
                NUM_SAMPLES -
                tap_index;

        end

    end

    // =========================================================
    // FSM
    // =========================================================

    always @(posedge clk) begin

        if (!rst_n) begin

            state <= STATE_IDLE;

            busy <= 1'b0;
            done <= 1'b0;

            output_index <= 0;
            tap_index <= 0;

            accumulator <= 0;

            sample_read_enable <= 1'b0;
            sample_read_address <= 0;

            coefficient_read_enable <= 1'b0;
            coefficient_read_address <= 0;

            output_write_enable <= 1'b0;
            output_write_address <= 0;
            output_write_data <= 0;

        end
        else begin

            // =================================================
            // DEFAULT CONTROL SIGNALS
            // =================================================

            done <= 1'b0;

            sample_read_enable <= 1'b0;
            coefficient_read_enable <= 1'b0;
            output_write_enable <= 1'b0;

            // =================================================
            // STATE MACHINE
            // =================================================

            case (state)

                // =================================================
                // IDLE
                // =================================================

                STATE_IDLE: begin

                    busy <= 1'b0;

                    if (start) begin

                        busy <= 1'b1;

                        output_index <= 0;
                        tap_index <= 0;

                        accumulator <= 0;

                        state <= STATE_READ;

                    end

                end

                // =================================================
                // READ
                //
                // Issue synchronous BRAM reads.
                // =================================================

                STATE_READ: begin

                    busy <= 1'b1;

                    sample_read_enable <= 1'b1;

                    sample_read_address <=
                        calculated_sample_address;

                    coefficient_read_enable <= 1'b1;

                    coefficient_read_address <=
                        tap_index;

                    // IMPORTANT:
                    // BRAM data becomes valid AFTER this clock.
                    //
                    // Therefore we MUST NOT perform the MAC yet.

                    state <= STATE_WAIT;

                end

                // =================================================
                // WAIT
                //
                // One complete clock is allowed for the
                // synchronous BRAM outputs to become valid.
                // =================================================

                STATE_WAIT: begin

                    busy <= 1'b1;

                    state <= STATE_MAC;

                end

                // =================================================
                // MAC
                //
                // sample_read_data and coefficient_read_data
                // are now valid.
                // =================================================

                STATE_MAC: begin

                    busy <= 1'b1;

                    accumulator <=
                        mac_accumulator_out;

                    if (tap_index == NUM_TAPS - 1) begin

                        state <= STATE_WRITE;

                    end
                    else begin

                        tap_index <=
                            tap_index + 1'b1;

                        state <= STATE_READ;

                    end

                end

                // =================================================
                // WRITE
                // =================================================

                STATE_WRITE: begin

                    busy <= 1'b1;

                    output_write_enable <= 1'b1;

                    output_write_address <=
                        output_index;

                    output_write_data <=
                        accumulator;

                    if (output_index == NUM_SAMPLES - 1) begin

                        state <= STATE_FINISH;

                    end
                    else begin

                        output_index <=
                            output_index + 1'b1;

                        tap_index <= 0;

                        accumulator <= 0;

                        state <= STATE_READ;

                    end

                end

                // =================================================
                // FINISH
                // =================================================

                STATE_FINISH: begin

                    busy <= 1'b0;

                    done <= 1'b1;

                    state <= STATE_IDLE;

                end

                // =================================================
                // SAFETY
                // =================================================

                default: begin

                    state <= STATE_IDLE;

                    busy <= 1'b0;
                    done <= 1'b0;

                    output_index <= 0;
                    tap_index <= 0;

                    accumulator <= 0;

                end

            endcase

        end

    end

endmodule