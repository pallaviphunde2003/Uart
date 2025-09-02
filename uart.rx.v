module uart_rx(
    input clk_3125,
    input rx,
    output reg [7:0] rx_msg,
    output reg rx_parity,
    output reg rx_complete
    );



parameter IDLE = 3'b000,
          START = 3'b001,
          DATA = 3'b010,
          PARITY = 3'b011,
          STOP = 3'b100,
          CLEAN = 3'b101,
          clk_bps = 5'd27;      // Number of clk_3125 cycles per baud period

// Internal registers for FSM operation
reg [2:0] state = IDLE;        // Current FSM state
reg [2:0] bit_index = 7;       // Tracks bits (from MSB 7 down to LSB 0)
reg [5:0] clk_counter = 0;     // Counts clock cycles per bit period
reg [7:0] data_buffer = 0;     // Temporary storage of received bits
reg       parity_bit = 0;      // Received parity bit
reg       data_parity;         // Computed parity over data_buffer

// Initialize outputs to zero
initial begin
    rx_msg = 8'b0;
    rx_parity = 0;
    rx_complete = 0;
end

always @(posedge clk_3125)
begin
    case(state)

        // Wait for start bit (rx line goes low)
        IDLE: begin
            clk_counter = 0;
            rx_complete = 0;
            if (rx == 1'b0) begin
                state = START;
            end
            else begin
                state = IDLE;
            end
        end

        // Validate start bit by sampling in the middle of the bit duration
        START: begin
            rx_complete = 0;
            parity_bit = 0;
            if (clk_counter < (clk_bps / 2)) begin
                clk_counter = clk_counter + 1;
            end
            else begin
                if (rx == 1'b0) begin
                    clk_counter = 0;
                    state = DATA;
                end
                else begin
                    state = IDLE;  // False start bit detected, go back idle
                end
            end
        end

        // Receive 8 data bits, sampled at each full bit period
        DATA: begin
            if (clk_counter < (clk_bps - 1)) begin
                clk_counter = clk_counter + 1;
                state = DATA;
            end
            else begin
                clk_counter = 0;
                data_buffer[bit_index] = rx;  // Sample bit at bit_index

                if (bit_index == 0) begin
                    bit_index = 7;             // Reset bit index for next frame
                    state = PARITY;            // Move to parity bit reception
                end
                else begin
                    bit_index = bit_index - 1'b1;  // Move to next bit index
                    state = DATA;
                end
            end
        end

        // Receive parity bit
        PARITY: begin
            if (clk_counter < (clk_bps - 1)) begin
                clk_counter = clk_counter + 1;
                state = PARITY;
            end
            else begin
                parity_bit = rx;              // Sample parity bit
                data_parity = ^data_buffer;  // Calculate parity over data bits (even parity)
                clk_counter = 0;
                state = STOP;                 // Next is stop bit
            end
        end

        // Wait for stop bit duration
        STOP: begin
            if (clk_counter < ((3 * clk_bps) / 2)) begin
                clk_counter = clk_counter + 1;
                state = STOP;
            end
            else begin
                rx_complete = 1'b1;          // Frame received completely
                if (parity_bit == data_parity) begin
                    rx_msg = data_buffer;    // Parity check passed, update msg
                end
                else begin
                    rx_msg = 8'b00111111;    // Parity check failed, error char '?'
                end
                rx_parity = parity_bit;
                clk_counter = 1'b1;          // Reset timing for next frame
                state = START;               // Go back to start bit detection for next frame
            end
        end

      

        default: state = IDLE;

    endcase
end



endmodule
