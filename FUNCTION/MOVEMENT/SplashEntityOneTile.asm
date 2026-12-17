;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef MakeMonsterIdleInDirectionIfValid
    .definelabel MakeMonsterIdleInDirectionIfValid, 0x230542C
.endif
.ifndef PlayEffectAnimationEntityStandard
    .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
.endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------
; .include "lib/GetAlignedTileAndEntity.asm"
; .include "lib/CanForceMoveToTile.asm"
; .include "lib/MoveForwardOneTileAnimation.asm"
; .include "lib/MoveForwardOneTile.asm"
; (And MoveForwardOneTile's own dependencies.)

SplashEntityOneTile:
    ;-----------------------------------------------------------------
    ; Find the first traversable and unoccupied adjacent tile around the
    ; target, beginning in the preferred direction, then move toward it.
    ; If none is available, do not move.
    ;
    ; r0: Pusher entity pointer
    ; r1: Target entity pointer
    ; r2: Preferred absolute direction (0..7)
    ;
    ; return r0: 1 = moved one tile, 0 = did not move
    ;-----------------------------------------------------------------

        cmp r0,#0
        beq @@invalid
        cmp r1,#0
        beq @@invalid
        cmp r0,r1
        beq @@invalid

        push {r4-r7,r10,lr}   
        sub sp,sp,#8              ; Temporary destination XY

        mov r4,r1                 ; Target
        and r5,r2,#7              ; Preferred absolute direction

        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@fail
        ldrb r6,[r0,#0x4C]        ; Original target facing

        mov r7,#0                 ; Search index

    @@search:
        ; Compute candidate relative to target facing.
        ldr r0,=splash_priority
        ldrb r10,[r0,r7]
        add r10,r10,r5
        and r10,r10,#7            ; Absolute candidate direction

        sub r2,r10,r6
        and r2,r2,#7              ; Relative to target's original facing
        mov r0,r4                 ; Target
        mov r1,#1                 ; One tile away
        bl GetAlignedTileAndEntity
        cmp r2,#0                 ; Invalid tile
        beq @@next
        cmp r3,#0                 ; Occupied tile
        bne @@next

        ; Validate terrain/diagonal rules.
        strh r0,[sp]
        strh r1,[sp,#2]
        mov r0,r4
        mov r1,sp                 ; Candidate position
        mov r2,#0                 ; Already checked monster occupancy
        mov r3,#0                 ; Do not cut diagonal corners
        bl CanForceMoveToTile
        cmp r0,#2                 ; 2=walkable, 3=forced terrain
        bge @@move

    @@next:
        add r7,r7,#1
        cmp r7,#8
        blt @@search
        b @@fail                  ; No accessible adjacent tile

    @@move:
        ; Face the selected direction before moving.
        mov r0,r4
        mov r1,r10
        bl MakeMonsterIdleInDirectionIfValid

        ; Move Forward
        mov r0,r4                 ; Target
        mov r1,#1                 ; Resolve arrival effects
        mov r2,#6                 ; 6 frames
        bl MoveForwardOneTile
        cmp r0,#0
        movne r0,#1       
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r7,r10,pc}

    @@invalid:
        mov r0,#0
        bx lr

;-----------------------------------------------------------------;
;                        PRIORITY TABLE                           ;
;-----------------------------------------------------------------;
.align 4
splash_priority:
    .db 0,7,1,6,2,5,4,3

.align 4
.pool