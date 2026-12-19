;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetDirectionTowardsPosition
        .definelabel GetDirectionTowardsPosition, 0x22E99D0
    .endif
    .ifndef MakeMonsterIdleInDirection
        .definelabel MakeMonsterIdleInDirection, 0x2305528
    .endif
    .ifndef UpdateEntityPixelPos
        .definelabel UpdateEntityPixelPos, 0x22E2380
    .endif
    .ifndef AreEntitiesAdjacent
        .definelabel AreEntitiesAdjacent, 0x22FC084
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/SwapWithEntity.asm"
    ; .include "lib/MoveForwardOneTileTogetherAnimation.asm"
    ; .include "lib/ResolveEntityArrival.asm"
    ; .include "lib/SwapWithAdjacentEntity.asm"

SwapWithAdjacentEntity:
    ;-----------------------------------------------------------------
    ; Swaps places with an adjacent entity using simultaneous walking.
    ; SwapWithEntity checks both entities for immobilization
    ; and validates both destination tiles.
    ; Both entities face each other before the swap/animation.
    ;
    ; r0: User entity pointer
    ; r1: Target entity pointer (must be adjacent, including diagonals)
    ; r2: Resolve arrival effects (0 = no, nonzero = yes)
    ;
    ; return r0: 1 = swapped, 0 = invalid / immobilized / blocked
    ;-----------------------------------------------------------------

        push {r4-r8,lr}   

        mov r4,r0                  ; user
        mov r5,r1                  ; Target
        mov r6,r2                  ; Resolve arrival flag

        ; Validate both entities and their monster data.
        cmp r4,#0
        beq @@fail
        cmp r5,#0
        beq @@fail
        cmp r4,r5
        beq @@fail
        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@fail
        ldr r0,[r5,#0xB4]
        cmp r0,#0
        beq @@fail

        ; Check whether both entities are adjacent.
        mov r0,r4                  ; User
        mov r1,r5                  ; Target
        bl AreEntitiesAdjacent
        cmp r0,#0
        beq @@fail

        ; Orient the user toward the target and the target toward user.
        add r0,r4,#4
        add r1,r5,#4
        bl GetDirectionTowardsPosition
        and r7,r0,#7

        mov r0,r4
        mov r1,r7
        bl MakeMonsterIdleInDirection
        mov r0,r5
        add r1,r7,#4
        and r1,r1,#7
        bl MakeMonsterIdleInDirection

        ; Exchange logical positions without snapping the sprites.
        mov r0,r4
        mov r1,r5
        mov r2,#0                  ; No arrival effects yet
        mov r3,#0                  ; No graphical position update
        bl SwapWithEntity
        cmp r0,#0
        beq @@fail

        ; Each sprite now walks from its old spot to its new logical tile.
        mov r0,r4
        mov r1,r5
        bl MoveForwardOneTileTogetherAnimation

        ; Resynchronize both graphical positions at the end.
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos
        mov r0,r5
        mov r1,#0
        bl UpdateEntityPixelPos

        ; Apply arrival effects only when requested, target first.
        cmp r6,#0
        beq @@success
        mov r0,r5
        mov r1,#0
        bl ResolveEntityArrival
        mov r0,r4
        mov r1,#0
        bl ResolveEntityArrival

    @@success:
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        pop {r4-r8,pc}

.pool