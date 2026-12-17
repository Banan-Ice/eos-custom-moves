; ------------------------------------------------------------------------------
; RETURN
; ---
; [Bonus Action]
; Retraces the tiles occupied during the last 4 movements.
; If a Pokémon occupies one of these tiles, attempts to splash it away.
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
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C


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
        mov r6,#0                   ; Number of successful blinks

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

    @@start_return:
        mov r5,#0              ; History index 0..3

    @@next_position:
        cmp r5,#4
        bge @@finish_return

        ; Skip positions identical to the user's CURRENT logical tile.
        add r7,sp,r5,lsl #2        ; Destination position pointer
        ldr r0,[r9,#0x4]
        ldr r1,[r7]
        cmp r0,r1
        beq @@advance_index 

        ; Blink to the recorded position
        mov r0,r9
        mov r1,r7
        mov r2,#1                   ; Resolve arrival tile triggers
        bl BlinkOneTile
        cmp r0,#0
        beq @@finish_return         ; Failure or abort: stop immediately
        add r6,r6,#1
        cmp r0,#2
        beq @@finish_return         ; Secondary terrain penalty: stop chaining
        b @@advance_index

    @@advance_index:
        add r5,r5,#1
        b @@next_position

    @@finish_return:
        ; Return must have performed at least one blink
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

.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/GetEntityAtPosition.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/BlinkOneTileAnimation.asm"
.include "lib/BlinkOneTile.asm"  
.include "lib/SplashEntityOneTile.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/RestoreMovePPById.asm"

.pool
.endarea
.close