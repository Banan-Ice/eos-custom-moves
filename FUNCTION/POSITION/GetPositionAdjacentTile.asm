;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetPositionAdjacentTile.asm"

GetPositionAdjacentTile:
    ;-------------------------------------------------------------
    ; Calculates an adjacent tile from a position and a direction.
    ;
    ; r0: Position pointer (X/Y, signed 16-bit each)
    ; r1: Direction (0..7)
    ; r2: Destination position pointer
    ;
    ; Output:
    ;   [r2]   = Destination X
    ;   [r2+2] = Destination Y
    ;-------------------------------------------------------------

        ldr r3,=DIRECTIONS_XY
        add r3,r3,r1,lsl #2

        ldrsh r1,[r3]          ; Direction X
        ldrsh r12,[r3,#2]      ; Direction Y

        ldrsh r3,[r0]          ; Position X
        add r3,r3,r1
        strh r3,[r2]           ; Destination X

        ldrsh r3,[r0,#2]       ; Position Y
        add r3,r3,r12
        strh r3,[r2,#2]        ; Destination Y

        bx lr

.pool