; ------------------------------------------------------------------------------
; ATTRACT
; ---
; [Bonus Action]
; Lures the target towards the user (up to 3 tiles).
; ---
; Target : Everyone
; Range : Line
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel MakeTargetFaceUserAndIdle, 0x22F1008

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize
    
	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;
		
Attract:

        ; Make target face user
        mov r0,r4
        mov r1,r9
        bl MakeTargetFaceUserAndIdle

        ; Pull target towards user (up to 3 tiles)
        mov r0,r4
        mov r1,#3                   ; Maximum movement distance
        mov r2,#1                   ; Resolve arrival effects
        mov r3,#12                  ; 12 animation frames per tile
        bl MoveForward

    @@end_move:

        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

		b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;

.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/CanMoveForward.asm"
.include "lib/MoveForward.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/DealCollisionDamage.asm"

.pool
.endarea
.close