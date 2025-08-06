module uart_top(
    input        clk_3125,     // 3.125 MHz clock
    input        rx,           // UART RX line
    //input        tx_start,     // Signal to start TX from outside (optional)
    input        parity_type,  // Parity type: 0=even, 1=odd

    output       tx,           // UART TX line
    output       rx_complete,  // RX packet processed flag
    output [7:0] rx_msg,       // Received data byte
    output       rx_parity,    // Received parity bit
    output       tx_done       // TX done flag
);

    // Internal register to hold data to transmit
    reg [7:0] tx_data;
    reg       start_tx;

    // Instantiate UART RX
    uart_rx uart_receiver(
        .clk_3125(clk_3125),
        .rx(rx),
        .rx_msg(rx_msg),
        .rx_parity(rx_parity),
        .rx_complete(rx_complete)
    );

    // Instantiate UART TX
    uart_tx uart_transmitter(
        .clk_3125(clk_3125),
        .parity_type(parity_type),
        .tx_start(start_tx),
        .data(tx_data),
        .tx(tx),
        .tx_done(tx_done)
    );

    // Simple example: When RX completes, latch data and start transmission
    always @(posedge clk_3125) begin
        start_tx <= 0;  // default no transmission start
        if (rx_complete) begin
            tx_data <= rx_msg;  // load data received
            start_tx <= 1;      // start TX immediately
        end
    end

endmodule