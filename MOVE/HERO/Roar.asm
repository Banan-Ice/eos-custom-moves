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
.include "lib/stdlib_eu.asm"
.include "lib/dunlib_eu.asm"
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

        ;Push target 3 tiles away.
        mov r0,r9
        mov r1,r4
        mov r2,#3
        bl TryPushEntity

    @@end_move:
		
        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

		b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;

.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetEntityAdjacentTile.asm"
.include "lib/IsNormalTile.asm"
.include "lib/IsSecondaryTile.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/AnimateWalkOneTile.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/DealCollisionDamage.asm"
.include "lib/SendTargetMessage.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/AnimatePushCollision.asm"
.include "lib/AnimatePushOneTile.asm"
.include "lib/TryPushEntity.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/WaitFrame.asm"

		.pool
	.endarea
.close