`timescale 1ns / 1ps

module mimo_controller #(
    parameter NUM_ANTENNAS = 4,
    parameter NUM_BEAMS    = 4
)(
    input wire clk,
    input wire rst_n,
    input wire start,

    output reg busy,
    output reg done,

    // =========================================================
    // BRAM ADDRESS CONTROL
    // =========================================================

    output reg [1:0] beam_index,
    output reg [1:0] antenna_index,

    // =========================================================
    // REGISTERED DATA FROM BRAM
    // =========================================================

    input wire signed [15:0] sample_real,
    input wire signed [15:0] sample_imag,

    input wire signed [15:0] weight_real,
    input wire signed [15:0] weight_imag,

    // =========================================================
    // OUTPUT BRAM WRITE INTERFACE
    // =========================================================

    output reg        output_write_enable,
    output reg [1:0]  output_write_beam,
    output reg signed [15:0] output_real,
    output reg signed [15:0] output_imag
);

    // =========================================================
    // STATES
    // =========================================================

    localparam STATE_IDLE  = 3'd0;
    localparam STATE_READ  = 3'd1;
    localparam STATE_ACCUM = 3'd2;
    localparam STATE_WRITE = 3'd3;
    localparam STATE_DONE  = 3'd4;

    reg [2:0] state;

    // =========================================================
    // SINGLE ACCUMULATOR
    // =========================================================

    reg signed [63:0] accumulator_real;
    reg signed [63:0] accumulator_imag;

    // =========================================================
    // COMPLEX MULTIPLICATION
    //
    // (xr + jxi)(wr + jwi)
    //
    // real = xr*wr - xi*wi
    // imag = xr*wi + xi*wr
    // =========================================================

    wire signed [31:0] mult_rr;
    wire signed [31:0] mult_ii;
    wire signed [31:0] mult_ri;
    wire signed [31:0] mult_ir;

    assign mult_rr =
        $signed(sample_real) * $signed(weight_real);

    assign mult_ii =
        $signed(sample_imag) * $signed(weight_imag);

    assign mult_ri =
        $signed(sample_real) * $signed(weight_imag);

    assign mult_ir =
        $signed(sample_imag) * $signed(weight_real);

    wire signed [63:0] product_real;
    wire signed [63:0] product_imag;

    assign product_real =
        $signed(mult_rr) - $signed(mult_ii);

    assign product_imag =
        $signed(mult_ri) + $signed(mult_ir);

    // =========================================================
    // NEXT ACCUMULATED VALUE
    // =========================================================

    wire signed [63:0] next_accumulator_real;
    wire signed [63:0] next_accumulator_imag;

    assign next_accumulator_real =
        accumulator_real + product_real;

    assign next_accumulator_imag =
        accumulator_imag + product_imag;

    // =========================================================
    // FSM
    // =========================================================

    always @(posedge clk) begin

        if (!rst_n) begin

            state <= STATE_IDLE;

            busy <= 1'b0;
            done <= 1'b0;

            beam_index <= 2'd0;
            antenna_index <= 2'd0;

            accumulator_real <= 64'sd0;
            accumulator_imag <= 64'sd0;

            output_write_enable <= 1'b0;
            output_write_beam <= 2'd0;

            output_real <= 16'sd0;
            output_imag <= 16'sd0;

        end
        else begin

            // -------------------------------------------------
            // DEFAULTS
            // -------------------------------------------------

            done <= 1'b0;
            output_write_enable <= 1'b0;

            case (state)

                // =============================================
                // IDLE
                // =============================================

                STATE_IDLE: begin

                    busy <= 1'b0;

                    if (start) begin

                        busy <= 1'b1;

                        beam_index <= 2'd0;
                        antenna_index <= 2'd0;

                        accumulator_real <= 64'sd0;
                        accumulator_imag <= 64'sd0;

                        state <= STATE_READ;

                    end

                end

                // =============================================
                // READ
                //
                // Address is presented to synchronous BRAM.
                // BRAM data becomes valid after this clock edge.
                // =============================================

                STATE_READ: begin

                    busy <= 1'b1;

                    state <= STATE_ACCUM;

                end

                // =============================================
                // ACCUMULATE
                //
                // At this point sample_real/sample_imag and
                // weight_real/weight_imag correspond to the
                // requested antenna/beam.
                // =============================================

                STATE_ACCUM: begin

                    busy <= 1'b1;

                    accumulator_real <= next_accumulator_real;
                    accumulator_imag <= next_accumulator_imag;

                    if (antenna_index == NUM_ANTENNAS-1) begin

                        // The final accumulated value has now
                        // been calculated and stored.

                        state <= STATE_WRITE;

                    end
                    else begin

                        antenna_index <= antenna_index + 1'b1;

                        state <= STATE_READ;

                    end

                end

                // =============================================
                // WRITE RESULT
                // =============================================

                STATE_WRITE: begin

                    busy <= 1'b1;

                    output_write_enable <= 1'b1;
                    output_write_beam <= beam_index;

                    // The accumulator already contains the
                    // complete result for this beam.
                    output_real <= accumulator_real[15:0];
                    output_imag <= accumulator_imag[15:0];

                    if (beam_index == NUM_BEAMS-1) begin

                        state <= STATE_DONE;

                    end
                    else begin

                        beam_index <= beam_index + 1'b1;
                        antenna_index <= 2'd0;

                        accumulator_real <= 64'sd0;
                        accumulator_imag <= 64'sd0;

                        state <= STATE_READ;

                    end

                end

                // =============================================
                // DONE
                // =============================================

                STATE_DONE: begin

                    busy <= 1'b0;
                    done <= 1'b1;

                    state <= STATE_IDLE;

                end

                default: begin

                    state <= STATE_IDLE;

                    busy <= 1'b0;
                    done <= 1'b0;

                end

            endcase

        end

    end

endmodule