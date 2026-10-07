`timescale 1ns / 1ps

module mimo_output_buffer #(
    parameter NUM_BEAMS  = 4,
    parameter DATA_WIDTH = 16
)(
    input wire clk,
    input wire rst_n,

    // Write interface
    input wire write_enable,
    input wire [1:0] write_beam,

    input wire signed [DATA_WIDTH-1:0] write_real,
    input wire signed [DATA_WIDTH-1:0] write_imag,

    // Read interface
    input wire [1:0] read_beam,
    input wire read_enable,

    output reg [31:0] read_data
);

    // =========================================================
    // BRAM-BACKED OUTPUT MEMORY
    // =========================================================

    (* ram_style = "block" *)
    reg [31:0] mem [0:NUM_BEAMS-1];

    integer i;

    always @(posedge clk) begin

        if (!rst_n) begin

            read_data <= 32'd0;

            for (i = 0; i < NUM_BEAMS; i = i + 1) begin
                mem[i] <= 32'd0;
            end

        end
        else begin

            // -------------------------------------------------
            // WRITE RESULT
            // -------------------------------------------------

            if (write_enable) begin

                mem[write_beam] <= {
                    write_real,
                    write_imag
                };

            end

            // -------------------------------------------------
            // READ RESULT
            // -------------------------------------------------

            if (read_enable) begin
                read_data <= mem[read_beam];
            end

        end

    end

endmodule