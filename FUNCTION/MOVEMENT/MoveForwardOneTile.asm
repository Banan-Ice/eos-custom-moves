;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MoveMonsterToPos
        .definelabel MoveMonsterToPos, 0x22F8FFC
    .endif

    .ifndef UpdateEntityPixelPos
        .definelabel UpdateEntityPixelPos, 0x22E2380
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/IsEntityImmobilized.asm"
    ; .include "lib/GetAlignedTileAndEntity.asm"
    ; .include "lib/MoveForwardOneTileAnimation.asm"
    ; .include "lib/ResolveEntityArrival.asm"
    ; .include "lib/MoveForwardOneTile.asm"

MoveForwardOneTile:
    ;-----------------------------------------------------------------
    ; Moves an entity one tile in its facing direction.
    ; Animates movement and updates logical/graphical positions.
    ; Optionally resolves arrival effects (normal or secondary terrain).
    ;
    ; Checks whether the entity is immobilized.
    ; Does NOT check whether the destination is accessible.
    ; The caller must validate the destination before moving.
    ;
    ; r0: Entity pointer
    ; r1: Resolve arrival effects (0 = no, nonzero = yes)
    ; r2: Animation duration (3, 6, 12, 24 frames; otherwise 12)
    ;
    ; return r0: 0 = Immobilized / invalid entity
    ;            1 = Moved, no secondary terrain penalty
    ;            2 = Moved, at least one secondary terrain penalty
    ;-----------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#4      

        mov r4,r0                  ; Entity
        mov r7,r1                  ; Resolve arrival flag
        str r2,[sp]                ; Animation duration (survives native calls)

        ; Abort if the entity is immobilized.
        mov r0,r4
        bl IsEntityImmobilized
        cmp r0,#0
        bne @@fail

        ; Calculate the destination one tile ahead.
        mov r0,r4                  ; Entity pointer
        mov r1,#1                  ; Distance: one tile forward
        mov r2,#0                  ; Relative direction: current facing
        bl GetAlignedTileAndEntity
        mov r5,r0                  ; Front tile X
        mov r6,r1                  ; Front tile Y

        ; Animate walking forward.
        mov r0,r4
        ldr r1,[sp]                ; Animation duration
        bl MoveForwardOneTileAnimation

        ; Update logical tile position.
        mov r0,r4
        mov r1,r5
        mov r2,r6
        mov r3,#0
        bl MoveMonsterToPos

        ; Synchronize graphical position.
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos

        ; Resolve arrival only if requested.
        cmp r7,#0
        beq @@success
        mov r0,r4
        mov r1,#1                    ; Enable camera slide
        bl ResolveEntityArrival
        cmp r0,#0
        movne r0,#2                  ; Moved with terrain penalty
        bne @@end

    @@success:
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#4
        pop {r4-r7,pc}

.pool