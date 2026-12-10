; ------------------------------------------------------------------------------
; MOVEMENT
; ---
; [Bonus Action]
; Move forward one tile.
; If it's occupied by an ally, swap places with them.
; If occupied by a foe, push them one tile.
; ---
; Target : User
; Range : User
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize	

	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;

Movement:

        push {r4,lr} 

        ; Attempt to move forward one tile.
        mov r0,r9
        mov r1,#1                  ; Maximum distance
        mov r2,#1                  ; Resolve arrival effects
        mov r3,#12                 ; Animation duration
        bl MoveForward

        cmp r0,#0
        bne @@end_move             ; Successfully moved one tile

        ; Only inspect the front entity if the destination was blocked.
        cmp r2,#1                  ; Stop reason: blocked / occupied
        bne @@end_move             ; Immobilized / invalid / other failure

    @@check_entity:
    
        ; Retrieve the entity standing in front of the user.
        mov r0,r9
        bl GetFrontEntity
        cmp r0,#0
        beq @@wall_collision
        mov r4,r0                  ; Save target pointer

        mov r0,r9                  ; User
        mov r1,r4                  ; Target
        bl IsTargetAlly

        cmp r0,#1
        beq @@swap                 ; Ally
        b @@push                   ; Foe

    @@swap:

        ; Swap with an adjacent ally using simultaneous walking.
        mov r0,r9                  ; User
        mov r1,r4                  ; Adjacent ally
        mov r2,#1                  ; Resolve arrival effects
        bl SwapWithAdjacentEntity

        b @@end_move

    @@push:

        ; Push foe one tile.
        mov r0,r9                  ; Pusher
        mov r1,r4                  ; Enemy standing in front
        mov r2,#1                  ; Push up to one tile
        mov r3,#12
        bl PushEntity

        b @@end_move

    @@wall_collision:

        ; Destination blocked with no entity: collide with a wall.
        mov r0,r9                  ; User takes collision damage
        mov r1,#1                  ; One blocked tile
        mov r2,#COLLISION_WALL     ; Wall collision
        bl DealCollisionDamage

        b @@end_move

    @@end_move:

        pop {r4,lr}

        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

        b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;

.include "lib/GetFrontTile.asm"
.include "lib/GetFrontEntity.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetEntityAtPosition.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/CanMoveForward.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/MoveForward.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/IsTargetAlly.asm"
.include "lib/SwapWithEntity.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/PushEntityOneTileAnimation.asm"
.include "lib/AnimatePushCollision.asm"
.include "lib/WaitFrame.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/DealCollisionDamage.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/MoveForwardOneTileTogetherAnimation.asm"
.include "lib/SwapWithAdjacentEntity.asm"
.include "lib/PushEntity.asm"

        .pool
    .endarea
.close