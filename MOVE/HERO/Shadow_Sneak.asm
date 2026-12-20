; ------------------------------------------------------------------------------
; SHADOW SNEAK
; ---
; [Bonus Action]
; Teleports the user two tiles forward.
; If the destination is occupied by a Pokemon, searches nearby tiles, back first.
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

.definelabel PlayEffectAnimationEntityStandard, 0x22E4C98

; File creation
.create "./code_out.bin", 0x02330B74
.org MoveStartAddress
.area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

ShadowSneak:

        push {r4,lr}
        sub sp,sp,#8

        ; Abort immediately if the user cannot move.
        mov r0,r9                  ; User
        bl IsEntityImmobilized
        cmp r0,#1                  ; 1 = Immobilized
        beq @@end_move             ; No teleport, collision or arrival effects

        mov r4,#0                   ; Terrain collision count / retry state

    @@try_destination:
        ; Try two tiles ahead first, then one tile ahead if blocked.
        mov r0,r9                   ; Origin: user
        rsb r1,r4,#2                ; Distance = 2 - r4 (r4=0 -> distance 2, r4=1 -> distance 1)
        mov r2,#0                   ; Current facing
        bl GetAlignedTileAndEntity  ; r0=X, r1=Y, r2=tile*, r3=monster*

        cmp r2,#0                   ; Invalid tile
        beq @@unusable_tile

        strh r0,[sp]                ; Candidate X
        strh r1,[sp,#2]             ; Candidate Y

        cmp r3,#0
        beq @@check_empty_tile

        ; Occupied tile: search around its Pokemon, starting behind it.
        mov r0,r3                   ; Center: occupant
        mov r1,r9                   ; Entity to teleport
        mov r2,#4                   ; Search behind target first
        mov r3,#0                   ; Normal terrain only
        bl FindAvailableTileAroundEntity
        cmp r0,#0
        beq @@end_move              ; No adjacent tile: abort (as before)

        strh r1,[sp]                ; Found destination X
        strh r2,[sp,#2]             ; Found destination Y
        mov r4,#0                   ; Preserve original behavior: no wall penalty
        b @@teleport                ; when teleporting around a Pokemon

    @@check_empty_tile:
        ; Empty destination: normal and secondary terrain both allowed.
        mov r0,r9
        mov r1,sp
        mov r2,#1                   ; Check monster occupancy
        mov r3,#1                   ; Teleport can cut diagonal corners
        bl CanForceMoveToTile       ; 0=blocked, 1=occupied, 2/3=allowed
        cmp r0,#2
        bge @@teleport

        ; An occupied fallback aborts without damage.
        cmp r4,#1
        cmpeq r0,#1
        beq @@end_move

    @@unusable_tile:
        ; Try the closer tile once, otherwise count a two-tile collision.
        cmp r4,#0
        bne @@collision_two_tiles
        mov r4,#1
        b @@try_destination

    @@teleport:
        ; Log a localized message with the user's name in [string:0].
        mov r0,r9                  ; Message context: user
        ldr r1,=shadow_sneak_message_table
        mov r2,r9                  ; [string:0] = user
        mov r3,#1                  ; MESSAGE_STRING_0
        bl SendMessageCustom

        ; Hide the sprite using the native U-Turn flag.
        ldr r0,[r9,#0xB4]          ; Monster struct
        mov r1,#1
        strb r1,[r0,#0x170]        ; U-turn hide flag

        ; Slide the hidden user to the chosen destination (8 frames).
        mov r0,r9                  ; User
        mov r1,sp                  ; Validated destination XY
        mov r2,#8                  ; 8 frames
        mov r3,#1                  ; Real-monster mode
        bl SlideEntityToPos

        ; Make the sprite visible again.
        ldr r0,[r9,#0xB4]          ; Monster struct
        mov r1,#0
        strb r1,[r0,#0x170]        ; U-turn hide flag

        ; Play the arrival effect at the new position.
        mov r0,r9
        ldr r1,=479
        bl PlayEffectAnimationEntityStandard

        ; Successful teleport: continue to the shared collision handler.
        b @@apply_collision

    @@collision_two_tiles:
        ; Both forward tiles are blocked by terrain: no teleport occurred.
        mov r4,#2

    @@apply_collision:
        ; Apply collision damage only when the distance was reduced.
        cmp r4,#0
        beq @@resolve_arrival

        mov r0,r9                   ; Damage target: user
        mov r1,r4                   ; Number of blocked tiles
        mov r2,#0                   ; COLLISION_WALL
        bl DealCollisionDamage

        ; Two blocked tiles means no teleport: skip arrival effects.
        cmp r4,#2
        bge @@end_move

    @@resolve_arrival:
        mov r0,r9
        bl ResolveEntityArrival

    @@end_move:

        add sp,sp,#8
        pop {r4,lr}

        mov r0,#0
        mov r1,#0
        bl EndAction

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/SendMessageCustom.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/IsEdgeCutting.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/FindAvailableTileAroundEntity.asm"
.include "lib/SlideEntityToPos.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealCollisionDamage.asm"
.include "lib/PointCameraToPos.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/TilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/WaitFrame.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/EndAction.asm"

.pool

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

.align 4
shadow_sneak_message_table:
    .word shadow_sneak_message_en
    .word shadow_sneak_message_fr

shadow_sneak_message_en:
    .asciiz "[string:0] slips into the shadows!"

shadow_sneak_message_fr:
    .asciiz "[string:0] se glisse dans les ombres !"

.align 4

.endarea
.close