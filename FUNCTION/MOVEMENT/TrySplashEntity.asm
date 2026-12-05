;-----------------------------------------------------------------
; NATIVE DEPENDENCIES
;-----------------------------------------------------------------

    .ifndef CannotStandOnTile
        .definelabel CannotStandOnTile, 0x23006C8
    .endif
    .ifndef DIRECTIONS_XY
        .definelabel DIRECTIONS_XY, 0x2352328
    .endif
    .ifndef GetDirectionTowardsPosition
        .definelabel GetDirectionTowardsPosition, 0x22E99D0
    .endif
    .ifndef MakeMonsterIdleInDirection
        .definelabel MakeMonsterIdleInDirection, 0x2305528
    .endif
    .ifndef ChangeMonsterAnimation
        .definelabel ChangeMonsterAnimation, 0x23053D4
    .endif
    .ifndef IncrementEntityPixelPosXY
        .definelabel IncrementEntityPixelPosXY, 0x22E23D0
    .endif
    .ifndef AdvanceFrame
        .definelabel AdvanceFrame, 0x22EA990
    .endif
    .ifndef MoveMonsterToPos
        .definelabel MoveMonsterToPos, 0x22F8FFC
    .endif
    .ifndef UpdateEntityPixelPos
        .definelabel UpdateEntityPixelPos, 0x22E2380
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

; .include "lib/CanSplash.asm"
; .include "lib/CheckTileTriggers.asm"

TrySplashEntity:
    ;-----------------------------------------------------------------
    ; Pushes a target to the first valid adjacent tile, prioritizing
    ; the requested push direction and nearby directions.
    ; The target faces the pusher while moving backwards.
    ;
    ; r0: Pusher entity pointer
    ; r1: Target entity pointer
    ; r2: Preferred push direction (0..7)
    ;
    ; return r0: 1 = moved, 0 = no available adjacent tile / invalid
    ;-----------------------------------------------------------------

        push {r4-r8,r10-r11,lr}
        sub sp,sp,#8

        mov r4,r0                  ; Pusher
        mov r5,r1                  ; Target
        and r8,r2,#7               ; Preferred direction

        cmp r4,#0
        beq @@fail
        cmp r5,#0
        beq @@fail
        cmp r4,r5
        beq @@fail

        ; Check for at least one valid adjacent tile
        mov r0,r5
        bl CanSplash
        cmp r0,#0
        beq @@fail

        ; Relative direction priority: 0, -1, +1, -2, +2, -3, +4, +3
        mov r11,#0

    @@find_tile:

        ldr r0,=splash_priority
        ldrb r10,[r0,r11]
        add r10,r10,r8
        and r10,r10,#7

        ; Direction vector in tile units
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r10,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]

        ; Candidate position: target + direction
        ldrsh r0,[r5,#0x4]
        add r0,r0,r6
        strh r0,[sp]
        ldrsh r0,[r5,#0x6]
        add r0,r0,r7
        strh r0,[sp,#2]

        mov r0,r5
        mov r1,sp
        bl CannotStandOnTile
        cmp r0,#0
        beq @@tile_found

        add r11,r11,#1
        cmp r11,#8
        blt @@find_tile
        b @@fail

    @@tile_found:

        ; Face the pusher; overlapping positions use opposite push direction
        ldr r0,[r5,#0x4]
        ldr r1,[r4,#0x4]
        cmp r0,r1
        beq @@overlap_facing

        add r0,r5,#0x4           ; Target origin
        add r1,r4,#0x4           ; Pusher destination
        bl GetDirectionTowardsPosition
        and r11,r0,#7
        b @@animate

    @@overlap_facing:

        add r11,r8,#4
        and r11,r11,#7

    @@animate:

        ; Graphical movement is independent of sprite facing
        mov r6,r6,lsl #10
        mov r7,r7,lsl #10

        mov r0,r5
        mov r1,r11
        bl MakeMonsterIdleInDirection

        mov r0,r5
        mov r1,#6                 ; Hurt animation
        mov r2,r11                ; Face pusher
        bl ChangeMonsterAnimation

        mov r10,#6
    @@walk_loop:
        mov r0,r5
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY

        mov r0,#0
        bl AdvanceFrame

        subs r10,r10,#1
        bne @@walk_loop

        ; Commit the target's logical position
        mov r0,r5
        ldrsh r1,[sp]
        ldrsh r2,[sp,#2]
        mov r3,#0
        bl MoveMonsterToPos

        mov r0,r5
        mov r1,#0
        bl UpdateEntityPixelPos

        mov r0,r5
        mov r1,r11
        bl MakeMonsterIdleInDirection

        ; Activate the destination tile's effects
        mov r0,r5
        bl CheckTileTriggers

        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r8,r10-r11,pc}

;-----------------------------------------------------------------;
;                        PRIORITY TABLE                           ;
;-----------------------------------------------------------------;

splash_priority:
    .db 0,7,1,6,2,5,4,3
.align 4
.pool
