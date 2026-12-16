;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/CanMoveForward.asm"
    ; .include "lib/MoveForwardOneTile.asm"
    ; .include "lib/MoveForwardOneTileAnimation.asm"
    ; .include "lib/DealCollisionDamage.asm"
    ; .include "lib/MoveForward.asm"

MoveForward:
    ;-----------------------------------------------------------------
    ; Moves an entity forward by up to N tiles.
    ; Stops after a secondary terrain penalty if arrival effects are enabled.
    ;
    ; r0: Entity pointer
    ; r1: Maximum number of tiles
    ; r2: Resolve arrival effects (0 = no, nonzero = yes)
    ; r3: Animation duration (3, 6, 12, 24 frames; otherwise 12)
    ;
    ; return:
    ;   r0: Number of tiles actually moved
    ;   r1: Last successful MoveForwardOneTile result
    ;       0 = No tile moved
    ;       1 = Moved without secondary terrain penalty
    ;       2 = Moved with secondary terrain penalty
    ;   r2: Stop reason
    ;       0 = Distance limit reached
    ;       1 = Blocked terrain / forbidden diagonal (wall collision applied)
    ;       2 = MoveForwardOneTile failed (e.g. immobilized)
    ;       3 = Secondary terrain penalty applied
    ;       4 = Invalid entity or negative distance
    ;       5 = Next destination occupied by another monster
    ;
    ; Note: r1 records the LAST SUCCESSFUL step. If a later attempt
    ; fails, r1 still describes the preceding completed step.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}             ; 24 bytes
        sub sp,sp,#8   

        mov r4,r0                   ; Entity
        mov r5,r1                   ; Remaining tiles
        mov r8,r2                   ; Arrival resolution flag
        str r3,[sp]                 ; Animation duration
        mov r6,#0                   ; Number of tiles moved
        mov r7,#0                   ; Last successful step result

        cmp r4,#0
        beq @@invalid
        cmp r5,#0
        blt @@invalid

    @@movement_loop:
        cmp r5,#0
        beq @@limit

        ; Check next destination (including monster occupancy).
        mov r0,r4
        bl CanMoveForward
        cmp r0,#0
        beq @@blocked
        cmp r0,#2
        beq @@occupied

        ; Move one tile and optionally resolve arrival effects.
        mov r0,r4
        mov r1,r8
        ldr r2,[sp]                 ; Animation duration
        bl MoveForwardOneTile
        cmp r0,#0
        beq @@move_failed

        ; Successful movement: save result and count the step.
        mov r7,r0
        add r6,r6,#1
        sub r5,r5,#1

        ; Stop if ResolveEntityArrival reported a penalty.
        cmp r7,#2
        beq @@penalty

        b @@movement_loop

    @@limit:
        mov r2,#0
        b @@end

    @@blocked:
        ; A blocked destination (including forbidden diagonal) causes
        ; one wall collision. An occupied tile never reaches this branch.
        mov r0,r4                   ; Moving entity takes collision damage
        mov r1,r5                   ; Number of tiles remaining
        mov r2,#COLLISION_WALL      ; Wall collision
        bl DealCollisionDamage
        mov r2,#1                   ; Stop reason: blocked
        b @@end

    @@occupied:
        mov r2,#5                   ; Stop reason: occupied
        b @@end

    @@move_failed:
        mov r2,#2
        b @@end

    @@penalty:
        mov r2,#3
        b @@end

    @@invalid:
        mov r2,#4

    @@end:
        mov r0,r6
        mov r1,r7
        add sp,sp,#8
        pop {r4-r8,pc}

.pool