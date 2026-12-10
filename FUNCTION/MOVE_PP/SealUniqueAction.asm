;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

.ifndef GetMoveName
    .definelabel GetMoveName, 0x20134FC
.endif

.ifndef SetMessageLogPreprocessorArgsString
    .definelabel SetMessageLogPreprocessorArgsString, 0x234BCB4
.endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/SealUniqueAction.asm"

SealUniqueAction:
    ;-----------------------------------------------------------------
    ; Seals a move and displays its name in the message log.
    ;
    ; r0: Move pointer
    ; r1: User entity pointer (message context)
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r6,lr}

        mov r4,r0                  ; Move
        mov r5,r1                  ; User

        cmp r4,#0
        beq @@end

        ; Seal the move.
        ldrh r0,[r4,#0x2]         ; Move flags2
        orr r0,r0,#1              ; f_sealed
        strh r0,[r4,#0x2]

        ; Retrieve the move name.
        ldrh r0,[r4,#0x4]         ; Move ID
        bl GetMoveName

        ; Replace [string:0] with the move name.
        mov r1,r0
        mov r0,#0
        bl SetMessageLogPreprocessorArgsString

        ; Display the message.
        mov r0,r5
        ldr r1,=move_sealed_table    ; English / French message table
        mov r2,#0                    ; No entity-name substitution
        mov r3,#0                    ; Preserve [string:0] = move name; no new group
        bl SendMessageCustom

    @@end:
        pop {r4-r6,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

move_sealed_table:
    .word move_sealed_en
    .word move_sealed_fr

    move_sealed_en:
        .asciiz "[string:0] was sealed!"

    move_sealed_fr:
        .asciiz "[string:0] a été scellée !"

.align 4