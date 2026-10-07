`timescale 1ns / 1ps

module tb_accelerator_design_top;

    // =========================================================
    // CLOCK
    // =========================================================

    reg clk;

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end


    // =========================================================
    // RESET
    // =========================================================

    reg rst_n;


    // =========================================================
    // MIMO SIGNALS
    // =========================================================

    reg mimo_start;

    wire mimo_busy;
    wire mimo_done;

    reg mimo_sample_write_enable;
    reg [1:0] mimo_sample_antenna;
    reg [31:0] mimo_sample_data;

    reg mimo_weight_write_enable;
    reg [1:0] mimo_weight_beam;
    reg [1:0] mimo_weight_antenna;
    reg [31:0] mimo_weight_data;

    reg mimo_output_read_enable;
    reg [1:0] mimo_output_beam;

    wire [31:0] mimo_output_data;


    // =========================================================
    // FIR SIGNALS
    // =========================================================

    reg fir_start;

    wire fir_busy;
    wire fir_done;

    reg fir_sample_write_enable;
    reg [11:0] fir_sample_write_address;
    reg signed [31:0] fir_sample_write_data;

    reg fir_coefficient_write_enable;
    reg [9:0] fir_coefficient_write_address;
    reg signed [31:0] fir_coefficient_write_data;

    reg fir_output_read_enable;
    reg [11:0] fir_output_read_address;

    wire signed [63:0] fir_output_read_data;


    // =========================================================
    // FFT SIGNALS
    // =========================================================

    reg fft_start;

    wire fft_busy;
    wire fft_done;

    reg [3:0] fft_input_symbol;
    reg [10:0] fft_input_sample;
    reg [31:0] fft_input_data;
    reg fft_input_write_enable;

    reg [3:0] fft_output_symbol;
    reg [10:0] fft_output_sample;
    reg fft_output_read_enable;

    wire [31:0] fft_output_data;

    reg fft_ifft_enable;


    // =========================================================
    // DEVICE UNDER TEST
    // =========================================================

    accelerator_design_top DUT (

        .clk(clk),
        .rst_n(rst_n),

        // =====================================================
        // MIMO
        // =====================================================

        .mimo_start(mimo_start),
        .mimo_busy(mimo_busy),
        .mimo_done(mimo_done),

        .mimo_sample_write_enable(
            mimo_sample_write_enable
        ),

        .mimo_sample_antenna(
            mimo_sample_antenna
        ),

        .mimo_sample_data(
            mimo_sample_data
        ),

        .mimo_weight_write_enable(
            mimo_weight_write_enable
        ),

        .mimo_weight_beam(
            mimo_weight_beam
        ),

        .mimo_weight_antenna(
            mimo_weight_antenna
        ),

        .mimo_weight_data(
            mimo_weight_data
        ),

        .mimo_output_read_enable(
            mimo_output_read_enable
        ),

        .mimo_output_beam(
            mimo_output_beam
        ),

        .mimo_output_data(
            mimo_output_data
        ),


        // =====================================================
        // FIR
        // =====================================================

        .fir_start(fir_start),
        .fir_busy(fir_busy),
        .fir_done(fir_done),

        .fir_sample_write_enable(
            fir_sample_write_enable
        ),

        .fir_sample_write_address(
            fir_sample_write_address
        ),

        .fir_sample_write_data(
            fir_sample_write_data
        ),

        .fir_coefficient_write_enable(
            fir_coefficient_write_enable
        ),

        .fir_coefficient_write_address(
            fir_coefficient_write_address
        ),

        .fir_coefficient_write_data(
            fir_coefficient_write_data
        ),

        .fir_output_read_enable(
            fir_output_read_enable
        ),

        .fir_output_read_address(
            fir_output_read_address
        ),

        .fir_output_read_data(
            fir_output_read_data
        ),


        // =====================================================
        // FFT
        // =====================================================

        .fft_start(fft_start),
        .fft_busy(fft_busy),
        .fft_done(fft_done),

        .fft_input_symbol(
            fft_input_symbol
        ),

        .fft_input_sample(
            fft_input_sample
        ),

        .fft_input_data(
            fft_input_data
        ),

        .fft_input_write_enable(
            fft_input_write_enable
        ),

        .fft_output_symbol(
            fft_output_symbol
        ),

        .fft_output_sample(
            fft_output_sample
        ),

        .fft_output_read_enable(
            fft_output_read_enable
        ),

        .fft_output_data(
            fft_output_data
        ),

        .fft_ifft_enable(
            fft_ifft_enable
        )

    );


    // =========================================================
    // MAIN TEST SEQUENCE
    // =========================================================

    initial begin

        // =====================================================
        // INITIAL RESET
        // =====================================================

        rst_n = 1'b0;


        // =====================================================
        // MIMO INITIALIZATION
        // =====================================================

        mimo_start = 1'b0;

        mimo_sample_write_enable = 1'b0;
        mimo_sample_antenna = 2'd0;
        mimo_sample_data = 32'd0;

        mimo_weight_write_enable = 1'b0;
        mimo_weight_beam = 2'd0;
        mimo_weight_antenna = 2'd0;
        mimo_weight_data = 32'd0;

        mimo_output_read_enable = 1'b0;
        mimo_output_beam = 2'd0;


        // =====================================================
        // FIR INITIALIZATION
        // =====================================================

        fir_start = 1'b0;

        fir_sample_write_enable = 1'b0;
        fir_sample_write_address = 12'd0;
        fir_sample_write_data = 32'd0;

        fir_coefficient_write_enable = 1'b0;
        fir_coefficient_write_address = 10'd0;
        fir_coefficient_write_data = 32'd0;

        fir_output_read_enable = 1'b0;
        fir_output_read_address = 12'd0;


        // =====================================================
        // FFT INITIALIZATION
        // =====================================================

        fft_start = 1'b0;

        fft_input_symbol = 4'd0;
        fft_input_sample = 11'd0;
        fft_input_data = 32'd0;
        fft_input_write_enable = 1'b0;

        fft_output_symbol = 4'd0;
        fft_output_sample = 11'd0;
        fft_output_read_enable = 1'b0;

        fft_ifft_enable = 1'b0;


        // =====================================================
        // HOLD RESET
        // =====================================================

        #100;

        rst_n = 1'b1;

        #20;


        // =====================================================
        // START VERIFICATION
        // =====================================================

        $display("");
        $display("====================================================");
        $display("      CHSOTA ACCELERATOR VERIFICATION START");
        $display("====================================================");
        $display("");


        // =====================================================
        // TEST 1
        // =====================================================

        test_mimo;


        // =====================================================
        // TEST 2
        // =====================================================

        test_fir;


        // =====================================================
        // TEST 3
        // =====================================================

        test_fft;


        // =====================================================
        // ALL TESTS COMPLETE
        // =====================================================

        $display("");
        $display("====================================================");
        $display("      ALL ACCELERATOR TESTS COMPLETED");
        $display("====================================================");
        $display("");

        #100;

        $finish;

    end


    // =========================================================
    // MIMO TEST
    // =========================================================

    task test_mimo;

        integer b;
        integer a;

        begin

            $display("");
            $display("----------------------------------------------------");
            $display("TEST 1 : MIMO BEAMFORMING");
            $display("----------------------------------------------------");


            // =================================================
            // LOAD SAMPLE DATA
            //
            // Antenna 0 = 1 + j0
            // Antenna 1 = 2 + j0
            // Antenna 2 = 3 + j0
            // Antenna 3 = 4 + j0
            //
            // Format:
            //
            // [31:16] = Real
            // [15:0]  = Imaginary
            // =================================================

            for (a = 0; a < 4; a = a + 1) begin

                @(negedge clk);

                mimo_sample_write_enable = 1'b1;
                mimo_sample_antenna = a[1:0];

                case (a)

                    0:
                        mimo_sample_data = {
                            16'sd1,
                            16'sd0
                        };

                    1:
                        mimo_sample_data = {
                            16'sd2,
                            16'sd0
                        };

                    2:
                        mimo_sample_data = {
                            16'sd3,
                            16'sd0
                        };

                    3:
                        mimo_sample_data = {
                            16'sd4,
                            16'sd0
                        };

                    default:
                        mimo_sample_data = 32'd0;

                endcase

                @(posedge clk);

                #1;

                mimo_sample_write_enable = 1'b0;

            end


            // =================================================
            // LOAD IDENTITY WEIGHTS
            //
            // Beam 0 -> Antenna 0
            // Beam 1 -> Antenna 1
            // Beam 2 -> Antenna 2
            // Beam 3 -> Antenna 3
            //
            // All other weights = 0
            // =================================================

            for (b = 0; b < 4; b = b + 1) begin

                for (a = 0; a < 4; a = a + 1) begin

                    @(negedge clk);

                    mimo_weight_write_enable = 1'b1;

                    mimo_weight_beam = b[1:0];
                    mimo_weight_antenna = a[1:0];

                    if (b == a) begin

                        mimo_weight_data = {
                            16'sd1,
                            16'sd0
                        };

                    end

                    else begin

                        mimo_weight_data = 32'd0;

                    end

                    @(posedge clk);

                    #1;

                    mimo_weight_write_enable = 1'b0;

                end

            end


            // =================================================
            // START MIMO
            // =================================================

            @(negedge clk);

            mimo_start = 1'b1;

            @(posedge clk);

            #1;

            mimo_start = 1'b0;


            // =================================================
            // WAIT FOR MIMO DONE
            // =================================================

            wait (mimo_done === 1'b1);

            #1;

            $display("");
            $display("MIMO computation completed.");
            $display("MIMO busy = %b", mimo_busy);
            $display("MIMO done = %b", mimo_done);
            $display("");


            // =================================================
            // READ MIMO OUTPUTS
            //
            // IMPORTANT:
            // Output BRAM is synchronous.
            // Address and read enable are applied before the
            // active clock edge.
            // =================================================

            for (b = 0; b < 4; b = b + 1) begin

                @(negedge clk);

                mimo_output_beam = b[1:0];
                mimo_output_read_enable = 1'b1;

                @(posedge clk);

                #1;

                $display(
                    "MIMO Beam %0d Output = 0x%08h",
                    b,
                    mimo_output_data
                );

                mimo_output_read_enable = 1'b0;

            end


            // =================================================
            // EXPECTED STRUCTURAL RESULT
            // =================================================

            $display("");
            $display("Expected MIMO pattern for identity weights:");
            $display("Beam 0 -> 0x00010000");
            $display("Beam 1 -> 0x00020000");
            $display("Beam 2 -> 0x00030000");
            $display("Beam 3 -> 0x00040000");
            $display("");

            $display("MIMO TEST COMPLETED.");

        end

    endtask


    // =========================================================
    // FIR TEST
    // =========================================================

    task test_fir;

        integer i;

        begin

            $display("");
            $display("----------------------------------------------------");
            $display("TEST 2 : FIR FILTER");
            $display("----------------------------------------------------");


            // =================================================
            // LOAD FIR COEFFICIENTS
            //
            // Q16 representation:
            //
            // 1.0 = 1 << 16
            //     = 32'h00010000
            //
            // Therefore:
            //
            // h[0]  = 1.0
            // h[1]  = 0
            // ...
            // h[31] = 0
            // =================================================

            $display("Loading FIR coefficients...");

            for (i = 0; i < 32; i = i + 1) begin

                @(negedge clk);

                fir_coefficient_write_enable = 1'b1;

                fir_coefficient_write_address = i[9:0];

                if (i == 0)

                    fir_coefficient_write_data = 32'sh00010000;

                else

                    fir_coefficient_write_data = 32'sd0;

                @(posedge clk);

                #1;

                fir_coefficient_write_enable = 1'b0;

            end


            // =================================================
            // LOAD FIR INPUT SAMPLES
            //
            // Input:
            //
            // x[0]  = 10
            // x[1]  = 20
            // x[2]  = 30
            // ...
            // x[15] = 160
            //
            // Remaining samples = 0
            // =================================================

            $display("Loading FIR samples...");

            for (i = 0; i < 256; i = i + 1) begin

                @(negedge clk);

                fir_sample_write_enable = 1'b1;

                fir_sample_write_address = i[11:0];

                if (i < 16)

                    fir_sample_write_data = (i + 1) * 10;

                else

                    fir_sample_write_data = 32'sd0;

                @(posedge clk);

                #1;

                fir_sample_write_enable = 1'b0;

            end


            // =================================================
            // START FIR
            // =================================================

            @(negedge clk);

            fir_start = 1'b1;

            @(posedge clk);

            #1;

            fir_start = 1'b0;


            // =================================================
            // WAIT FOR FIR DONE
            // =================================================

            wait (fir_done === 1'b1);

            #1;

            $display("");
            $display("FIR computation completed.");
            $display("FIR busy = %b", fir_busy);
            $display("FIR done = %b", fir_done);
            $display("");


            // =================================================
            // READ FIR OUTPUTS
            //
            // Output BRAM is synchronous.
            // =================================================

            for (i = 0; i < 16; i = i + 1) begin

                @(negedge clk);

                fir_output_read_address = i[11:0];
                fir_output_read_enable = 1'b1;

                @(posedge clk);

                #1;

                $display(
                    "FIR Output[%0d] = 0x%016h (%0d)",
                    i,
                    fir_output_read_data,
                    $signed(fir_output_read_data)
                );

                fir_output_read_enable = 1'b0;

            end


            // =================================================
            // FIR TEST INFORMATION
            // =================================================

            $display("");
            $display("FIR coefficient h[0] = 1.0 in Q16 format.");
            $display("FIR coefficients h[1:31] = 0.");
            $display("FIR TEST COMPLETED.");

        end

    endtask


    // =========================================================
    // FFT TEST
    // =========================================================

    task test_fft;

        integer i;

        begin

            $display("");
            $display("----------------------------------------------------");
            $display("TEST 3 : FFT");
            $display("----------------------------------------------------");


            // =================================================
            // FFT MODE
            //
            // 0 = FFT
            // 1 = IFFT
            // =================================================

            fft_ifft_enable = 1'b0;


            // =================================================
            // LOAD FFT INPUT
            //
            // 2048-point FFT
            //
            // Impulse test:
            //
            // x[0] = 1 + j0
            // x[1] = 0
            // ...
            // x[2047] = 0
            //
            // Format:
            //
            // [31:16] = Real
            // [15:0]  = Imaginary
            // =================================================

            $display("Loading FFT input samples...");

            for (i = 0; i < 2048; i = i + 1) begin

                @(negedge clk);

                fft_input_write_enable = 1'b1;

                fft_input_symbol = 4'd0;
                fft_input_sample = i[10:0];

                if (i == 0)

                    fft_input_data = {
                        16'sd1,
                        16'sd0
                    };

                else

                    fft_input_data = 32'd0;

                @(posedge clk);

                #1;

                fft_input_write_enable = 1'b0;

            end


            $display("FFT input loading completed.");
            $display("");


            // =================================================
            // START FFT
            // =================================================

            @(negedge clk);

            fft_start = 1'b1;

            @(posedge clk);

            #1;

            fft_start = 1'b0;


            $display("FFT started. Waiting for completion...");
            $display("");


            // =================================================
            // WAIT FOR FFT DONE
            // =================================================

            wait (fft_done === 1'b1);

            #1;

            $display("FFT computation completed.");
            $display("FFT busy = %b", fft_busy);
            $display("FFT done = %b", fft_done);
            $display("");


            // =================================================
            // READ FFT OUTPUTS
            //
            // Output BRAM is synchronous.
            // =================================================

            for (i = 0; i < 16; i = i + 1) begin

                @(negedge clk);

                fft_output_symbol = 4'd0;
                fft_output_sample = i[10:0];

                fft_output_read_enable = 1'b1;

                @(posedge clk);

                #1;

                $display(
                    "FFT Output[%0d] = 0x%08h",
                    i,
                    fft_output_data
                );

                fft_output_read_enable = 1'b0;

            end


            // =================================================
            // FFT TEST INFORMATION
            // =================================================

            $display("");
            $display("FFT input test = impulse at sample 0.");
            $display("IFFT mode = disabled.");
            $display("FFT TEST COMPLETED.");

        end

    endtask


endmodule