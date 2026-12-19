;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef MoveMonsterToPos
    .definelabel MoveMonsterToPos, 0x22F8FFC
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x22E2380
.endif
.ifndef MakeMonsterIdleInDirectionIfValid
    .definelabel MakeMonsterIdleInDirectionIfValid, 0x230542C
.endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------
; .include "lib/BlinkOneTileAnimation.asm"
; .include "lib/GetEntityAtPosition.asm"
; .include "lib/SplashEntityOneTile.asm"
; .include "lib/IsEntityImmobilized.asm"
; .include "lib/CanForceMoveToTile.asm"
; .include "lib/ResolveEntityArrival.asm"
; .include "lib/SendMessageCustom.asm"

BlinkOneTile:
    ;-----------------------------------------------------------------
    ; Blinks an entity one logical step in its recorded path.
    ; If occupied, attempts Splash; aborts if the tile remains occupied.
    ;
    ; r0: Entity pointer
    ; r1: Destination position pointer (X/Y signed int16)
    ; r2: Resolve arrival effects (0 = no, nonzero = yes)
    ;
    ; return r0: 0 = Immobilized / invalid destination / unchanged / abort
    ;            1 = Moved, no secondary terrain penalty
    ;            2 = Moved, with secondary terrain penalty
    ;-----------------------------------------------------------------

        push {r4-r8,lr}     
        sub sp,sp,#8    

        mov r4,r0                ; Entity
        mov r5,r2                ; Arrival-effects flag
        cmp r4,#0
        beq @@fail
        cmp r1,#0
        beq @@fail

        ; Abort if the entity cannot move.
        mov r0,r4
        bl IsEntityImmobilized
        cmp r0,#1
        beq @@fail

        ; Copy destination before calling any other function.
        ldrh r0,[r1]
        strh r0,[sp]
        ldrh r0,[r1,#2]
        strh r0,[sp,#2]

        ; Cache origin XY for possible reverse animation.
        ldr r0,[r4,#0x4]
        str r0,[sp,#4]

        ; Skip a destination identical to the current logical tile.
        ldr r1,[sp]
        cmp r0,r1
        beq @@fail

        ; Validate terrain independently of monster occupancy.
        mov r0,r4
        mov r1,sp                ; Destination XY
        mov r2,#0                ; Ignore monster occupancy
        mov r3,#1                ; Allow edge cutting
        bl CanForceMoveToTile
        cmp r0,#0
        beq @@fail

        ; Capture the destination occupant BEFORE the animation.
        mov r0,sp                 ; Destination XY pointer
        bl GetEntityAtPosition
        mov r7,r0                 ; Destination occupant, or NULL
        cmp r7,r4
        moveq r7,#0               ; Do not displace the moving entity

    @@animate:
        ; Pass the saved destination directly to the animation.
        mov r0,r4
        mov r1,sp
        mov r2,#0                ; Origin = entity logical position
        bl BlinkOneTileAnimation
        mov r6,r0                ; Final direction

        ; Try Splash the occupant.
        cmp r7,#0
        beq @@commit
        mov r0,r4                ; Pusher (moving entity)
        mov r1,r7                ; Occupant
        mov r2,r6                ; Preferred splash direction
        bl SplashEntityOneTile

    @@verify_clear:
        ; Re-read occupancy after the Splash attempt.
        mov r0,sp                ; Destination XY pointer
        bl GetEntityAtPosition
        cmp r0,#0
        beq @@commit
        cmp r0,r4                ; self-occupancy
        beq @@commit
        b @@abort

    @@abort:
        ; Destination still occupied: display the message before reversing.
        mov r0,r4
        ldr r1,=blink_abort_message_table
        mov r2,#0                ; No Pokemon-name substitution
        mov r3,#0
        bl SendMessageCustom

        ; Reverse the visual warp.
        mov r0,r4                ; Moving entity
        add r1,sp,#4             ; Return destination = original XY
        mov r2,sp                ; Visual origin = failed destination XY
        bl BlinkOneTileAnimation
        mov r6,r0                ; Reverse animation direction
        mov r8,#0                ; No logical move was committed
        b @@sync_position

    @@commit:
        ; Commit destination as the entity's logical tile.
        mov r0,r4
        ldrsh r1,[sp]
        ldrsh r2,[sp,#2]
        mov r3,#0                ; Preserve position history
        bl MoveMonsterToPos
        mov r8,#1                ; Logical move was committed

    @@sync_position:
        ; Sync graphical position and idle in the last animation direction.
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos
        mov r0,r4
        mov r1,r6
        bl MakeMonsterIdleInDirectionIfValid

        ; Apply arrival effects after both commit and abort.
        cmp r5,#0
        beq @@result_no_penalty
        mov r0,r4
        mov r1,#1                 ; Enable camera slide
        bl ResolveEntityArrival   ; 0 = no penalty, 1 = secondary penalty

        ; An aborted blink returns 0, even if arrival effects occurred.
        cmp r8,#0
        beq @@fail
        cmp r0,#0
        movne r0,#2               ; Moved with secondary terrain penalty
        bne @@end

    @@result_no_penalty:
        cmp r8,#0
        beq @@fail
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r8,pc}

.pool

;-----------------------------------------------------------------;
;                           MESSAGES                              ;
;-----------------------------------------------------------------;

.align 4
blink_abort_message_table:
    .word blink_abort_message_en
    .word blink_abort_message_fr

blink_abort_message_en:
    .asciiz "Can't take that spot!"
blink_abort_message_fr:
    .asciiz "Impossible de prendre cette place !"

.align 4