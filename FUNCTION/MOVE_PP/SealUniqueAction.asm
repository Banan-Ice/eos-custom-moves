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
    ; Seals or unseals a move and displays its name in the message log.
    ;
    ; r0: Move pointer
    ; r1: User entity pointer (message context)
    ; r2: Seal flag (0 = unseal, 1 = seal)
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r6,lr}

        mov r4,r0                  ; Move
        mov r5,r1                  ; User
        mov r6,r2                  ; Seal flag

        cmp r4,#0
        beq @@end

        ; Update the f_sealed bit.
        ldrh r0,[r4,#0x2]         ; Move flags2
        cmp r6,#0
        orrne r0,r0,#1            ; Seal: set f_sealed
        biceq r0,r0,#1            ; Unseal: clear f_sealed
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
        cmp r6,#0
        ldreq r1,=move_unsealed_table ; Unseal message (English / French)
        ldrne r1,=move_sealed_table   ; Seal message (English / French)
        mov r2,#0                     ; No entity-name substitution
        mov r3,#0                     ; Preserve [string:0] = move name; no new group
        bl SendMessageCustom

    @@end:
        pop {r4-r6,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

.align 4
move_sealed_table:
    .word move_sealed_en
    .word move_sealed_fr

    move_sealed_en:
        .asciiz "[string:0] was sealed!"

    move_sealed_fr:
        .asciiz "[string:0] a été scellée !"

.align 4
move_unsealed_table:
    .word move_unsealed_en
    .word move_unsealed_fr

    move_unsealed_en:
        .asciiz "[string:0] is no longer sealed!"

    move_unsealed_fr:
        .asciiz "[string:0] n'est plus scellée !"

.align 4