`timescale 1ns / 1ps

module fft_accelerator #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 11
)(
    input  wire        clk,
    input  wire        rst_n,

    // =========================================================
    // CONTROL
    // =========================================================

    input  wire        start,
    output reg         busy,
    output reg         done,

    // =========================================================
    // INPUT BUFFER INTERFACE
    //
    // [31:16] = Real
    // [15:0]  = Imaginary
    // =========================================================

    input  wire [3:0]  input_symbol,
    input  wire [10:0] input_sample,
    input  wire [31:0] input_data,
    input  wire        input_write_enable,

    // =========================================================
    // OUTPUT BUFFER INTERFACE
    // =========================================================

    input  wire [3:0]  output_symbol,
    input  wire [10:0] output_sample,
    input  wire        output_read_enable,
    output wire [31:0] output_data,

    // =========================================================
    // FFT / IFFT
    // =========================================================

    input wire ifft_enable
);

    // =========================================================
    // FFT CONSTANTS
    // =========================================================

    localparam integer NUM_STAGES     = 11;
    localparam integer BUTTERFLIES    = 1024;

    // =========================================================
    // FSM STATES
    // =========================================================

    localparam [3:0]
        ST_IDLE        = 4'd0,
        ST_READ_REQ    = 4'd1,
        ST_READ_WAIT   = 4'd2,
        ST_EXECUTE     = 4'd3,
        ST_WRITE_0     = 4'd4,
        ST_WRITE_1     = 4'd5,
        ST_NEXT        = 4'd6,
        ST_DONE        = 4'd7;

    reg [3:0] state;

    // =========================================================
    // FFT COUNTERS
    // =========================================================

    reg [3:0]  stage;
    reg [10:0] butterfly_count;

    // =========================================================
    // LATCHED INPUT SYMBOL
    // =========================================================

    reg [3:0] frame_symbol;

    // =========================================================
    // ADDRESS GENERATOR
    // =========================================================

    wire [10:0] input_address;
    wire [10:0] address_a;
    wire [10:0] address_b;
    wire [9:0]  twiddle_address;

    address_generator u_address_generator (
        .clk             (clk),
        .rst_n           (rst_n),
        .stage           (stage),
        .butterfly_index (butterfly_count),
        .enable          (busy),

        .input_address   (input_address),
        .address_a       (address_a),
        .address_b       (address_b),
        .twiddle_address (twiddle_address)
    );

    // =========================================================
    // INPUT BUFFER
    // =========================================================

    wire [31:0] input_data_a;
    wire [31:0] input_data_b;

    reg input_read_a_enable;
    reg input_read_b_enable;

    input_buffer u_input_buffer (
        .clk             (clk),
        .rst_n           (rst_n),

        // Write interface
        .write_enable    (input_write_enable),
        .write_symbol    (input_symbol),
        .write_sample    (input_sample),
        .write_data      (input_data),

        // Read A
        .read_a_enable  (input_read_a_enable),
        .read_a_symbol  (frame_symbol),
        .read_a_sample  (address_a),
        .read_a_data    (input_data_a),

        // Read B
        .read_b_enable  (input_read_b_enable),
        .read_b_symbol  (frame_symbol),
        .read_b_sample  (address_b),
        .read_b_data    (input_data_b)
    );

    // =========================================================
    // STAGE BUFFER A
    // =========================================================

    wire [31:0] stage_a_data_a;
    wire [31:0] stage_a_data_b;

    reg stage_a_read_a_enable;
    reg stage_a_read_b_enable;

    reg [10:0] stage_a_read_a_addr;
    reg [10:0] stage_a_read_b_addr;

    reg stage_a_write_enable;
    reg [10:0] stage_a_write_addr;
    reg [31:0] stage_a_write_data;

    stage_buffer_a u_stage_buffer_a (
        .clk             (clk),
        .rst_n           (rst_n),

        // Write
        .write_enable    (stage_a_write_enable),
        .write_addr      (stage_a_write_addr),
        .write_data      (stage_a_write_data),

        // Read A
        .read_a_enable   (stage_a_read_a_enable),
        .read_a_addr     (stage_a_read_a_addr),
        .read_a_data     (stage_a_data_a),

        // Read B
        .read_b_enable   (stage_a_read_b_enable),
        .read_b_addr     (stage_a_read_b_addr),
        .read_b_data     (stage_a_data_b)
    );

    // =========================================================
    // STAGE BUFFER B
    // =========================================================

    wire [31:0] stage_b_data_a;
    wire [31:0] stage_b_data_b;

    reg stage_b_read_a_enable;
    reg stage_b_read_b_enable;

    reg [10:0] stage_b_read_a_addr;
    reg [10:0] stage_b_read_b_addr;

    reg stage_b_write_enable;
    reg [10:0] stage_b_write_addr;
    reg [31:0] stage_b_write_data;

    stage_buffer_b u_stage_buffer_b (
        .clk             (clk),
        .rst_n           (rst_n),

        // Write
        .write_enable    (stage_b_write_enable),
        .write_addr      (stage_b_write_addr),
        .write_data      (stage_b_write_data),

        // Read A
        .read_a_enable   (stage_b_read_a_enable),
        .read_a_addr     (stage_b_read_a_addr),
        .read_a_data     (stage_b_data_a),

        // Read B
        .read_b_enable   (stage_b_read_b_enable),
        .read_b_addr     (stage_b_read_b_addr),
        .read_b_data     (stage_b_data_b)
    );

    // =========================================================
    // TWIDDLE ROM
    // =========================================================

    wire signed [15:0] twiddle_real;
    wire signed [15:0] twiddle_imag;

    twiddle_rom u_twiddle_rom (
        .clk          (clk),
        .ifft_enable  (ifft_enable),
        .addr         (twiddle_address),
        .twiddle_real (twiddle_real),
        .twiddle_imag (twiddle_imag)
    );

    // =========================================================
    // OPERAND REGISTERS
    // =========================================================

    reg signed [35:0] x_real;
    reg signed [35:0] x_imag;

    reg signed [35:0] y_real;
    reg signed [35:0] y_imag;

    reg signed [15:0] twiddle_real_reg;
    reg signed [15:0] twiddle_imag_reg;

    // =========================================================
    // ADDRESS REGISTERS
    //
    // IMPORTANT:
    // Address generator may change during the following cycles.
    // Therefore we latch the butterfly addresses.
    // =========================================================

    reg [10:0] address_a_reg;
    reg [10:0] address_b_reg;

    // =========================================================
    // BUTTERFLY
    // =========================================================

    wire signed [35:0] butterfly_out0_real;
    wire signed [35:0] butterfly_out0_imag;

    wire signed [35:0] butterfly_out1_real;
    wire signed [35:0] butterfly_out1_imag;

    butterfly_unit u_butterfly (
        .x_real       (x_real),
        .x_imag       (x_imag),

        .y_real       (y_real),
        .y_imag       (y_imag),

        .twiddle_real (twiddle_real_reg),
        .twiddle_imag (twiddle_imag_reg),

        .scale_enable (1'b0),

        .out0_real    (butterfly_out0_real),
        .out0_imag    (butterfly_out0_imag),

        .out1_real    (butterfly_out1_real),
        .out1_imag    (butterfly_out1_imag)
    );

    // =========================================================
    // PACK BUTTERFLY OUTPUTS
    //
    // Storage format:
    // [31:16] = Real
    // [15:0]  = Imag
    // =========================================================

    wire [31:0] butterfly_result_0;
    wire [31:0] butterfly_result_1;

    assign butterfly_result_0 = {
        butterfly_out0_real[15:0],
        butterfly_out0_imag[15:0]
    };

    assign butterfly_result_1 = {
        butterfly_out1_real[15:0],
        butterfly_out1_imag[15:0]
    };

    // =========================================================
    // OUTPUT BUFFER
    // =========================================================

    reg output_write_enable;
    reg [3:0] output_write_symbol;
    reg [10:0] output_write_sample;
    reg [31:0] output_write_data;

    wire [31:0] output_buffer_data;

    output_buffer u_output_buffer (
        .clk             (clk),
        .rst_n           (rst_n),

        .write_enable    (output_write_enable),
        .write_symbol    (output_write_symbol),
        .write_sample    (output_write_sample),
        .write_data      (output_write_data),

        .read_enable     (output_read_enable),
        .read_symbol     (output_symbol),
        .read_sample     (output_sample),

        .read_data       (output_buffer_data)
    );

    assign output_data = output_buffer_data;

    // =========================================================
    // CONTROL SIGNAL GENERATION
    //
    // These are combinational so that the memory sees the
    // correct write enable/address/data at the active clock edge.
    // =========================================================

    always @(*) begin

        // -----------------------------------------------------
        // Defaults
        // -----------------------------------------------------

        input_read_a_enable = 1'b0;
        input_read_b_enable = 1'b0;

        stage_a_read_a_enable = 1'b0;
        stage_a_read_b_enable = 1'b0;

        stage_b_read_a_enable = 1'b0;
        stage_b_read_b_enable = 1'b0;

        stage_a_write_enable = 1'b0;
        stage_b_write_enable = 1'b0;

        output_write_enable = 1'b0;

        stage_a_write_addr = address_a_reg;
        stage_b_write_addr = address_a_reg;

        stage_a_write_data = butterfly_result_0;
        stage_b_write_data = butterfly_result_0;

        output_write_symbol = frame_symbol;
        output_write_sample = address_a_reg;
        output_write_data = butterfly_result_0;

        // -----------------------------------------------------
        // READ REQUEST
        // -----------------------------------------------------

        if (state == ST_READ_REQ) begin

            // ---------------------------------------------
            // Stage 0:
            // Input buffer → Stage A
            // ---------------------------------------------

            if (stage == 4'd0) begin

                input_read_a_enable = 1'b1;
                input_read_b_enable = 1'b1;

            end

            // ---------------------------------------------
            // Odd stage:
            // Stage A → Stage B
            // ---------------------------------------------

            else if (stage[0] == 1'b1) begin

                stage_a_read_a_enable = 1'b1;
                stage_a_read_b_enable = 1'b1;

                stage_a_read_a_addr = address_a;
                stage_a_read_b_addr = address_b;

            end

            // ---------------------------------------------
            // Even stage:
            // Stage B → Stage A
            // ---------------------------------------------

            else begin

                stage_b_read_a_enable = 1'b1;
                stage_b_read_b_enable = 1'b1;

                stage_b_read_a_addr = address_a;
                stage_b_read_b_addr = address_b;

            end

        end

        // -----------------------------------------------------
        // WRITE RESULT 0
        // -----------------------------------------------------

        else if (state == ST_WRITE_0) begin

            // ---------------------------------------------
            // Stage 0 → Stage A
            // ---------------------------------------------

            if (stage == 4'd0) begin

                stage_a_write_enable = 1'b1;

                stage_a_write_addr = address_a_reg;
                stage_a_write_data = butterfly_result_0;

            end

            // ---------------------------------------------
            // Odd stage: A → B
            // ---------------------------------------------

            else if (stage[0] == 1'b1) begin

                stage_b_write_enable = 1'b1;

                stage_b_write_addr = address_a_reg;
                stage_b_write_data = butterfly_result_0;

            end

            // ---------------------------------------------
            // Even stage except final: B → A
            // ---------------------------------------------

            else if (stage != 4'd10) begin

                stage_a_write_enable = 1'b1;

                stage_a_write_addr = address_a_reg;
                stage_a_write_data = butterfly_result_0;

            end

            // ---------------------------------------------
            // Final stage
            // B → output
            // ---------------------------------------------

            else begin

                output_write_enable = 1'b1;

                output_write_symbol = frame_symbol;
                output_write_sample = address_a_reg;
                output_write_data = butterfly_result_0;

            end

        end

        // -----------------------------------------------------
        // WRITE RESULT 1
        // -----------------------------------------------------

        else if (state == ST_WRITE_1) begin

            // ---------------------------------------------
            // Stage 0 → Stage A
            // ---------------------------------------------

            if (stage == 4'd0) begin

                stage_a_write_enable = 1'b1;

                stage_a_write_addr = address_b_reg;
                stage_a_write_data = butterfly_result_1;

            end

            // ---------------------------------------------
            // Odd stage: A → B
            // ---------------------------------------------

            else if (stage[0] == 1'b1) begin

                stage_b_write_enable = 1'b1;

                stage_b_write_addr = address_b_reg;
                stage_b_write_data = butterfly_result_1;

            end

            // ---------------------------------------------
            // Even stage except final: B → A
            // ---------------------------------------------

            else if (stage != 4'd10) begin

                stage_a_write_enable = 1'b1;

                stage_a_write_addr = address_b_reg;
                stage_a_write_data = butterfly_result_1;

            end

            // ---------------------------------------------
            // Final stage
            // B → output
            // ---------------------------------------------

            else begin

                output_write_enable = 1'b1;

                output_write_symbol = frame_symbol;
                output_write_sample = address_b_reg;
                output_write_data = butterfly_result_1;

            end

        end

    end

    // =========================================================
    // OPERAND CAPTURE
    //
    // Memory outputs are synchronous. We capture them after
    // the read request has completed.
    // =========================================================

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            x_real <= 36'sd0;
            x_imag <= 36'sd0;

            y_real <= 36'sd0;
            y_imag <= 36'sd0;

            twiddle_real_reg <= 16'sd0;
            twiddle_imag_reg <= 16'sd0;

            address_a_reg <= 11'd0;
            address_b_reg <= 11'd0;

        end

        else begin

            if (state == ST_READ_REQ) begin

                // -----------------------------------------
                // Latch addresses
                // -----------------------------------------

                address_a_reg <= address_a;
                address_b_reg <= address_b;

            end

            // ---------------------------------------------
            // Capture synchronous memory outputs
            // ---------------------------------------------

            if (state == ST_READ_WAIT) begin

                // -----------------------------------------
                // Stage 0
                // -----------------------------------------

                if (stage == 4'd0) begin

                    x_real <= {
                        {20{input_data_a[31]}},
                        input_data_a[31:16]
                    };

                    x_imag <= {
                        {20{input_data_a[15]}},
                        input_data_a[15:0]
                    };

                    y_real <= {
                        {20{input_data_b[31]}},
                        input_data_b[31:16]
                    };

                    y_imag <= {
                        {20{input_data_b[15]}},
                        input_data_b[15:0]
                    };

                end

                // -----------------------------------------
                // Odd stage
                // -----------------------------------------

                else if (stage[0] == 1'b1) begin

                    x_real <= {
                        {20{stage_a_data_a[31]}},
                        stage_a_data_a[31:16]
                    };

                    x_imag <= {
                        {20{stage_a_data_a[15]}},
                        stage_a_data_a[15:0]
                    };

                    y_real <= {
                        {20{stage_a_data_b[31]}},
                        stage_a_data_b[31:16]
                    };

                    y_imag <= {
                        {20{stage_a_data_b[15]}},
                        stage_a_data_b[15:0]
                    };

                end

                // -----------------------------------------
                // Even stage
                // -----------------------------------------

                else begin

                    x_real <= {
                        {20{stage_b_data_a[31]}},
                        stage_b_data_a[31:16]
                    };

                    x_imag <= {
                        {20{stage_b_data_a[15]}},
                        stage_b_data_a[15:0]
                    };

                    y_real <= {
                        {20{stage_b_data_b[31]}},
                        stage_b_data_b[31:16]
                    };

                    y_imag <= {
                        {20{stage_b_data_b[15]}},
                        stage_b_data_b[15:0]
                    };

                end

                // -----------------------------------------
                // Twiddle
                // -----------------------------------------

                twiddle_real_reg <= twiddle_real;
                twiddle_imag_reg <= twiddle_imag;

            end

        end

    end

    // =========================================================
    // MAIN FSM
    // =========================================================

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state <= ST_IDLE;

            stage <= 4'd0;
            butterfly_count <= 11'd0;

            frame_symbol <= 4'd0;

            busy <= 1'b0;
            done <= 1'b0;

        end

        else begin

            // done is a one-clock pulse
            done <= 1'b0;

            case (state)

                // =================================================
                // IDLE
                // =================================================

                ST_IDLE: begin

                    busy <= 1'b0;

                    if (start) begin

                        busy <= 1'b1;

                        frame_symbol <= input_symbol;

                        stage <= 4'd0;

                        butterfly_count <= 11'd0;

                        state <= ST_READ_REQ;

                    end

                end

                // =================================================
                // REQUEST TWO OPERANDS
                // =================================================

                ST_READ_REQ: begin

                    state <= ST_READ_WAIT;

                end

                // =================================================
                // WAIT FOR SYNCHRONOUS MEMORY
                // =================================================

                ST_READ_WAIT: begin

                    state <= ST_EXECUTE;

                end

                // =================================================
                // EXECUTE BUTTERFLY
                // =================================================

                ST_EXECUTE: begin

                    /*
                     * Butterfly is combinational.
                     *
                     * x/y/twiddle have already been registered.
                     */

                    state <= ST_WRITE_0;

                end

                // =================================================
                // WRITE RESULT 0
                // =================================================

                ST_WRITE_0: begin

                    state <= ST_WRITE_1;

                end

                // =================================================
                // WRITE RESULT 1
                // =================================================

                ST_WRITE_1: begin

                    state <= ST_NEXT;

                end

                // =================================================
                // NEXT BUTTERFLY / NEXT STAGE
                // =================================================

                ST_NEXT: begin

                    // ---------------------------------------------
                    // Last butterfly of current stage
                    // ---------------------------------------------

                    if (butterfly_count == 11'd1023) begin

                        butterfly_count <= 11'd0;

                        // -----------------------------------------
                        // Last FFT stage
                        // -----------------------------------------

                        if (stage == 4'd10) begin

                            state <= ST_DONE;

                        end

                        // -----------------------------------------
                        // Move to next FFT stage
                        // -----------------------------------------

                        else begin

                            stage <= stage + 4'd1;

                            state <= ST_READ_REQ;

                        end

                    end

                    // ---------------------------------------------
                    // More butterflies in current stage
                    // ---------------------------------------------

                    else begin

                        butterfly_count <= butterfly_count + 11'd1;

                        state <= ST_READ_REQ;

                    end

                end

                // =================================================
                // COMPLETE
                // =================================================

                ST_DONE: begin

                    busy <= 1'b0;

                    done <= 1'b1;

                    state <= ST_IDLE;

                end

                // =================================================
                // SAFETY DEFAULT
                // =================================================

                default: begin

                    state <= ST_IDLE;

                    busy <= 1'b0;

                    done <= 1'b0;

                end

            endcase

        end

    end

endmodule