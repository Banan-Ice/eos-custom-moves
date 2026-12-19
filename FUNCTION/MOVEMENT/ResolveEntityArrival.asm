;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------
;   .include "lib/GetTileTerrainInfo.asm"
;   .include "lib/CheckTileTriggers.asm"
;   .include "lib/ApplySecondaryTerrainPenalty.asm"
;   .include "lib/PointCameraToPos.asm"
;   .include "lib/WaitFrame.asm"

ResolveEntityArrival:
    ;-----------------------------------------------------------------
    ; Resolve the effects of the entity's current tile after movement.
    ; Optionally slide the camera to the arriving entity, then restore it.
    ;
    ; r0 = Arriving entity
    ; r1 = Camera flag: 0 = No camera switch, nonzero = Enable slide
    ;
    ; return r0:
    ;   0 = No secondary terrain penalty processed
    ;   1 = At least one secondary terrain penalty processed
    ;
    ; IMPORTANT: Terrain effects can warp, move or KO the arriving entity.
    ;-----------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#4                 ; Keep stack 8-byte aligned
        mov r4,r0                    ; Arriving entity
        mov r5,#0                    ; Original camera target (or NULL)
        mov r7,#0                    ; Camera switched? 0 = no, 1 = yes

        cmp r4,#0
        beq @@no_penalty

        ; No camera processing if r1 == 0.
        cmp r1,#0
        beq @@resolve_tile

        ; Read camera_target from dungeon+0x1A22C.
        ldr r0,=DUNGEON_PTR
        ldr r0,[r0]
        cmp r0,#0
        beq @@resolve_tile
        add r0,r0,#0x1A000
        ldr r5,[r0,#0x22C]

        ; Slide only if the camera follows a different, non-NULL entity.
        cmp r5,#0
        beq @@resolve_tile
        cmp r5,r4
        beq @@resolve_tile

        ; Slide to arriving entity (16 frames).
        ; The same temporary buffer will be reused on the way back.
        sub sp,sp,#0xB8
        mov r0,r4
        mov r1,r5
        mov r2,sp
        mov r3,#16
        bl SlideCameraToMonster
        mov r7,#1                    ; Remember that camera changed

    @@resolve_tile:
        ; Resolve terrain as before.
        add r0,r4,#4
        bl GetTileTerrainInfo
        cmp r0,#0
        beq @@no_penalty

        cmp r1,#1                    ; Normal terrain
        beq @@normal
        cmp r1,#2                    ; Secondary terrain
        beq @@secondary
        cmp r1,#3                    ; Chasm
        beq @@secondary
        b @@no_penalty               ; Wall / unsupported terrain

    @@normal:
        mov r0,r4
        bl CheckTileTriggers
        b @@no_penalty               ; Native triggers are not secondary penalties

    @@secondary:
        mov r0,r4
        bl ApplySecondaryTerrainPenalty
        b @@finish_resolution        ; Preserve native 0/1 result

    @@no_penalty:
        mov r0,#0

    @@finish_resolution:
        ; If no slide was performed, return immediately: no WaitFrame.
        cmp r7,#0
        beq @@done

    @@restore_camera:
        ; Preserve the terrain result.
        mov r6,r0

        mov r0,#24
        bl WaitFrame

        ; Slide back to the ORIGINAL camera target (16 frames).
        mov r0,r5
        mov r1,r5
        mov r2,sp
        mov r3,#16
        bl SlideCameraToMonster

        add sp,sp,#0xB8             ; Free temporary camera entity
        mov r0,r6                    ; Restore terrain result

    @@done:
        add sp,sp,#4
        pop {r4-r7,pc}

.pool