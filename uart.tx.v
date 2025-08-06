/*
Module UART Transmitter

Input:  clk_3125 - 3125 KHz clock
        parity_type - even(0)/odd(1) parity type
        tx_start - signal to start the communication.
        data    - 8-bit data line to transmit

Output: tx      - UART Transmission Line
        tx_done - message transmitted flag
*/

module uart_tx(
    input clk_3125,
    input parity_type,
    input tx_start,
    input [7:0] data,
    output reg tx,
    output reg tx_done
);


localparam START  = 3'd0;
localparam DATA   = 3'd1;
localparam PARITY = 3'd2;
localparam STOP   = 3'd3;
localparam IDLE   = 3'd4;
localparam clk_bps = 26;  // Number of clk_3125 cycles per bit period

reg [4:0] clk_counter = 5'd0;
reg [2:0] state;
reg [2:0] bit_index;

initial begin
    tx = 1;          // Idle line is high
    tx_done = 0;
    state = IDLE;
    bit_index = 7;
end

always @(posedge clk_3125) begin
    case (state)

    IDLE: begin
        tx_done <= 0;
        clk_counter <= 0;
        bit_index <= 7;
        tx <= 1;        // Idle state, line is high for UART
        if (tx_start == 1) begin
            state <= START;
        end else begin
            state <= IDLE;
        end
    end

    START : begin
        tx <= 0;        // Start bit is low
        if (clk_counter < clk_bps - 1) begin
            clk_counter <= clk_counter + 1;
        end else begin
            clk_counter <= 0;
            state <= DATA;
        end
    end

    DATA: begin
        tx <= data[bit_index]; // Transmit each data bit

        if (clk_counter < clk_bps - 1) begin
            clk_counter <= clk_counter + 1;
        end else begin
            clk_counter <= 0;
            if (bit_index == 0) begin
                bit_index <= 7;
                state <= PARITY; // After last data bit, go to parity
            end else begin
                bit_index <= bit_index - 1'b1;
            end
        end
    end

    PARITY: begin
        tx <= parity_type ? ~(^data) : (^data);  // Odd or even parity bit

        if (clk_counter < clk_bps - 1) begin
            clk_counter <= clk_counter + 1;
        end else begin
            clk_counter <= 0;
            tx <= 1;      // Stop bit = high
            state <= STOP;
        end
    end

    STOP: begin
        tx <= 1;  // Stop bit line is held high
        if (clk_counter < clk_bps - 1) begin
            clk_counter <= clk_counter + 1;
        end else begin
            clk_counter <= 0;
            tx_done <= 1;    // Transmission complete flag
            state <= IDLE;
        end
    end

    default: state <= IDLE;

    endcase
end



endmodule