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
    ; Smoothly rotates an entity toward an ABSOLUTE direction (0..7).
    ; Takes the shortest path, rotating by 45 degrees every 3 frames.
    ; A 180-degree tie (4 steps) rotates in increasing direction order.
    ;
    ; r0: Entity pointer
    ; r1: Desired absolute direction (0..7)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        mov r4,r0                     ; Entity
        cmp r4,#0
        beq @@end
        ldr r0,[r4,#0xB4]            ; Monster info
        cmp r0,#0
        beq @@end

        ; Find the shortest signed angular difference between the
        ; current direction and the desired ABSOLUTE direction.
        ldrb r5,[r0,#0x4C]           ; Current direction
        and r5,r5,#7
        and r6,r1,#7                  ; Desired direction
        sub r6,r6,r5                  ; Desired - current
        and r6,r6,#7                  ; Difference in 0..7
        cmp r6,#4
        subgt r6,r6,#8                ; 5..7 -> -3..-1
        cmp r6,#0
        beq @@end                     ; Already facing the destination

        ; Convert signed difference to an unsigned step count and a sign.
        mov r8,#1                     ; Increasing direction numbers
        rsblt r6,r6,#0                ; Negative: absolute step count
        movlt r8,#-1                  ; Negative: decrease direction

    @@rotation_loop:
        add r5,r5,r8
        and r5,r5,#7

        mov r0,r4
        mov r1,r5
        bl MakeMonsterIdleInDirection

        mov r7,#3                     ; 3 frames between 45-degree steps
    @@frame_loop:
        mov r0,#0
        bl AdvanceFrame
        subs r7,r7,#1
        bne @@frame_loop

        subs r6,r6,#1
        bne @@rotation_loop

    @@end:
        pop {r4-r8,pc}