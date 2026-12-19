; ------------------------------------------------------------------------------
; RETURN
; ---
; [Bonus Action]
; Retraces the tiles occupied during the last 4 movements.
; If a Pokémon occupies one of these tiles, attempts to move it away.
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

        push {r4-r7,lr}
        sub sp,sp,#0xDC   

        mov r6,#0                   ; Number of successful blinks

        ; Cache the last 4 positions as packed X/Y words.
        mov r0,r9                   ; User entity
        bl GetPreviousPos           ; r0-r3 = positions -1 through -4
        stmia sp,{r0-r3}            ; [sp+0x00..0x0F] = 4 positions

        ; Slide the camera at historic -4.
        add r0,sp,#0xC              ; Destination position -4
        mov r1,r9                   ; Source entity (user)
        add r2,sp,#0x20             ; Temporary 0xB8-byte entity buffer
        mov r3,#16                  ; Slide duration
        bl PointCameraToPos
        str r0,[sp,#0x10]           ; Save original camera target

        ; Highlight the four historical positions.
        mov r0,sp                   ; Four packed positions
        ldr r1,=return_preview_colors
        mov r2,#4
        bl HighlightTiles

        ; Ask the player whether to perform the Return movement.
        ldr r0,=return_question_table
        ldr r1,=return_menu_tables
        mov r2,#3                   ; Question text speed
        bl ShowChoiceMenu
        mov r4,r0                   ; 1 = Yes, 2 = No, 0 = Cancel

        ; Hide highlights, then restore the camera target.
        bl HideTile
        ldr r0,[sp,#0x10]           ; Original camera target
        mov r1,#16                  ; Return slide duration
        bl RestoreCameraTarget
        mov r0,#6
        bl WaitFrame

        cmp r4,#1
        bne @@end_move              ; No / Cancel: do nothing

    @@start_return:
        mov r5,#0                   ; History index 0..3
    @@next_position:
        cmp r5,#4
        bge @@finish_return

        ; Skip positions identical to the user's CURRENT logical tile.
        add r7,sp,r5,lsl #2         ; Destination position pointer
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
        ; Only restore Movement's PP if at least one blink succeeded.
        cmp r6,#0
        beq @@end_move

        ; Fully restore Movement PP if the user knows it
        mov r0,r9
        mov r1,r9
        ldr r2,=420         ; Movement move_id
        mov r3,#99          ; restore all PP
        bl RestoreMovePPById

    @@end_move:
        ; Preserve Return's PP if the menu was refused (No) or cancelled (B).
        cmp r4,#1
        moveq r1,#0
        movne r1,#1

        add sp,sp,#0xDC
        pop {r4-r7,lr}          ; r1 is not affected by this pop

        mov r0,#0              ; Bonus action, even after cancellation
        bl EndAction           ; r1 = PP preservation flag

        b MoveJumpAddress

.pool 

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/GetPreviousPos.asm"
.include "lib/HighlightTiles.asm"
.include "lib/PointCameraToPos.asm"
.include "lib/ShowChoiceMenu.asm"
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
.include "lib/EndAction.asm"
.include "lib/RestoreMovePPById.asm"
.include "lib/WaitFrame.asm"
.include "lib/SlideEntityToPos.asm"

;-----------------------------------------------------------------;
;                          CHOICE MENU                             ;
;-----------------------------------------------------------------;

.align 4
return_question_table:
        .word return_question_en, return_question_fr
return_menu_tables:
        .word return_menu_en, return_menu_fr

return_menu_en:
        .word return_yes_en, 1
        .word return_no_en, 2
        .word 0, 0
return_menu_fr:
        .word return_yes_fr, 1
        .word return_no_fr, 2
        .word 0, 0

return_question_en:
        .asciiz "Return to the highlighted tile?"
return_question_fr:
        .asciiz "Retourner sur la case indiquee ?"
return_yes_en:
        .asciiz "Yes"
return_no_en:
        .asciiz "No"
return_yes_fr:
        .asciiz "Oui"
return_no_fr:
        .asciiz "Non"

.align 4
return_preview_colors:
        .byte 0,0,0,1

.pool
.endarea
.close