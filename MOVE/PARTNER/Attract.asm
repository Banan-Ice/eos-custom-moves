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

.definelabel GetDirectionTowardsPosition, 0x022E99D0
.definelabel PlayEffectAnimationEntityStandard, 0x022E4C98
.definelabel AreEntitiesAdjacent, 0x022FC084

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize
    
;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;
		
Attract:

        push {r5,lr}

        ; Check adjacency once before the target starts moving.
        mov r0,r9                  ; User
        mov r1,r4                  ; Target
        bl AreEntitiesAdjacent
        cmp r0,#0
        moveq r5,#1                ; Not adjacent: enable camera slides
        movne r5,#0                ; Adjacent: skip both camera slides
        cmp r5,#0
        beq @@face_user

        ; Slide camera from its current focus to the target.
        sub sp,sp,#0xB8
        mov r0,r4                  ; Destination: target
        mov r1,r9                  ; Source entity for the temporary copy: user
        mov r2,sp                  ; Temporary entity buffer
        mov r3,#16                 ; 16 frames
        bl SlideCameraToMonster

        mov r0,#3
        bl WaitFrame

    @@face_user:
        ; Make the target face the user
        add r0,r4,#4               ; Target position (origin)
        add r1,r9,#4               ; User position (destination)
        bl GetDirectionTowardsPosition
        mov r1,r0                  ; Desired direction (0..7)
        mov r0,r4                  ; Entity to rotate
        bl TurnMonsterAround

        ; Play effect 15 on the target.
        mov r0,r4
        mov r1,#15
        bl PlayEffectAnimationEntityStandard

        ; Pull the target toward the user (up to 3 tiles).
        mov r0,r4
        mov r1,#3                  ; Maximum movement distance
        mov r2,#1                  ; Resolve arrival effects
        mov r3,#12                 ; 12 animation frames per tile
        bl MoveForward

        ; Restore camera only if it was moved at the start.
        cmp r5,#0
        beq @@end_move

        ; Slide the camera back to the original user.
        mov r0,r9                  ; Destination: user
        mov r1,r9                  ; Source entity for the temporary copy
        mov r2,sp                  ; Reuse temporary buffer
        mov r3,#16                 ; 16 frames
        bl SlideCameraToMonster
        add sp,sp,#0xB8

    @@end_move:
        pop {r5,lr}

        mov r0,#0
        mov r1,#0
        bl EndAction

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/SlideEntityToPos.asm"
.include "lib/PointCameraToPos.asm"
.include "lib/TurnMonsterAround.asm"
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
.include "lib/EndAction.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/DealCollisionDamage.asm"
.include "lib/waitframe.asm"

.pool
.endarea
.close