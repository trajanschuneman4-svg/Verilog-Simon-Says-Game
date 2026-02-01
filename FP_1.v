module simon_game(
    input  wire       clk,       
    input  wire [3:0] btn,       
    output reg  [3:0] led,       
    output reg  [7:0] D0_seg,    
    output reg  [3:0] D0_a       
);

//Clock divider (0.5 sec tick)

reg [25:0] counter;
reg tick;

always @(posedge clk) begin
    if (counter >= 50000000 - 1) begin
        counter <= 0;
        tick <= 1;
    end else begin
        counter <= counter + 1;
        tick <= 0;
    end
end

//Button debouncing/find rising edge

reg [3:0] btn_sync1, btn_sync2, btn_prev;
wire [3:0] btn_pressed;
wire [3:0] btn_rising;

always @(posedge clk) begin
    btn_sync1 <= btn;
    btn_sync2 <= btn_sync1;
    btn_prev  <= btn_pressed;
end

assign btn_pressed = btn_sync2;
assign btn_rising = btn_pressed & btn_prev;

//Random number generator using linear feedback shift reg 

reg [7:0] lfsr = 8'b10101010;

always @(posedge clk) begin
    lfsr <= {lfsr[6:0], lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3]};
end

wire [1:0] random_led = lfsr[1:0];

//State machine

reg [2:0] state = INIT;
localparam INIT         = 0;
localparam SHOW_START   = 1;
localparam SHOW_PATTERN = 2;
localparam WAIT_INPUT   = 3;
localparam CHECK_INPUT  = 4;
localparam CORRECT      = 5;
localparam WRONG        = 6;
localparam NEXT_LEVEL   = 7;

reg [1:0] pattern [0:15];
reg [3:0] level = 0;
reg [3:0] show_index = 0;
reg [3:0] input_index = 0;
reg [3:0] wait_count = 0;
reg [1:0] last_pressed = 0;

//Initial led state
initial begin
    led = 4'b0000;
end

always @(posedge clk) begin
    
    //Wait for input by checking btn inputs every cycle
    if (state == WAIT_INPUT) begin
        led <= 4'b0000;  
        
        if (btn_rising == 4'b0001 || btn_rising == 4'b0010 ||
            btn_rising == 4'b0100 || btn_rising == 4'b1000) begin
            
            case (btn_rising)
                4'b0001: last_pressed <= 2'd0;
                4'b0010: last_pressed <= 2'd1;
                4'b0100: last_pressed <= 2'd2;
                4'b1000: last_pressed <= 2'd3;
            endcase
            
            led <= btn_rising;  
            state <= CHECK_INPUT;
        end
    end
    
    //Shows pressed buttons on LEDs
    if (state == CHECK_INPUT) begin
        led <= btn_pressed; 
        
        //Check last pressed button 
        case (last_pressed)
            2'd0: begin
                if (btn_pressed[0] == 1'b0) begin
                    led <= 4'b0000;
                    if (last_pressed == pattern[input_index]) begin
                        state <= CORRECT;
                    end else begin
                        state <= WRONG;
                    end
                end
            end
            2'd1: begin
                if (btn_pressed[1] == 1'b0) begin
                    led <= 4'b0000;
                    if (last_pressed == pattern[input_index]) begin
                        state <= CORRECT;
                    end else begin
                        state <= WRONG;
                    end
                end
            end
            2'd2: begin
                if (btn_pressed[2] == 1'b0) begin
                    led <= 4'b0000;
                    if (last_pressed == pattern[input_index]) begin
                        state <= CORRECT;
                    end else begin
                        state <= WRONG;
                    end
                end
            end
            2'd3: begin
                if (btn_pressed[3] == 1'b0) begin
                    led <= 4'b0000;
                    if (last_pressed == pattern[input_index]) begin
                        state <= CORRECT;
                    end else begin
                        state <= WRONG;
                    end
                end
            end
        endcase
    end
    
    //Tick state updater
    if (tick) begin
        case (state)
            
            INIT: begin
                level <= 1;
                show_index <= 0;
                input_index <= 0;
                wait_count <= 0;
                led <= 4'b0000;
                pattern[0] <= random_led;
                state <= SHOW_START;
            end
            
            SHOW_START: begin
                show_index <= 0;
                wait_count <= 0;
                led <= 4'b0000;
                state <= SHOW_PATTERN;
            end
            
            SHOW_PATTERN: begin
                if (wait_count == 0) begin
                    case (pattern[show_index])
                        2'd0: led <= 4'b0001;
                        2'd1: led <= 4'b0010;
                        2'd2: led <= 4'b0100;
                        2'd3: led <= 4'b1000;
                    endcase
                    wait_count <= 1;
                end
                else if (wait_count == 1) begin
                    wait_count <= 2;
                end
                else begin
                    led <= 4'b0000;
                    
                    if (show_index < level - 1) begin
                        show_index <= show_index + 1;
                        wait_count <= 0;
                    end else begin
                        input_index <= 0;
                        state <= WAIT_INPUT;
                    end
                end
            end
            
            CORRECT: begin
                if (input_index < level - 1) begin
                    input_index <= input_index + 1;
                    state <= WAIT_INPUT;
                end else begin
                    wait_count <= 0;
                    state <= NEXT_LEVEL;
                end
            end
            
            WRONG: begin
                if (wait_count < 4) begin
                    led <= (wait_count[0]) ? 4'b1111 : 4'b0000;
                    wait_count <= wait_count + 1;
                end else begin
                    led <= 4'b0000;
                    state <= INIT;
                end
            end
            
            NEXT_LEVEL: begin
                if (wait_count == 0) begin
                    led <= 4'b1111;
                    wait_count <= 1;
                end else begin
                    led <= 4'b0000;
                    
                    if (level < 16) begin
                        level <= level + 1;
                        pattern[level] <= random_led;
                    end
                    
                    state <= SHOW_START;
                end
            end
            
        endcase
    end
end

//7-seg to show level

always @(*) begin
    case (level)
        4'd0:  D0_seg = 8'b11000000;  // 0
        4'd1:  D0_seg = 8'b11111001;  // 1
        4'd2:  D0_seg = 8'b10100100;  // 2
        4'd3:  D0_seg = 8'b10110000;  // 3
        4'd4:  D0_seg = 8'b10011001;  // 4
        4'd5:  D0_seg = 8'b10010010;  // 5
        4'd6:  D0_seg = 8'b10000010;  // 6
        4'd7:  D0_seg = 8'b11111000;  // 7
        4'd8:  D0_seg = 8'b10000000;  // 8
        4'd9:  D0_seg = 8'b10010000;  // 9
        default: D0_seg = 8'b11111111; // blank
    endcase
    
    D0_a = 4'b1110;
end

endmodule