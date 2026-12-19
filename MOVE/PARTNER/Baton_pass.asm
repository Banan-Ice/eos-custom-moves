; ------------------------------------------------------------------------------
; BATON PASS
; ---
; [Bonus Action]
; Selects a Pokemon in the room and swaps positions with it.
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

.definelabel PlayEffectAnimationPos, 0x022E418C

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

BatonPass:

        push {r4,lr}
        sub sp,sp,#8               ; Selected XY + 4-byte alignment padding

        mov r4,#0                   ; First selection starts at the user.

    @@select_tile:
        ; Prompt before each attempt.
        mov r0,r9                   ; Message context = User
        ldr r1,=baton_pass_select_msg
        mov r2,#0                   ; No name substitution
        mov r3,#0                   ; No message flags
        bl SendMessageCustom

        ; Select a tile. Restart at the last confirmed tile if rejected.
        mov r0,r9                   ; User
        mov r1,r4                   ; Optional starting position (0 or sp)
        bl SelectTile
        cmp r0,#0                   ; B: cancel / selection unavailable
        moveq r1,#1                 ; Preserve PP if selection was cancelled
        beq @@finish_move

        str r1,[sp]                 ; Preserve selected packed X/Y.
        cmp r2,#0                   ; Reject empty tiles.
        beq @@invalid_target
        cmp r2,r9                   ; Reject the user itself.
        beq @@invalid_target

        ; Preserve the selected entity across animation calls.
        mov r4,r2

        ; Effect #70 at the user's current tile (before swapping).
        add r0,r9,#4                ; Pointer to user's current X/Y
        mov r1,#70                  ; Effect ID
        mov r2,#0                   ; Do not wait for blocking effect
        bl PlayEffectAnimationPos

        ; Effect #70 at the target's current tile (before swapping).
        add r0,r4,#4                ; Pointer to target's current X/Y
        mov r1,#70                  ; Effect ID
        mov r2,#0                   ; Do not wait for blocking effect
        bl PlayEffectAnimationPos

        ; Swap with the selected monster entity.
        mov r0,r9                   ; User
        mov r1,r4                   ; Selected monster entity
        mov r2,#1                   ; Resolve arrival effects
        mov r3,#1                   ; Update graphical positions
        bl SwapWithEntity
        b @@end_move

    @@invalid_target:
        mov r4,sp                   ; Restart on the last selected tile.
        b @@select_tile

    @@end_move:
        mov r1,#0                   ; Normal execution: consume PP

    @@finish_move:
        add sp,sp,#8
        pop {r4,lr}

        mov r0,#0      
        bl EndAction

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/SendMessageCustom.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHP.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/SwapWithEntity.asm"
.include "lib/SelectTile.asm"
.include "lib/EndAction.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/PointCameraToPos.asm" 
.include "lib/WaitFrame.asm" 
.include "lib/SlideEntityToPos.asm"

.pool

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

.align 4
baton_pass_select_msg:
    .word baton_pass_select_en
    .word baton_pass_select_fr

    baton_pass_select_en:
        .asciiz "Choose a Pokémon.[R]([M:B2]: Confirm / [M:B3]: Cancel)"

    baton_pass_select_fr:
        .asciiz "Choisissez un Pokémon.[R]([M:B2]: Valider / [M:B3]: Annuler)"

.align 4
.endarea
.close