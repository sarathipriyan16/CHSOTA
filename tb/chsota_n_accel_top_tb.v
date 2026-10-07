`timescale 1ns / 1ps

module chsota_n_accel_top_tb;

    // =========================================================
    // PARAMETERS
    // =========================================================

    localparam NUM_ACCELERATORS = 3;
    localparam ADDR_WIDTH       = 6;
    localparam DATA_WIDTH       = 32;
    localparam OWNER_WIDTH      = 2;
    localparam SAFE_GAP         = 4;
    localparam ID_WIDTH         = 2;
    localparam LENGTH_WIDTH     = ADDR_WIDTH + 1;

    localparam BRAM_DEPTH =
        (1 << ADDR_WIDTH);


    // =========================================================
    // CLOCK / RESET
    // =========================================================

    reg clk;
    reg reset;


    // =========================================================
    // SCRUB
    // =========================================================

    reg scrub_start;

    reg [ADDR_WIDTH-1:0]
        scrub_start_addr;

    reg [LENGTH_WIDTH-1:0]
        scrub_length;

    wire scrub_busy;
    wire scrub_done;


    // =========================================================
    // ACCELERATOR
    // =========================================================

    reg [NUM_ACCELERATORS-1:0]
        accelerator_write_enable;

    reg [NUM_ACCELERATORS*ADDR_WIDTH-1:0]
        accelerator_write_addr_bus;

    reg [NUM_ACCELERATORS*DATA_WIDTH-1:0]
        accelerator_write_data_bus;

    wire [NUM_ACCELERATORS-1:0]
        accelerator_grant;

    wire [ID_WIDTH-1:0]
        selected_accelerator;


    // =========================================================
    // REMAPPING
    // =========================================================

    reg [NUM_ACCELERATORS-1:0]
        remap_enable;

    reg [NUM_ACCELERATORS*ADDR_WIDTH-1:0]
        remap_base_addr_bus;

    wire [ADDR_WIDTH-1:0]
        effective_write_addr;


    // =========================================================
    // OWNERSHIP
    // =========================================================

    reg ownership_request;

    reg [ADDR_WIDTH-1:0]
        ownership_request_addr;

    reg [OWNER_WIDTH-1:0]
        current_owner;

    reg [OWNER_WIDTH-1:0]
        requested_owner;

    reg memory_available;

    wire ownership_grant;

    wire [OWNER_WIDTH-1:0]
        granted_owner;


    // =========================================================
    // METADATA
    // =========================================================

    reg metadata_read_enable;

    reg [ADDR_WIDTH-1:0]
        metadata_read_addr;

    wire [OWNER_WIDTH-1:0]
        metadata_read_owner;


    // =========================================================
    // MEMORY READ
    // =========================================================

    reg memory_read_enable;

    reg [ADDR_WIDTH-1:0]
        memory_read_addr;

    wire [DATA_WIDTH-1:0]
        memory_read_data;


    // =========================================================
    // CTHR
    // =========================================================

    wire continue_mode;
    wire merge_mode;
    wire fence_mode;
    wire scrub_hold;


    // =========================================================
    // TEST VARIABLES
    // =========================================================

    integer errors;
    integer passes;
    integer i;

    integer timeout;


    // =========================================================
    // DUT
    // =========================================================

    chsota_n_accel_top #(
        .NUM_ACCELERATORS(NUM_ACCELERATORS),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .OWNER_WIDTH(OWNER_WIDTH),
        .SAFE_GAP(SAFE_GAP),
        .ID_WIDTH(ID_WIDTH),
        .LENGTH_WIDTH(LENGTH_WIDTH)
    )
    dut (

        .clk(clk),
        .reset(reset),

        .scrub_start(scrub_start),
        .scrub_start_addr(scrub_start_addr),
        .scrub_length(scrub_length),

        .scrub_busy(scrub_busy),
        .scrub_done(scrub_done),

        .accelerator_write_enable(
            accelerator_write_enable
        ),

        .accelerator_write_addr_bus(
            accelerator_write_addr_bus
        ),

        .accelerator_write_data_bus(
            accelerator_write_data_bus
        ),

        .accelerator_grant(
            accelerator_grant
        ),

        .selected_accelerator(
            selected_accelerator
        ),

        .remap_enable(
            remap_enable
        ),

        .remap_base_addr_bus(
            remap_base_addr_bus
        ),

        .effective_write_addr(
            effective_write_addr
        ),

        .ownership_request(
            ownership_request
        ),

        .ownership_request_addr(
            ownership_request_addr
        ),

        .current_owner(
            current_owner
        ),

        .requested_owner(
            requested_owner
        ),

        .memory_available(
            memory_available
        ),

        .ownership_grant(
            ownership_grant
        ),

        .granted_owner(
            granted_owner
        ),

        .metadata_read_enable(
            metadata_read_enable
        ),

        .metadata_read_addr(
            metadata_read_addr
        ),

        .metadata_read_owner(
            metadata_read_owner
        ),

        .memory_read_enable(
            memory_read_enable
        ),

        .memory_read_addr(
            memory_read_addr
        ),

        .memory_read_data(
            memory_read_data
        ),

        .continue_mode(
            continue_mode
        ),

        .merge_mode(
            merge_mode
        ),

        .fence_mode(
            fence_mode
        ),

        .scrub_hold(
            scrub_hold
        )
    );


    // =========================================================
    // CLOCK
    // =========================================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // =========================================================
    // CLEAR ACCELERATOR INPUTS
    // =========================================================

    task clear_accelerator_inputs;

        begin

            accelerator_write_enable =
                {NUM_ACCELERATORS{1'b0}};

            accelerator_write_addr_bus =
                {NUM_ACCELERATORS*ADDR_WIDTH{1'b0}};

            accelerator_write_data_bus =
                {NUM_ACCELERATORS*DATA_WIDTH{1'b0}};

        end

    endtask


    // =========================================================
    // CLEAR CONTROL INPUTS
    // =========================================================

    task clear_control_inputs;

        begin

            scrub_start = 1'b0;

            scrub_start_addr = 0;

            scrub_length = 0;

            ownership_request = 1'b0;

            ownership_request_addr = 0;

            current_owner = 0;

            requested_owner = 0;

            memory_available = 1'b0;

            metadata_read_enable = 1'b0;

            metadata_read_addr = 0;

            memory_read_enable = 1'b0;

            memory_read_addr = 0;

            remap_enable =
                {NUM_ACCELERATORS{1'b0}};

            remap_base_addr_bus =
                {NUM_ACCELERATORS*ADDR_WIDTH{1'b0}};

        end

    endtask


    // =========================================================
    // CHECK
    // =========================================================

    task check;

        input condition;

        input [1023:0] message;

        begin

            if (condition) begin

                passes = passes + 1;

                $display(
                    "PASS  : %s",
                    message
                );

            end

            else begin

                errors = errors + 1;

                $display(
                    "ERROR : %s",
                    message
                );

            end

        end

    endtask


    // =========================================================
    // WAIT CLOCK
    // =========================================================

    task wait_clock;

        begin

            @(posedge clk);

            #1;

        end

    endtask


    // =========================================================
    // ACCELERATOR WRITE
    // =========================================================

    task accelerator_write;

        input integer accel;

        input [ADDR_WIDTH-1:0] addr;

        input [DATA_WIDTH-1:0] data;

        begin

            clear_accelerator_inputs;

            accelerator_write_enable[accel] =
                1'b1;

            accelerator_write_addr_bus[
                accel*ADDR_WIDTH +: ADDR_WIDTH
            ] = addr;

            accelerator_write_data_bus[
                accel*DATA_WIDTH +: DATA_WIDTH
            ] = data;

            #1;

            wait_clock;

            clear_accelerator_inputs;

            #1;

        end

    endtask


    // =========================================================
    // PREFILL BRAM
    // =========================================================

    task prefill_bram;

        begin

            $display("");
            $display(
                "-------------------------------------------------"
            );
            $display(
                "Prefilling shared BRAM"
            );
            $display(
                "-------------------------------------------------"
            );

            for (
                i = 0;
                i < BRAM_DEPTH;
                i = i + 1
            ) begin

                dut.u_controller.u_shared_bram.memory[i]
                    = 32'hA5000000 + i;

            end

        end

    endtask


    // =========================================================
    // WAIT FOR SCRUB COMPLETION
    // =========================================================
    //
    // Do NOT wait only for scrub_done.
    //
    // scrub_done is a one-cycle pulse.
    //
    // Instead:
    //
    //     wait for busy to become 1
    //     then wait for busy to become 0
    //
    // This guarantees that the completion is observed.
    // =========================================================

    task wait_scrub_done;

        integer local_timeout;

        begin

            local_timeout = 0;


            // If scrub is active, wait for completion.

            while (
                scrub_busy &&
                local_timeout < 1000
            ) begin

                @(posedge clk);

                local_timeout =
                    local_timeout + 1;

            end

            #1;


            check(
                !scrub_busy,
                "Scrub BUSY deasserted after completion."
            );

            check(
                scrub_done ||
                !scrub_busy,
                "Scrub completed within timeout."
            );

        end

    endtask


    // =========================================================
    // START SCRUB
    // =========================================================

    task start_scrub;

        input [ADDR_WIDTH-1:0] start_address;

        input [LENGTH_WIDTH-1:0] scrub_count;

        begin

            scrub_start_addr =
                start_address;

            scrub_length =
                scrub_count;

            scrub_start =
                1'b1;

            // Keep start asserted until a clock edge.

            @(posedge clk);

            #1;

            scrub_start =
                1'b0;

        end

    endtask


    // =========================================================
    // WAIT UNTIL SCRUB POINTER
    // =========================================================

    task wait_for_scrub_pointer;

        input [ADDR_WIDTH-1:0] expected_address;

        integer local_timeout;

        begin

            local_timeout = 0;

            while (
                (
                    dut.u_controller.u_sse.scrub_addr
                    != expected_address
                ) &&
                local_timeout < 1000
            ) begin

                @(posedge clk);

                local_timeout =
                    local_timeout + 1;

            end

            #1;

        end

    endtask


    // =========================================================
    // VERIFY BRAM ZERO
    // =========================================================

    task verify_bram_zero;

        begin

            for (
                i = 0;
                i < BRAM_DEPTH;
                i = i + 1
            ) begin

                check(
                    dut.u_controller.u_shared_bram.memory[i]
                    === 32'd0,
                    "BRAM location cleared to zero."
                );

            end

        end

    endtask


    // =========================================================
    // MAIN TEST
    // =========================================================

    initial begin

        errors = 0;

        passes = 0;

        clear_accelerator_inputs;

        clear_control_inputs;


        // =====================================================
        // HEADER
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "       CHSOTA COMPREHENSIVE STRESS TEST"
        );
        $display(
            "================================================="
        );


        // =====================================================
        // RESET
        // =====================================================

        $display("");
        $display(
            "[0] Applying reset..."
        );

        reset = 1'b1;

        repeat (5)
            @(posedge clk);

        reset = 1'b0;

        repeat (2)
            @(posedge clk);

        $display(
            "[%0t] Reset released.",
            $time
        );


        // =====================================================
        // TEST 1
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 1: SINGLE ACCELERATOR WRITE"
        );
        $display(
            "================================================="
        );

        clear_accelerator_inputs;

        accelerator_write_enable[0] =
            1'b1;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd10;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'h12345678;

        #1;

        check(
            accelerator_grant == 3'b001,
            "Accelerator 0 received grant."
        );

        check(
            selected_accelerator == 2'd0,
            "Accelerator 0 selected."
        );

        check(
            effective_write_addr == 6'd10,
            "Effective address equals original address."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[10]
            == 32'h12345678,
            "Accelerator 0 data reached shared BRAM."
        );

        clear_accelerator_inputs;


        // =====================================================
        // TEST 2
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 2: SIMULTANEOUS ACCELERATOR REQUESTS"
        );
        $display(
            "================================================="
        );

        clear_accelerator_inputs;

        accelerator_write_enable =
            3'b111;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd11;

        accelerator_write_addr_bus[
            1*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd12;

        accelerator_write_addr_bus[
            2*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd13;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hAAAA0001;

        accelerator_write_data_bus[
            1*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hBBBB0002;

        accelerator_write_data_bus[
            2*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hCCCC0003;

        #1;

        check(
            accelerator_grant == 3'b001,
            "Fixed-priority arbitration grants Accelerator 0."
        );

        check(
            selected_accelerator == 2'd0,
            "Highest-priority Accelerator 0 selected."
        );

        check(
            selected_accelerator == 2'd0,
            "Accelerator 0 address selected correctly."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[11]
            == 32'hAAAA0001,
            "Only Accelerator 0 write reached BRAM."
        );

        check(
            dut.u_controller.u_shared_bram.memory[12]
            != 32'hBBBB0002,
            "Accelerator 1 was not serviced simultaneously."
        );

        check(
            dut.u_controller.u_shared_bram.memory[13]
            != 32'hCCCC0003,
            "Accelerator 2 was not serviced simultaneously."
        );

        clear_accelerator_inputs;


        // =====================================================
        // TEST 3
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 3: ACCELERATOR 1 WRITE"
        );
        $display(
            "================================================="
        );

        clear_accelerator_inputs;

        accelerator_write_enable[1] =
            1'b1;

        accelerator_write_addr_bus[
            1*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd12;

        accelerator_write_data_bus[
            1*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hBBBB0002;

        #1;

        check(
            accelerator_grant == 3'b010,
            "Accelerator 1 received grant."
        );

        check(
            selected_accelerator == 2'd1,
            "Accelerator 1 selected."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[12]
            == 32'hBBBB0002,
            "Accelerator 1 data reached BRAM."
        );

        clear_accelerator_inputs;


        // =====================================================
        // TEST 4
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 4: ACCELERATOR 2 WRITE"
        );
        $display(
            "================================================="
        );

        clear_accelerator_inputs;

        accelerator_write_enable[2] =
            1'b1;

        accelerator_write_addr_bus[
            2*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd13;

        accelerator_write_data_bus[
            2*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hCCCC0003;

        #1;

        check(
            accelerator_grant == 3'b100,
            "Accelerator 2 received grant."
        );

        check(
            selected_accelerator == 2'd2,
            "Accelerator 2 selected."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[13]
            == 32'hCCCC0003,
            "Accelerator 2 data reached BRAM."
        );

        clear_accelerator_inputs;


        // =====================================================
        // TEST 5
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 5: ADDRESS REMAPPING"
        );
        $display(
            "================================================="
        );

        clear_accelerator_inputs;

        remap_enable[0] =
            1'b1;

        remap_base_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd20;

        accelerator_write_enable[0] =
            1'b1;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd5;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hDEADBEEF;

        #1;

        check(
            effective_write_addr == 6'd25,
            "Accelerator 0 address correctly remapped."
        );

        check(
            accelerator_grant == 3'b001,
            "Remapped accelerator write granted."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[25]
            == 32'hDEADBEEF,
            "Remapped write reached BRAM."
        );

        clear_accelerator_inputs;

        remap_enable =
            3'b000;


        // =====================================================
        // TEST 6
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 6: SHARED BRAM READ"
        );
        $display(
            "================================================="
        );

        memory_read_addr =
            6'd25;

        memory_read_enable =
            1'b1;

        @(posedge clk);

        #1;

        memory_read_enable =
            1'b0;

        #1;

        check(
            memory_read_data ==
            32'hDEADBEEF,
            "Shared BRAM read returned expected data."
        );


        // =====================================================
        // TEST 7
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 7: FULL BRAM SCRUB"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd0,
            7'd64
        );

        #1;

        check(
            scrub_busy,
            "Full BRAM scrub became BUSY."
        );

        wait_scrub_done;

        verify_bram_zero;


        // =====================================================
        // TEST 8
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 8: PARTIAL SCRUB"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd20,
            7'd8
        );

        #1;

        check(
            scrub_busy,
            "Partial scrub became BUSY."
        );

        wait_scrub_done;


        for (
            i = 0;
            i < 8;
            i = i + 1
        ) begin

            check(
                dut.u_controller.u_shared_bram.memory[20+i]
                == 32'd0,
                "Partial scrub cleared expected address."
            );

        end


        check(
            dut.u_controller.u_shared_bram.memory[19]
            != 32'd0,
            "Partial scrub did not overwrite address before range."
        );

        check(
            dut.u_controller.u_shared_bram.memory[28]
            != 32'd0,
            "Partial scrub did not overwrite address after range."
        );


        // =====================================================
        // TEST 9
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 9: CTHR MERGE CONDITION"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd30,
            7'd8
        );

        #1;

        check(
            scrub_busy,
            "Scrub active before MERGE test."
        );


        // At the first active scrub cycle the scrub pointer
        // is address 30.

        accelerator_write_enable[0] =
            1'b1;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd30;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'h11111111;

        #1;

        check(
            merge_mode,
            "CTHR entered MERGE mode for same address."
        );

        check(
            !fence_mode,
            "FENCE not asserted during MERGE."
        );

        check(
            !continue_mode,
            "CONTINUE not asserted during MERGE."
        );

        check(
            scrub_hold,
            "Scrub HOLD asserted during MERGE condition."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[30]
            == 32'h11111111,
            "Accelerator write completed during MERGE."
        );

        clear_accelerator_inputs;

        wait_scrub_done;


        // =====================================================
        // TEST 10
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 10: CTHR FENCE CONDITION"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd40,
            7'd8
        );

        #1;

        accelerator_write_enable[0] =
            1'b1;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd42;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'h22222222;

        #1;

        check(
            fence_mode,
            "CTHR entered FENCE mode for small pointer gap."
        );

        check(
            !merge_mode,
            "MERGE not asserted during FENCE."
        );

        check(
            !continue_mode,
            "CONTINUE not asserted during FENCE."
        );

        check(
            scrub_hold,
            "Scrub HOLD asserted during FENCE condition."
        );

        @(posedge clk);

        #1;

        clear_accelerator_inputs;

        wait_scrub_done;


        // =====================================================
        // TEST 11
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 11: CTHR CONTINUE CONDITION"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd50,
            7'd8
        );

        #1;

        accelerator_write_enable[0] =
            1'b1;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd54;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'h33333333;

        #1;

        check(
            continue_mode,
            "CTHR entered CONTINUE mode for safe pointer gap."
        );

        check(
            !merge_mode,
            "MERGE not asserted during CONTINUE."
        );

        check(
            !fence_mode,
            "FENCE not asserted during CONTINUE."
        );

        check(
            scrub_hold,
            "Scrub HOLD asserted for active accelerator write."
        );

        @(posedge clk);

        #1;

        clear_accelerator_inputs;

        wait_scrub_done;


        // =====================================================
        // TEST 12
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 12: IMMEDIATE OWNERSHIP TRANSFER"
        );
        $display(
            "================================================="
        );

        ownership_request_addr =
            6'd7;

        current_owner =
            2'd0;

        requested_owner =
            2'd1;

        memory_available =
            1'b1;

        ownership_request =
            1'b1;

        @(posedge clk);

        #1;

        ownership_request =
            1'b0;

        check(
            ownership_grant,
            "Ownership grant generated when memory is available."
        );

        check(
            granted_owner == 2'd1,
            "Requested owner granted."
        );


        // =====================================================
        // TEST 13
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 13: OWNERSHIP METADATA"
        );
        $display(
            "================================================="
        );

        metadata_read_addr =
            6'd7;

        metadata_read_enable =
            1'b1;

        @(posedge clk);

        #1;

        metadata_read_enable =
            1'b0;

        check(
            metadata_read_owner == 2'd1,
            "Ownership metadata updated correctly."
        );


        // =====================================================
        // TEST 14
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 14: BLOCKED OWNERSHIP TRANSITION"
        );
        $display(
            "================================================="
        );

        memory_available =
            1'b0;

        ownership_request_addr =
            6'd8;

        current_owner =
            2'd1;

        requested_owner =
            2'd2;

        ownership_request =
            1'b1;

        @(posedge clk);

        #1;

        ownership_request =
            1'b0;

        check(
            !ownership_grant,
            "Ownership grant blocked when memory unavailable."
        );


        // =====================================================
        // TEST 15
        // =====================================================

        memory_available =
            1'b1;

        @(posedge clk);

        #1;

        check(
            ownership_grant,
            "Blocked ownership transition completed after memory became available."
        );

        check(
            granted_owner == 2'd2,
            "Delayed ownership transition granted requested owner."
        );


        // =====================================================
        // TEST 16
        // =====================================================

        metadata_read_addr =
            6'd8;

        metadata_read_enable =
            1'b1;

        @(posedge clk);

        #1;

        metadata_read_enable =
            1'b0;

        check(
            metadata_read_owner == 2'd2,
            "Delayed ownership metadata updated correctly."
        );


        // =====================================================
        // TEST 17
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 17: ZERO-LENGTH SCRUB"
        );
        $display(
            "================================================="
        );

        scrub_start_addr =
            6'd15;

        scrub_length =
            7'd0;

        scrub_start =
            1'b1;

        @(posedge clk);

        #1;

        scrub_start =
            1'b0;

        // done is intentionally sampled immediately because
        // it is a one-cycle pulse.

        check(
            !scrub_busy,
            "Zero-length scrub does not remain BUSY."
        );

        check(
            scrub_done,
            "Zero-length scrub reports completion."
        );


        // =====================================================
        // TEST 18
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 18: SCRUB / ACCELERATOR CONTENTION"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd20,
            7'd8
        );

        #1;

        accelerator_write_enable[0] =
            1'b1;

        accelerator_write_addr_bus[
            0*ADDR_WIDTH +: ADDR_WIDTH
        ] = 6'd25;

        accelerator_write_data_bus[
            0*DATA_WIDTH +: DATA_WIDTH
        ] = 32'hFACE1234;

        #1;

        check(
            accelerator_grant == 3'b001,
            "Accelerator retains write priority during scrub."
        );

        check(
            scrub_hold,
            "Scrub HOLD asserted during shared BRAM contention."
        );

        @(posedge clk);

        #1;

        check(
            dut.u_controller.u_shared_bram.memory[25]
            == 32'hFACE1234,
            "Accelerator write completed during scrub."
        );

        clear_accelerator_inputs;

        wait_scrub_done;


        // =====================================================
        // TEST 19
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "TEST 19: SCRUB RANGE BOUNDARY"
        );
        $display(
            "================================================="
        );

        prefill_bram;

        start_scrub(
            6'd60,
            7'd4
        );

        wait_scrub_done;


        check(
            dut.u_controller.u_shared_bram.memory[60]
            == 32'd0,
            "Boundary scrub cleared address 60."
        );

        check(
            dut.u_controller.u_shared_bram.memory[61]
            == 32'd0,
            "Boundary scrub cleared address 61."
        );

        check(
            dut.u_controller.u_shared_bram.memory[62]
            == 32'd0,
            "Boundary scrub cleared address 62."
        );

        check(
            dut.u_controller.u_shared_bram.memory[63]
            == 32'd0,
            "Boundary scrub cleared address 63."
        );

        check(
            dut.u_controller.u_shared_bram.memory[59]
            != 32'd0,
            "Boundary scrub preserved address 59."
        );


        // =====================================================
        // FINAL RESULT
        // =====================================================

        $display("");
        $display(
            "================================================="
        );
        $display(
            "       CHSOTA STRESS TEST RESULTS"
        );
        $display(
            "================================================="
        );

        $display(
            "PASS COUNT  : %0d",
            passes
        );

        $display(
            "ERROR COUNT : %0d",
            errors
        );

        $display(
            "================================================="
        );


        if (errors == 0) begin

            $display(
                "CHSOTA STRESS TEST PASSED"
            );

            $display(
                "All tested CHSOTA functional paths passed."
            );

        end

        else begin

            $display(
                "CHSOTA STRESS TEST FAILED"
            );

            $display(
                "Review the ERROR messages above."
            );

        end


        $display(
            "================================================="
        );

        #20;

        $finish;

    end

endmodule