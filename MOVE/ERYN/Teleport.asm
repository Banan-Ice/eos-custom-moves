; ------------------------------------------------------------------------------
; TELEPORT
; ---
; [Action]
; Choose a free tile in range 3 and teleport to it.
; Successful teleportation lowers the user's Attack and Sp.Attack by 1 stage.
; ---
; Target : User
; Range  : User
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; EU ROM
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.create "./code_out.bin", 0x02330B74
    .org MoveStartAddress
    .area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

Teleport:

        push {lr}
        sub sp,sp,#0xC 

    @@select_tile:
        ; Prompt on every attempt, including the first selection.
        mov r0,r9                   ; Message context: user
        ldr r1,=teleport_occupied_msg
        mov r2,#0                   ; No [string:0] substitution
        mov r3,#0                   ; No message flags
        bl SendMessageCustom

        ; Every attempt starts at the user's current tile.
        mov r0,r9                   ; User
        mov r1,#0                   ; Origin = user's current position
        mov r2,#3                   ; Square range
        bl SelectTileInRange
        cmp r0,#0                   ; B: cancel / selection unavailable
        moveq r1,#1                 ; Preserve PP if selection was cancelled
        beq @@finish_move

        str r1,[sp]                 ; Selected packed X/Y (2 x int16).

        ; Check 1: the selected tile must not be occupied by a monster.
        cmp r2,#0                   ; r2 = occupying entity, or NULL
        bne @@select_tile

        ; Check 2: reject walls (including impassable walls).
        mov r0,sp                   ; Selected position*
        bl GetTileTerrainInfo
        cmp r0,#0                   ; Invalid tile: retry as well
        beq @@select_tile
        cmp r1,#0                   ; TERRAIN_WALL = 0
        beq @@select_tile
        tst r2,#0x10                ; f_impassable_wall
        bne @@select_tile

        ; The selected tile is unoccupied and is not a wall: try to warp.
        mov r0,r9
        mov r1,sp                   ; Destination XY pointer
        mov r2,#1                   ; Resolve arrival effects
        bl WarpOneTile
        cmp r0,#0                   ; 0: warp failed, 1 or 2: warped
        beq @@end_move

        ; Nausea message, only after an actual teleportation.
        mov r0,r9                   ; Message context: user
        ldr r1,=teleport_nausea_msg
        mov r2,r9                   ; Entity used for [string:0]
        mov r3,#5                   ; [string:0] substitution + new group
        bl SendMessageCustom

        ; Lower both Attack and Special Attack by one stage.
        mov r0,r9                   ; User
        mov r1,r9                   ; Target = user
        mov r2,#2                   ; Both offensive stats
        mvn r3,#0                   ; -1 stage
        bl ModifyOffensiveStat

    @@end_move:
        mov r1,#0                   ; Normal execution: consume PP

    @@finish_move:
        add sp,sp,#0xC
        pop {lr}

        mov r0,#0
        bl EndAction

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/SendMessageCustom.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/CalculateRangeTiles.asm"
.include "lib/HighlightTiles.asm"
.include "lib/DrawRangeHighlights.asm"
.include "lib/SlideEntityToPos.asm"
.include "lib/PointCameraToPos.asm"
.include "lib/SelectTileInRange.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/TilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/WaitFrame.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/WarpOneTile.asm"
.include "lib/ModifyOffensiveStat.asm"
.include "lib/EndAction.asm"

.pool

;-----------------------------------------------------------------;
;                            STRING                               ;
;-----------------------------------------------------------------;

.align 4
teleport_occupied_msg:
    .word teleport_occupied_en
    .word teleport_occupied_fr

    teleport_occupied_en:
        .asciiz "Choose an empty tile.[R]([M:B2]: Confirm / [M:B3]: Cancel)"
    teleport_occupied_fr:
        .asciiz "Choisissez une case libre.[R]([M:B2]: Valider / [M:B3]: Annuler)"

.align 4
teleport_nausea_msg:
    .word teleport_nausea_en
    .word teleport_nausea_fr

    teleport_nausea_en:
        .asciiz "Teleportation makes [string:0] nauseous!"
    teleport_nausea_fr:
        .asciiz "La téléportation donne la nausée à [string:0] !"

.align 4
.endarea
.close