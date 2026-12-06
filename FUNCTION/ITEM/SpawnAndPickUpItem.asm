;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GenerateAndSpawnItem
        .definelabel GenerateAndSpawnItem, 0x2345014
    .endif
    .ifndef TryLeaderItemPickUp
        .definelabel TryLeaderItemPickUp, 0x2345C40
    .endif
    .ifndef TryNonLeaderItemPickUp
        .definelabel TryNonLeaderItemPickUp, 0x230FBD8
    .endif
    .ifndef GetLeader
        .definelabel GetLeader, 0x22E9F30
    .endif
    .ifndef PrepareItemForPrinting
        .definelabel PrepareItemForPrinting, 0x2345728
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetTileObjectAtEntity.asm"
    ; .include "lib/SpawnAndPickUpItem.asm"

SpawnAndPickUpItem:
    ;-----------------------------------------------------------------
    ; Spawns an item under the user, logs the item name and attempts
    ; to pick it up.
    ;
    ; r0: User entity pointer
    ; r1: Item ID
    ; r2: Message type (0 = harvest seed/berry, 1 = find other item)
    ;
    ; return r0: 1 = item spawned and pickup attempted
    ;            0 = item could not be spawned
    ;
    ; Messages are logged BEFORE pickup, as pickup can remove the
    ; spawned item entity. A successful pickup is not guaranteed.
    ;-----------------------------------------------------------------

        push {r4-r6,lr}
        sub sp,sp,#8

        mov r4,r0                  ; User
        mov r5,r1                  ; Item ID
        mov r6,r2                  ; Message type

        cmp r4,#0
        beq @@fail

        ; Check whether an item/trap already occupies the tile.
        mov r0,r4
        bl GetTileObjectAtEntity
        cmp r0,#0
        bne @@fail

        mov r0,#0
        str r0,[sp]               ; Sticky = false
        str r0,[sp,#4]            ; Check-in-bag = false
        mov r0,r5                 ; Item ID
        ldrh r1,[r4,#4]           ; X
        ldrh r2,[r4,#6]           ; Y
        mov r3,#0                 ; Quantity
        bl GenerateAndSpawnItem

        ; Verify that an object actually appeared on the tile.
        mov r0,r4
        bl GetTileObjectAtEntity
        cmp r0,#0
        beq @@fail
        ldr r1,[r0,#0xB4]         ; entity.info.item
        cmp r1,#0
        beq @@fail

        ; Prepare [item:0] while the ground item still exists.
        mov r0,#0                 ; [item:0]
        bl PrepareItemForPrinting

        ; Prepare [string:0] = user name.
        mov r0,#0
        mov r1,r4
        mov r2,#0
        bl ChangeString

        mov r0,#1
        bl SetMessageLogGroupStartFlag

        ; Pick the appropriate success message.
        mov r0,r4
        cmp r6,#0
        ldreq r1,=spawn_item_harvest_msg
        ldrne r1,=spawn_item_found_msg
        bl SendMessageWithStringLog

        ; Pick up the item, if possible.
        bl GetLeader
        cmp r0,r4
        beq @@leader_pickup

        mov r0,r4
        bl TryNonLeaderItemPickUp
        b @@success

    @@leader_pickup:
        add r0,r4,#4
        mov r1,#1
        bl TryLeaderItemPickUp

    @@success:
        mov r0,#1
        b @@end

    @@fail:
        cmp r4,#0
        beq @@fail_no_user

        mov r0,#0
        mov r1,r4
        mov r2,#0
        bl ChangeString
        mov r0,#1
        bl SetMessageLogGroupStartFlag
        mov r0,r4
        ldr r1,=spawn_item_failed_msg
        bl SendMessageWithStringLog
        b @@fail_no_user

    @@fail_no_user:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r6,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

spawn_item_harvest_msg:
    .asciiz "[string:0] harvested a [item:0]!"

spawn_item_found_msg:
    .asciiz "[string:0] found a [item:0]!"

spawn_item_failed_msg:
    .asciiz "[string:0] couldn't generate an item!"

.align 4