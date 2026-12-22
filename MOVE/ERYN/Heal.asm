; ------------------------------------------------------------------------------
; HEAL
; ---
; [Action]
; Choose a Pokémon in range 2 and restore 25% of its maximum HP
; If it has low health, restore 50% instead.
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
.definelabel MoveJumpAddress,  0x0233310C

.definelabel HasLowHealth, 0x022FC01C
.definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
.definelabel GetDirectionTowardsPosition, 0x022E99D0
.definelabel ChangeMonsterAnimation, 0x23053D4
.definelabel AreEntitiesAdjacent, 0x022FC084

.create "./code_out.bin", 0x02330B74
    .org MoveStartAddress
    .area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

Heal:
        push {r4-r6,lr}             ; Keep 8-byte stack alignment, preserve camera flag

    @@select_tile:
        ; Ask the player to choose a Pokemon.
        mov r0,r9                  ; Message context: user
        ldr r1,=heal_select_msg
        mov r2,#0                  ; No name substitution
        mov r3,#0                  ; No message flags
        bl SendMessageCustom

        ; Always start the selection at the user.
        mov r0,r9                  ; User
        mov r1,#0                  ; Origin = user's current tile
        mov r2,#2                  ; Square range of 2 tiles
        bl SelectTileInRange
        cmp r0,#0                  ; B: cancel / selection unavailable
        beq @@cancel

        ; Retry from the user if no Pokemon occupies the selected tile.
        cmp r2,#0
        beq @@select_tile
        mov r4,r2                  ; Preserve selected entity

        ; Only slide the camera for non-adjacent targets (8 directions).
        mov r5,#0                  ; 0 = no slide, 1 = slide both ways
        cmp r4,r9
        beq @@camera_check_done
        mov r0,r9                  ; User
        mov r1,r4                  ; Selected target
        bl AreEntitiesAdjacent
        cmp r0,#0
        moveq r5,#1                ; Not adjacent: enable camera slides

    @@camera_check_done:
        ; Face the selected Pokemon before the user's effect animation.
        cmp r4,r9
        beq @@face_ready
        add r0,r9,#4              ; Origin: user position*
        add r1,r4,#4              ; Destination: selected target position*
        bl GetDirectionTowardsPosition
        mov r1,r0                 ; Absolute direction (0..7)
        mov r0,r9                 ; Entity to rotate: user
        bl TurnMonsterAround

    @@face_ready:
        ; Start Charge animation
        mov r0,r9
        mov r1,#11
        mvn r2,#0                 ; DIR_NONE = -1 (keep current direction)
        bl ChangeMonsterAnimation

        mov r0,r9
        ldr r1,=474
        bl PlayEffectAnimationEntityStandard

        ; Move the camera only if the target is not adjacent.
        cmp r5,#0
        beq @@target_effect
        sub sp,sp,#0xB8           ; Camera proxy only needed when sliding
        mov r0,r4                  ; Destination: selected target
        mov r1,r9                  ; Source entity: user
        mov r2,sp                  ; Temporary 0xB8-byte entity
        mov r3,#16                 ; Slide duration
        bl SlideCameraToMonster

    @@target_effect:
        mov r0,r4
        ldr r1,=221
        bl PlayEffectAnimationEntityStandard

        ; Native critical-health check: below 25% of maximum HP.
        mov r0,r4
        bl HasLowHealth

        ; HealTargetFractionMaxHP : normal -> 25%, low HP -> 50%.
        cmp r0,#0
        moveq r2,#2
        movne r2,#1
        mov r0,r9                  ; User
        mov r1,r4                  ; Selected target
        bl HealTargetFractionMaxHP

        ; Slide back only if we moved the camera to the target.
        cmp r5,#0
        beq @@camera_done
        mov r0,r9                  ; Destination: user
        mov r1,r9                  ; Source entity: user
        mov r2,sp                  ; Reuse temporary camera entity
        mov r3,#16                 ; Return duration
        bl SlideCameraToMonster
        add sp,sp,#0xB8           ; Release camera proxy

    @@camera_done:
        mov r0,#1                  ; Normal action after selection
        b @@end_move

    @@cancel:
        mov r0,#0                  ; Bonus action on cancellation

    @@end_move:
        pop {r4-r6,lr}

        mov r1,#1                  ; Preserve current move PP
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
.include "lib/HealTargetFractionMaxHP.asm"
.include "lib/EndAction.asm"
.include "lib/TurnMonsterAround.asm"

.pool

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

.align 4
heal_select_msg:
    .word heal_select_en
    .word heal_select_fr

heal_select_en:
    .asciiz "Choose a Pokémon to heal.[R]([M:B2]: Confirm / [M:B3]: Cancel)"

heal_select_fr:
    .asciiz "Choisissez un Pokémon à soigner.[R]([M:B2]: Valider / [M:B3]: Annuler)"

.align 4
.endarea
.close