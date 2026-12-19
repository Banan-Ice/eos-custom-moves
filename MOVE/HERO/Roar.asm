; ------------------------------------------------------------------------------
; ROAR
; ---
; [Bonus Action]
; Pushes the target back 3 tiles.
; ---
; Target : Everyone
; Range : Front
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

Roar:

        ; Push target 3 tiles away.
        mov r0,r9
        mov r1,r4
        mov r2,#3
		mov r3,#6
        bl PushEntity

    @@end_move:
        mov r0,#0
        mov r1,#0
        bl EndAction

		b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/SendMessageCustom.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetEntityAtPosition.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/PushEntityOneTileAnimation.asm"
.include "lib/AnimatePushCollision.asm"
.include "lib/WaitFrame.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/DealCollisionDamage.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/PushEntity.asm"
.include "lib/EndAction.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/PointCameraToPos.asm" 
.include "lib/SlideEntityToPos.asm"

.pool
.endarea
.close