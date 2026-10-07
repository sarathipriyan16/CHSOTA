`timescale 1ns / 1ps

// ============================================================================
// CHSOTA AXI4-LITE REGISTER BLOCK
//
// Purpose:
//   - Receive START command from Zynq PS
//   - Provide hardware measurements to ARM software
//   - Provide live CHSOTA status
//
// AXI-LITE register map:
//
//   0x00  CONTROL
//         bit 0 = START
//
//   0x04  STATUS
//         bit 0 = BUSY
//         bit 1 = DONE
//
//   0x08  ACTIVE_SYSTEM
//
// BASELINE
//   0x0C  baseline_total_cycles
//   0x10  baseline_fir_cycles
//   0x14  baseline_mimo_cycles
//   0x18  baseline_fft_cycles
//   0x1C  baseline_arbitration_count
//   0x20  baseline_contention_count
//
// CHSOTA
//   0x24  chsota_total_cycles
//   0x28  chsota_fir_cycles
//   0x2C  chsota_mimo_cycles
//   0x30  chsota_fft_cycles
//   0x34  chsota_scrub_busy_cycles
//   0x38  chsota_ownership_grant_count
//
// INDEXED MEASUREMENT REGISTER
//   0x3C  measurement_index access register
//
//   Software writes an index to 0x3C and then reads 0x3C.
//
// ============================================================================

module chsota_axi_lite_regs (

    // ========================================================================
    // AXI CLOCK / RESET
    // ========================================================================

    input wire         s_axi_aclk,
    input wire         s_axi_aresetn,

    // ========================================================================
    // AXI WRITE ADDRESS
    // ========================================================================

    input wire [5:0]   s_axi_awaddr,
    input wire [2:0]   s_axi_awprot,
    input wire         s_axi_awvalid,
    output wire        s_axi_awready,

    // ========================================================================
    // AXI WRITE DATA
    // ========================================================================

    input wire [31:0]  s_axi_wdata,
    input wire [3:0]   s_axi_wstrb,
    input wire         s_axi_wvalid,
    output wire        s_axi_wready,

    // ========================================================================
    // AXI WRITE RESPONSE
    // ========================================================================

    output wire [1:0]  s_axi_bresp,
    output wire        s_axi_bvalid,
    input wire         s_axi_bready,

    // ========================================================================
    // AXI READ ADDRESS
    // ========================================================================

    input wire [5:0]   s_axi_araddr,
    input wire [2:0]   s_axi_arprot,
    input wire         s_axi_arvalid,
    output wire        s_axi_arready,

    // ========================================================================
    // AXI READ DATA
    // ========================================================================

    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output wire        s_axi_rvalid,
    input wire         s_axi_rready,

    // ========================================================================
    // CONTROL
    // ========================================================================

    output reg         start,

    // ========================================================================
    // COMPARISON STATUS
    // ========================================================================

    input wire         comparison_busy,
    input wire         comparison_done,
    input wire [1:0]   active_system,

    // ========================================================================
    // BASELINE RESULTS
    // ========================================================================

    input wire [31:0] baseline_total_cycles,
    input wire [31:0] baseline_fir_cycles,
    input wire [31:0] baseline_mimo_cycles,
    input wire [31:0] baseline_fft_cycles,

    input wire [31:0] baseline_arbitration_count,
    input wire [31:0] baseline_contention_count,

    // ========================================================================
    // CHSOTA RESULTS
    // ========================================================================

    input wire [31:0] chsota_total_cycles,
    input wire [31:0] chsota_fir_cycles,
    input wire [31:0] chsota_mimo_cycles,
    input wire [31:0] chsota_fft_cycles,

    input wire [31:0] chsota_scrub_busy_cycles,
    input wire [31:0] chsota_ownership_grant_count,

    input wire [31:0] chsota_continue_cycles,
    input wire [31:0] chsota_merge_cycles,
    input wire [31:0] chsota_fence_cycles,
    input wire [31:0] chsota_scrub_hold_cycles,

    input wire signed [32:0] cycle_difference,

    // ========================================================================
    // ADDITIONAL BASELINE MEASUREMENTS
    // ========================================================================

    input wire [31:0] baseline_fir_to_mimo_latency,
    input wire [31:0] baseline_mimo_to_fft_latency,

    input wire [31:0] baseline_full_scrub_1_cycles,
    input wire [31:0] baseline_full_scrub_2_cycles,

    // ========================================================================
    // ADDITIONAL CHSOTA MEASUREMENTS
    // ========================================================================

    input wire [31:0] chsota_fir_scrub_cycles,
    input wire [31:0] chsota_mimo_scrub_cycles,

    input wire [31:0] chsota_fir_scrub_words,
    input wire [31:0] chsota_mimo_scrub_words,

    input wire [31:0] chsota_fir_tiles,
    input wire [31:0] chsota_mimo_tiles,
    input wire [31:0] chsota_fft_tiles,

    input wire [31:0] chsota_fir_ownership_latency,
    input wire [31:0] chsota_mimo_ownership_latency,

    input wire [1:0]  chsota_last_granted_owner,

    // ========================================================================
    // LIVE ACCELERATOR STATUS
    // ========================================================================

    input wire [2:0]  chsota_accelerator_busy,
    input wire [2:0]  chsota_accelerator_done,

    input wire        chsota_scrub_busy,
    input wire        chsota_scrub_done,

    input wire        chsota_ownership_grant,
    input wire [1:0]  chsota_granted_owner,

    input wire        chsota_continue_mode,
    input wire        chsota_merge_mode,
    input wire        chsota_fence_mode,
    input wire        chsota_scrub_hold

);

    // ========================================================================
    // WRITE CHANNEL REGISTERS
    // ========================================================================

    reg [5:0]  awaddr_reg;
    reg        awaddr_valid;

    reg [31:0] wdata_reg;
    reg [3:0]  wstrb_reg;
    reg        wdata_valid;

    reg        bvalid_reg;

    // ========================================================================
    // MEASUREMENT INDEX
    //
    // IMPORTANT:
    // This register is driven ONLY from the write-channel always block.
    // ========================================================================

    reg [7:0] measurement_index;

    // ========================================================================
    // READ CHANNEL REGISTERS
    // ========================================================================

    reg [31:0] rdata_reg;
    reg        rvalid_reg;

    // ========================================================================
    // AXI OUTPUTS
    // ========================================================================

    assign s_axi_awready =
        !awaddr_valid && !bvalid_reg;

    assign s_axi_wready =
        !wdata_valid && !bvalid_reg;

    assign s_axi_bvalid =
        bvalid_reg;

    assign s_axi_bresp =
        2'b00;              // AXI OKAY

    assign s_axi_arready =
        !rvalid_reg;

    assign s_axi_rvalid =
        rvalid_reg;

    assign s_axi_rdata =
        rdata_reg;

    assign s_axi_rresp =
        2'b00;              // AXI OKAY


    // ========================================================================
    // WRITE CHANNEL
    // ========================================================================

    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin

        if (!s_axi_aresetn) begin

            awaddr_reg    <= 6'd0;
            awaddr_valid  <= 1'b0;

            wdata_reg     <= 32'd0;
            wstrb_reg     <= 4'd0;
            wdata_valid   <= 1'b0;

            bvalid_reg    <= 1'b0;

            start         <= 1'b0;

            measurement_index <= 8'd0;

        end
        else begin

            // ---------------------------------------------------------------
            // START DEFAULTS TO ZERO.
            // Therefore START is a one-cycle pulse.
            // ---------------------------------------------------------------

            start <= 1'b0;


            // ---------------------------------------------------------------
            // ACCEPT WRITE ADDRESS
            // ---------------------------------------------------------------

            if (s_axi_awvalid && s_axi_awready) begin

                awaddr_reg   <= s_axi_awaddr;
                awaddr_valid <= 1'b1;

            end


            // ---------------------------------------------------------------
            // ACCEPT WRITE DATA
            // ---------------------------------------------------------------

            if (s_axi_wvalid && s_axi_wready) begin

                wdata_reg   <= s_axi_wdata;
                wstrb_reg   <= s_axi_wstrb;
                wdata_valid <= 1'b1;

            end


            // ---------------------------------------------------------------
            // EXECUTE WRITE WHEN BOTH ADDRESS AND DATA ARE AVAILABLE
            // ---------------------------------------------------------------

            if (awaddr_valid &&
                wdata_valid &&
                !bvalid_reg) begin

                case (awaddr_reg)

                    // -------------------------------------------------------
                    // 0x00 : CONTROL
                    //
                    // Bit 0 = START
                    // -------------------------------------------------------

                    6'h00: begin

                        if (wstrb_reg[0]) begin

                            if (wdata_reg[0])
                                start <= 1'b1;

                        end

                    end


                    // -------------------------------------------------------
                    // 0x3C : MEASUREMENT INDEX
                    //
                    // Write an index before reading 0x3C.
                    // -------------------------------------------------------

                    6'h3C: begin

                        if (wstrb_reg[0]) begin

                            measurement_index <=
                                wdata_reg[7:0];

                        end

                    end


                    // -------------------------------------------------------
                    // OTHER REGISTERS ARE READ ONLY
                    // -------------------------------------------------------

                    default: begin

                        // No action.

                    end

                endcase


                // -----------------------------------------------------------
                // GENERATE WRITE RESPONSE
                // -----------------------------------------------------------

                bvalid_reg <= 1'b1;

                awaddr_valid <= 1'b0;
                wdata_valid  <= 1'b0;

            end


            // ---------------------------------------------------------------
            // WRITE RESPONSE ACCEPTED
            // ---------------------------------------------------------------

            if (bvalid_reg && s_axi_bready) begin

                bvalid_reg <= 1'b0;

            end

        end

    end


    // ========================================================================
    // READ CHANNEL
    // ========================================================================

    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin

        if (!s_axi_aresetn) begin

            rdata_reg  <= 32'd0;
            rvalid_reg <= 1'b0;

        end
        else begin

            // ---------------------------------------------------------------
            // ACCEPT READ REQUEST
            // ---------------------------------------------------------------

            if (s_axi_arvalid && s_axi_arready) begin

                case (s_axi_araddr)

                    // =======================================================
                    // 0x00 : CONTROL
                    // =======================================================

                    6'h00: begin

                        rdata_reg <= 32'd0;

                    end


                    // =======================================================
                    // 0x04 : STATUS
                    //
                    // bit 0 = BUSY
                    // bit 1 = DONE
                    // =======================================================

                    6'h04: begin

                        rdata_reg <= {
                            30'd0,
                            comparison_done,
                            comparison_busy
                        };

                    end


                    // =======================================================
                    // 0x08 : ACTIVE SYSTEM
                    // =======================================================

                    6'h08: begin

                        rdata_reg <= {
                            30'd0,
                            active_system
                        };

                    end


                    // =======================================================
                    // BASELINE
                    // =======================================================

                    6'h0C: begin
                        rdata_reg <= baseline_total_cycles;
                    end

                    6'h10: begin
                        rdata_reg <= baseline_fir_cycles;
                    end

                    6'h14: begin
                        rdata_reg <= baseline_mimo_cycles;
                    end

                    6'h18: begin
                        rdata_reg <= baseline_fft_cycles;
                    end

                    6'h1C: begin
                        rdata_reg <= baseline_arbitration_count;
                    end

                    6'h20: begin
                        rdata_reg <= baseline_contention_count;
                    end


                    // =======================================================
                    // CHSOTA
                    // =======================================================

                    6'h24: begin
                        rdata_reg <= chsota_total_cycles;
                    end

                    6'h28: begin
                        rdata_reg <= chsota_fir_cycles;
                    end

                    6'h2C: begin
                        rdata_reg <= chsota_mimo_cycles;
                    end

                    6'h30: begin
                        rdata_reg <= chsota_fft_cycles;
                    end

                    6'h34: begin
                        rdata_reg <= chsota_scrub_busy_cycles;
                    end

                    6'h38: begin
                        rdata_reg <= chsota_ownership_grant_count;
                    end


                    // =======================================================
                    // 0x3C : INDEXED MEASUREMENT ACCESS
                    // =======================================================

                    6'h3C: begin

                        case (measurement_index)

                            // ------------------------------------------------
                            // BASELINE
                            // ------------------------------------------------

                            8'd0:
                                rdata_reg <=
                                    baseline_total_cycles;

                            8'd1:
                                rdata_reg <=
                                    baseline_fir_cycles;

                            8'd2:
                                rdata_reg <=
                                    baseline_mimo_cycles;

                            8'd3:
                                rdata_reg <=
                                    baseline_fft_cycles;

                            8'd4:
                                rdata_reg <=
                                    baseline_arbitration_count;

                            8'd5:
                                rdata_reg <=
                                    baseline_contention_count;

                            8'd6:
                                rdata_reg <=
                                    baseline_fir_to_mimo_latency;

                            8'd7:
                                rdata_reg <=
                                    baseline_mimo_to_fft_latency;

                            8'd8:
                                rdata_reg <=
                                    baseline_full_scrub_1_cycles;

                            8'd9:
                                rdata_reg <=
                                    baseline_full_scrub_2_cycles;


                            // ------------------------------------------------
                            // CHSOTA
                            // ------------------------------------------------

                            8'd10:
                                rdata_reg <=
                                    chsota_total_cycles;

                            8'd11:
                                rdata_reg <=
                                    chsota_fir_cycles;

                            8'd12:
                                rdata_reg <=
                                    chsota_mimo_cycles;

                            8'd13:
                                rdata_reg <=
                                    chsota_fft_cycles;

                            8'd14:
                                rdata_reg <=
                                    chsota_scrub_busy_cycles;

                            8'd15:
                                rdata_reg <=
                                    chsota_ownership_grant_count;

                            8'd16:
                                rdata_reg <=
                                    chsota_continue_cycles;

                            8'd17:
                                rdata_reg <=
                                    chsota_merge_cycles;

                            8'd18:
                                rdata_reg <=
                                    chsota_fence_cycles;

                            8'd19:
                                rdata_reg <=
                                    chsota_scrub_hold_cycles;

                            8'd20:
                                rdata_reg <=
                                    cycle_difference[31:0];

                            8'd21:
                                rdata_reg <=
                                    chsota_fir_scrub_cycles;

                            8'd22:
                                rdata_reg <=
                                    chsota_mimo_scrub_cycles;

                            8'd23:
                                rdata_reg <=
                                    chsota_fir_scrub_words;

                            8'd24:
                                rdata_reg <=
                                    chsota_mimo_scrub_words;

                            8'd25:
                                rdata_reg <=
                                    chsota_fir_tiles;

                            8'd26:
                                rdata_reg <=
                                    chsota_mimo_tiles;

                            8'd27:
                                rdata_reg <=
                                    chsota_fft_tiles;

                            8'd28:
                                rdata_reg <=
                                    chsota_fir_ownership_latency;

                            8'd29:
                                rdata_reg <=
                                    chsota_mimo_ownership_latency;

                            8'd30:
                                rdata_reg <=
                                    {30'd0,
                                     chsota_last_granted_owner};


                            // ------------------------------------------------
                            // STATIC / DERIVED VALUES
                            // ------------------------------------------------

                            // Baseline scrub words per scrub operation.
                            8'd31:
                                rdata_reg <=
                                    32'd4096;

                            // Tile size.
                            8'd32:
                                rdata_reg <=
                                    32'd64;

                            // Total CHSOTA selective scrub words.
                            8'd33:
                                rdata_reg <=
                                    chsota_fir_scrub_words +
                                    chsota_mimo_scrub_words;

                            // Total CHSOTA tiles.
                            8'd34:
                                rdata_reg <=
                                    chsota_fir_tiles +
                                    chsota_mimo_tiles;

                            // Baseline total scrubbed words.
                            8'd35:
                                rdata_reg <=
                                    32'd8192;

                            // Baseline words per scrub.
                            8'd36:
                                rdata_reg <=
                                    32'd4096;


                            // ------------------------------------------------
                            // LIVE STATUS BIT FIELD
                            // ------------------------------------------------

                            8'd37:
                                rdata_reg <= {

                                    15'd0,

                                    chsota_scrub_hold,
                                    chsota_fence_mode,
                                    chsota_merge_mode,
                                    chsota_continue_mode,

                                    chsota_granted_owner,

                                    chsota_ownership_grant,

                                    chsota_scrub_done,
                                    chsota_scrub_busy,

                                    chsota_accelerator_done,
                                    chsota_accelerator_busy,

                                    comparison_done,
                                    comparison_busy

                                };


                            // ------------------------------------------------
                            // INVALID INDEX
                            // ------------------------------------------------

                            default:
                                rdata_reg <=
                                    32'hDEADBEEF;

                        endcase

                    end


                    // =======================================================
                    // INVALID ADDRESS
                    // =======================================================

                    default: begin

                        rdata_reg <=
                            32'hDEADBEEF;

                    end

                endcase


                // -----------------------------------------------------------
                // VALID READ DATA
                // -----------------------------------------------------------

                rvalid_reg <= 1'b1;

            end


            // ---------------------------------------------------------------
            // READ DATA ACCEPTED
            // ---------------------------------------------------------------

            if (rvalid_reg && s_axi_rready) begin

                rvalid_reg <= 1'b0;

            end

        end

    end

endmodule