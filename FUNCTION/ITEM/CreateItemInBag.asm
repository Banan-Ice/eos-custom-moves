;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef InitStandardItem
        .definelabel InitStandardItem, 0x0200CFE0
    .endif
    .ifndef AddItemToBagNoHeld
        .definelabel AddItemToBagNoHeld, 0x0200F91C
    .endif
    .ifndef PrepareItemForPrinting
        .definelabel PrepareItemForPrinting, 0x02345728
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/AddItemDirectlyToBag.asm"

CreateItemInBag:
    ;-----------------------------------------------------------------
    ; Add an item directly to the Treasure Bag
    ;
    ; r0: User entity pointer
    ; r1: Item ID
    ; r2: Message type (0 = harvest, nonzero = find)
    ;
    ; return r0: 1 = item successfully added to the bag
    ;            0 = item could not be added (e.g. bag full)
    ;-----------------------------------------------------------------

        push {r4-r7,lr}  
        sub sp,sp,#12 

        mov r4,r0                    ; User
        mov r5,r1                    ; Item ID
        mov r6,r2                    ; Message type

        cmp r4,#0
        beq @@fail_no_user

        ; Initialize a clean item directly in our stack buffer.
        mov r0,sp                    ; struct item (6 bytes)
        mov r1,r5                    ; Item ID
        mov r2,#0                    ; Not sticky
        bl InitStandardItem

        ; Add it to the bag.
        mov r0,sp                    ; struct item*
        bl AddItemToBagNoHeld
        cmp r0,#0
        beq @@fail

        ; Prepare [item:0] from the in-memory item.
        mov r0,#0                    ; [item:0]
        mov r1,sp                    ; struct item*
        bl PrepareItemForPrinting

        ; Log success (automatically localized).
        mov r0,r4                    ; Message context
        cmp r6,#0
        ldreq r1,=item_harvest_table
        ldrne r1,=item_found_table
        mov r2,r4                    ; [string:0] = User
        mov r3,#5                    ; STRING_0 | NEW_GROUP
        bl SendMessageCustom

        mov r0,#1
        b @@end

    @@fail:
        mov r0,r4
        ldr r1,=item_failed_table
        mov r2,r4                    ; [string:0] = User
        mov r3,#5                    ; STRING_0 | NEW_GROUP
        bl SendMessageCustom

    @@fail_no_user:
        mov r0,#0

    @@end:
        add sp,sp,#12
        pop {r4-r7,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

.align 4
item_harvest_table:
    .word item_harvest_en
    .word item_harvest_fr

    item_harvest_en:
        .asciiz "[string:0] harvested a [item:0]!"
    item_harvest_fr:
        .asciiz "[string:0] a récolté [item:0] !"

.align 4
item_found_table:
    .word item_found_en
    .word item_found_fr

    item_found_en:
        .asciiz "[string:0] found a [item:0]!"
    item_found_fr:
        .asciiz "[string:0] a trouvé [item:0] !"

.align 4
item_failed_table:
    .word item_failed_en
    .word item_failed_fr

    item_failed_en:
        .asciiz "[string:0] couldn't add an item to the bag!"
    item_failed_fr:
        .asciiz "[string:0] n'a pas pu ajouter l'objet au sac!"

.align 4