; ------------------------------------------------------------------------------
; RETURN
; ---
; [Bonus Action]
; Retraces the tiles occupied during the last 4 movements.
; If a Pokémon occupies one of these tiles, pushes it to a valid adjacent tile.
; Fully restores Movement's PP if at least one movement is performed.
; ---
; Target : User
; Range  : User
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.include "lib/stdlib_eu.asm"
.include "lib/dunlib_eu.asm"
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel CannotStandOnTileNoMonsterCheck, 0x2300384
.definelabel GetTileSafe, 0x2336D34
.definelabel GetDirectionTowardsPosition, 0x22E99D0

.create "./code_out.bin", 0x02330B74
        .org MoveStartAddress
        .area MaxSize

	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;

Return:

        push {r4-r8,lr}
        sub sp,sp,#0x18

        mov r10,#0
        mov r6,#0                   ; Number of successful warps

        ; Cache historical positions.
        ldr r4,[r9,#0xB4]

        ldrsh r0,[r4,#0x6A]         ; -1 X
        strh r0,[sp,#0x00]
        ldrsh r0,[r4,#0x6C]         ; -1 Y
        strh r0,[sp,#0x02]

        ldrsh r0,[r4,#0x6E]         ; -2 X
        strh r0,[sp,#0x04]
        ldrsh r0,[r4,#0x70]         ; -2 Y
        strh r0,[sp,#0x06]

        ldrsh r0,[r4,#0x72]         ; -3 X
        strh r0,[sp,#0x08]
        ldrsh r0,[r4,#0x74]         ; -3 Y
        strh r0,[sp,#0x0A]

        ldrsh r0,[r4,#0x76]         ; -4 X
        strh r0,[sp,#0x0C]
        ldrsh r0,[r4,#0x78]         ; -4 Y
        strh r0,[sp,#0x0E]

        ; Save initial facing direction
        ldrb r0,[r4,#0x4C]
        str r0,[sp,#0x10]

        ; check -4 destination.
        mov r0,r9
        add r1,sp,#0x0C
        bl CannotStandOnTileNoMonsterCheck
        cmp r0,#0
        bne @@cancel_move

        ; check -4 entity.
        ldrsh r0,[sp,#0x0C]
        ldrsh r1,[sp,#0x0E]
        bl GetTileSafe
        cmp r0,#0               ; unvalid tile
        beq @@cancel_move
        ldr r4,[r0,#0xC]
        cmp r4,#0               ; unoccupied tile
        beq @@start_return
        cmp r4,r9
        beq @@start_return      ; user on tile

        ; check if entity on -4 can splash
        mov r0,r4
        bl CanSplash
        cmp r0,#0
        beq @@cancel_move

    @@start_return:
        mov r5,#0              ; History index 0..3

    @@next_position:
        cmp r5,#4
        bge @@finish_return

        ; Skip positions identical to the user's CURRENT logical tile.
        ; This also skips consecutive repeats after previous logical warps.
        add r7,sp,r5,lsl #2        ; Destination position pointer
        ldr r0,[r9,#0x4]
        ldr r1,[r7]
        cmp r0,r1
        beq @@advance_index 

        ; Validate terrain without rejecting an occupied tile.
        mov r0,r9
        mov r1,r7
        bl CannotStandOnTileNoMonsterCheck
        cmp r0,#0
        bne @@invalid_position

        ; Preferred Splash direction is the direction of this warp.
        add r0,r9,#0x4
        mov r1,r7
        bl GetDirectionTowardsPosition
        and r8,r0,#7

        ; Look for an occupant of the historical destination.
        ldrsh r0,[r7]
        ldrsh r1,[r7,#2]
        bl GetTileSafe
        cmp r0,#0
        beq @@invalid_position
        ; Save the original occupant before WarpOneTile updates tile occupancy.
        ldr r4,[r0,#0xC]
        cmp r4,r9
        moveq r4,#0

        ; Warp
        mov r0,r9
        add r1,sp,r5,lsl #2
        mov r2,#0                   ; Defer tile triggers until after Splash
        bl WarpOneTile
        cmp r0,#0
        addne r6,r6,#1

        cmp r4,#0
        beq @@check_arrival_tile

        mov r0,r9
        mov r1,r4
        mov r2,r8
        bl TrySplashEntity
        cmp r0,#0
        bne @@check_arrival_tile

        ; Intermediate Splash failure is tolerated; final failure cancels.
        ; Do not trigger arrival effects while both monsters still overlap.
        cmp r5,#3
        beq @@cancel_move
        b @@advance_index

    @@check_arrival_tile:

        ; Only check after the destination is free (or was already empty).
        mov r0,r9
        bl CheckTileTriggers

    @@advance_index:

        add r5,r5,#1
        b @@next_position

    @@invalid_position:

        ; Skip inaccessible intermediate positions; fail on inaccessible -4.
        cmp r5,#3
        bne @@advance_index
        b @@cancel_move

    @@finish_return:

        ; Return must have performed at least one warp
        cmp r6,#0
        beq @@cancel_move

        ; Fully restore Movement PP if the user knows it
        mov r0,r9
        mov r1,r9
        ldr r2,=420         ; Movement move_id
        mov r3,#99          ; restore all PP
        bl RestoreMovePPById

        mov r10,#1
        b @@end_move

    @@cancel_move:

        cmp r6,#0
        bne @@cancel_after_movement
        mov r0,r9
        ldr r1,[sp,#0x10]
        bl MakeMonsterIdleInDirectionIfValid

    @@cancel_after_movement:
        mov r10,#0

    @@end_move:
        add sp,sp,#0x18
        pop {r4-r8,lr}

        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

        b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;

.include "lib/WarpOneTile.asm"
.include "lib/TrySplashEntity.asm"
.include "lib/CanSplash.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/RestoreMovePPById.asm"

        .pool
    .endarea
.close