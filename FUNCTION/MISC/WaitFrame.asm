;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef AdvanceFrame
        .definelabel AdvanceFrame, 0x22EA990
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/WaitFrame.asm"

WaitFrame:
    ;-----------------------------------------------------------------
    ; Waits for a specified number of frames.
    ;
    ; r0: Number of frames to wait
    ;-----------------------------------------------------------------

        push {r4,lr}

        mov r4,r0           ; Frame counter

        cmp r4,#0
        ble @@end           ; No wait if <= 0

    @@wait_loop:

        mov r0,#0
        bl AdvanceFrame

        subs r4,r4,#1
        bne @@wait_loop

    @@end:

        pop {r4,pc}