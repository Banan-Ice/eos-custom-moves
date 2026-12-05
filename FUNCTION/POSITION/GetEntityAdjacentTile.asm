;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetPositionAdjacentTile.asm"
    ; .include "lib/GetEntityAdjacentTile.asm"

GetEntityAdjacentTile:
    ;-------------------------------------------------------------
    ; Calculates an adjacent tile from an entity and a direction.
    ;
    ; r0: Entity pointer
    ; r1: Direction (0..7)
    ; r2: Destination position pointer
    ;-------------------------------------------------------------

    add r0,r0,#4
    b GetPositionAdjacentTile