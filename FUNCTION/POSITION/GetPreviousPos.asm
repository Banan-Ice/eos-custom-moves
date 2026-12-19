GetPreviousPos:
    ;-----------------------------------------------------------------
    ; Retrieves the user's last four recorded positions.
    ;
    ; r0: User entity pointer
    ;
    ; returns:
    ;   r0: Previous position -1 (packed X/Y)
    ;   r1: Previous position -2 (packed X/Y)
    ;   r2: Previous position -3 (packed X/Y)
    ;   r3: Previous position -4 (packed X/Y)
    ;-----------------------------------------------------------------
        ldr r12,[r0,#0xB4]        ; Monster structure

        ldrh r0,[r12,#0x6A]       ; -1 X
        ldrh r1,[r12,#0x6C]       ; -1 Y
        orr r0,r0,r1,lsl #16

        ldrh r1,[r12,#0x6E]       ; -2 X
        ldrh r2,[r12,#0x70]       ; -2 Y
        orr r1,r1,r2,lsl #16

        ldrh r2,[r12,#0x72]       ; -3 X
        ldrh r3,[r12,#0x74]       ; -3 Y
        orr r2,r2,r3,lsl #16

        ldrh r3,[r12,#0x76]       ; -4 X
        ldrh r12,[r12,#0x78]      ; -4 Y
        orr r3,r3,r12,lsl #16

        bx lr