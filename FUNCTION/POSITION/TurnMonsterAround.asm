;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MakeMonsterIdleInDirection
        .definelabel MakeMonsterIdleInDirection, 0x2305528
    .endif

    .ifndef AdvanceFrame
        .definelabel AdvanceFrame, 0x22EA990
    .endif

TurnMonsterAround:
    ;-----------------------------------------------------------------
    ; Rotates a monster by a configurable number of 45-degree steps.
    ; Each step updates the facing and waits 3 frames.
    ;
    ; r0: Entity pointer
    ; r1: Signed number of direction steps
    ;     +4 = 180 degrees
    ;     +1 = one step in increasing direction order
    ;     -1 = one step in decreasing direction order
    ;      0 = no rotation
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        ; Preserve arguments and choose the direction of rotation.
        mov r4,r0
        mov r6,r1                     ; Number of 45-degree steps
        cmp r6,#0
        beq @@end                     ; Nothing to rotate

        mov r8,#1                     ; Positive: increment direction
        cmp r6,#0
        rsblt r6,r6,#0                ; Negative: use absolute step count
        movlt r8,#-1                  ; Negative: decrement direction

        ; Get current direction
        ldr r0,[r4,#0xB4]
        ldrb r5,[r0,#0x4C]

    @@rotation_loop:

        ; Rotate one 45-degree step (forward or backward).
        add r5,r5,r8
        and r5,r5,#7

        ; Update monster direction and animation
        mov r0,r4
        mov r1,r5
        bl MakeMonsterIdleInDirection

        ; Wait 3 frames before next rotation
        mov r7,#3

    @@frame_loop:

        mov r0,#0
        bl AdvanceFrame

        subs r7,r7,#1
        bne @@frame_loop

        ; Next rotation
        subs r6,r6,#1
        bne @@rotation_loop

    @@end:
        pop {r4-r8,pc}