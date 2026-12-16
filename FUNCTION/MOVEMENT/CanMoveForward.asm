;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetAlignedTileAndEntity.asm"
    ; .include "lib/CanForceMoveToTile.asm"
    ; .include "lib/CanMoveForward.asm"

CanMoveForward:
    ;-----------------------------------------------------------------
    ; Checks whether an entity can move one tile forward, including
    ; forced-movement exceptions for secondary terrain and chasms.
    ;
    ; r0: Entity pointer
    ;
    ; return:
    ;   r0: 0 = blocked / invalid
    ;       1 = destination allowed
    ;       2 = destination occupied by another monster
    ;   r1: Front tile X
    ;   r2: Front tile Y 
    ;-----------------------------------------------------------------

        push {r4-r6,lr}
        sub sp,sp,#8              ; Destination XY; 8-byte alignment

        mov r4,r0                  ; Entity pointer
        cmp r4,#0
        beq @@invalid

        ; Calculate the destination one tile ahead, using current facing.
        mov r0,r4                 ; Entity pointer
        mov r1,#1                 ; Distance: one tile forward
        mov r2,#0                 ; Relative direction: current facing
        bl GetAlignedTileAndEntity
        mov r5,r0                 ; Save X for return
        mov r6,r1                 ; Save Y for return

        strh r5,[sp]              ; Position X (int16)
        strh r6,[sp,#2]           ; Position Y (int16)

        ; Allow normal tiles and secondary/chasm terrain exceptions,
        ; but reject walls and other monsters.
        mov r0,r4
        mov r1,sp                 ; Destination position pointer
        mov r2,#1                 ; Check monster occupancy
        mov r3,#0                 ; No corner cutting
        bl CanForceMoveToTile     ; 0=blocked, 1=occupied, 2/3=allowed

        ; Normalize terrain results, preserving occupancy separately.
        cmp r0,#1
        moveq r0,#2               ; Occupied -> 2
        movgt r0,#1               ; Allowed (2/3) -> 1
        ; Blocked (0) remains 0
        b @@end

    @@invalid:
        mov r0,#0
        mov r5,#0
        mov r6,#0

    @@end:
        mov r1,r5                  ; Front tile X
        mov r2,r6                  ; Front tile Y
        add sp,sp,#8
        pop {r4-r6,pc}

.pool