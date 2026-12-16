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

.definelabel CannotStandOnTileNoMonsterCheck, 0x2300384
.definelabel MoveMonsterToPos, 0x22F8FFC
.definelabel UpdateEntityPixelPos, 0x22E2380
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

        mov r4,#0                   ; Collision tiles: 0=full teleport, 1=fallback, 2=no teleport

        ; Find the tile two steps ahead of the user.
        mov r0,r9                   ; Origin: user
        mov r1,#2                   ; Distance: two tiles
        mov r2,#0                   ; Relative direction: current facing
        bl GetAlignedTileAndEntity  ; r0=X, r1=Y, r2=tile*, r3=monster*

        cmp r2,#0                   ; Invalid second tile (wall / out of bounds)
        beq @@fallback_one_tile     ; Try the closer tile first

        strh r0,[sp]                ; Candidate X
        strh r1,[sp,#2]             ; Candidate Y

        cmp r3,#0
        beq @@check_direct_destination

        ; Destination occupied: search the target's adjacent tiles, back first.
        mov r0,r3                   ; Center: occupant of the two-tile destination
        mov r1,r9                   ; Entity to teleport
        mov r2,#4                   ; Search behind target first
        mov r3,#0                   ; Normal terrain only
        bl FindAvailableTileAroundEntity
        cmp r0,#0
        beq @@end_move              ; No valid adjacent tile

        strh r1,[sp]                ; Destination X
        strh r2,[sp,#2]             ; Destination Y
        b @@teleport                ; Full-distance case: collision count stays 0

    @@check_direct_destination:

        ; Empty direct destination: allow normal or secondary terrain.
        mov r0,r9
        mov r1,sp
        mov r2,#1                    ; Check monster occupancy
        bl CanForceMoveToTile        ; 2=normal, 3=secondary/chasm
        cmp r0,#2
        bge @@teleport

        ; Otherwise, try the tile immediately in front of the user.
    @@fallback_one_tile:

        mov r0,r9
        mov r1,#1                   ; One tile forward
        mov r2,#0                   ; Current facing
        bl GetAlignedTileAndEntity

        cmp r2,#0                   ; Invalid first tile (wall / out of bounds)
        beq @@collision_two_tiles
        cmp r3,#0                   ; Is the one-tile fallback occupied?
        beq @@fallback_empty

        ; Occupied fallback: use the same search behind this Pokemon.
        mov r0,r3                   ; Center: fallback tile occupant
        mov r1,r9                   ; Entity to teleport
        mov r2,#4                   ; Search behind target first
        mov r3,#0                   ; Normal terrain only
        bl FindAvailableTileAroundEntity
        cmp r0,#0
        beq @@end_move              ; Occupied fallback, no valid nearby tile

        strh r1,[sp]                ; Destination X
        strh r2,[sp,#2]             ; Destination Y
        b @@teleport

    @@fallback_empty:
        strh r0,[sp]
        strh r1,[sp,#2]

        ; Fallback: permit secondary terrain, reject occupancy/walls.
        mov r0,r9
        mov r1,sp
        mov r2,#1                    ; Check monster occupancy
        bl CanForceMoveToTile        ; 2=normal, 3=secondary/chasm
        cmp r0,#1                    ; Occupied: not wall collision
        beq @@end_move
        cmp r0,#2                    ; 0: blocked by terrain
        blt @@collision_two_tiles

        mov r4,#1                    ; One-tile fallback succeeded

    @@teleport:

        ; Update logical position.
        mov r0,r9
        ldrh r1,[sp]
        ldrh r2,[sp,#2]
        mov r3,#0
        bl MoveMonsterToPos

        ; Synchronize graphical position instantly.
        mov r0,r9
        mov r1,#0
        bl UpdateEntityPixelPos

        mov r0,r9
        ldr r1,=479
        bl PlayEffectAnimationEntityStandard

        ; Log a localized message with the user's name in [string:0].
        mov r0,r9                       ; Message context: user
        ldr r1,=shadow_sneak_message_table
        mov r2,r9                       ; [string:0] = user
        mov r3,#1                       ; MESSAGE_STRING_0
        bl SendMessageCustom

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

        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/FindAvailableTileAroundEntity.asm"
.include "lib/GetPositionAdjacentTile.asm"
.include "lib/GetTileTerrainInfo.asm"
.include "lib/CanForceMoveToTile.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/IsEntityAirborne.asm"
.include "lib/IsEntityBurnt.asm"
.include "lib/IsEntityImmobilized.asm"
.include "lib/GetEntityDirection.asm"
.include "lib/GetCurrentSecondaryTerrainType.asm"
.include "lib/GetEntitySecondaryTerrainType.asm"
.include "lib/MoveForwardOneTileAnimation.asm"
.include "lib/MoveForwardOneTile.asm"
.include "lib/FindNearestSafeTileDirection.asm"
.include "lib/TryTerrainSplash.asm"
.include "lib/DealFixedDamageWithMessage.asm"
.include "lib/DealTargetFractionHPWithMessage.asm"
.include "lib/WaterTilePenalty.asm"
.include "lib/LavaTilePenalty.asm"
.include "lib/ChasmTilePenalty.asm"
.include "lib/ApplySecondaryTerrainPenalty.asm"
.include "lib/CheckTileTriggers.asm"
.include "lib/ResolveEntityArrival.asm"
.include "lib/DealCollisionDamage.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/IsEdgeCutting.asm"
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