;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef ResetDamageData
        .definelabel ResetDamageData, 0x22F77D0
    .endif
    .ifndef CreateTemporaryEntity
        .definelabel CreateTemporaryEntity, 0x22E2DB0
    .endif
    .ifndef ApplyDamageAndEffects
        .definelabel ApplyDamageAndEffects, 0x2309068
    .endif
    .ifndef SetPreprocessorArgsStringToName
        .definelabel SetPreprocessorArgsStringToName, 0x02300E38
    .endif
    .ifndef GetLanguageType
        .definelabel GetLanguageType, 0x02020688
    .endif
    .ifndef LogMessage
        .definelabel LogMessage, 0x234C108
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/DealFixedDamageWithMessage.asm"


DealFixedDamageWithMessage:
    ; ------------------------------------------------------------------------------
    ; Deals fixed damage and displays a custom message in the same log group.
    ;
    ; r0: Target entity pointer
    ; r1: Damage amount
    ; r2: Damage source
    ; r3: Bilingual message table pointer [English, French]
    ;
    ; return r0: Net HP lost (max(0, HP before - HP after))
    ; ------------------------------------------------------------------------------

        push {r4-r10,lr}
        sub sp,sp,#0xE0

        mov r4,r0                  ; Target
        mov r5,r1                  ; Damage amount
        mov r6,r2                  ; Damage source
        mov r7,r3                  ; Bilingual message table

        ; Save HP before damage; skip invalid or fainted targets.
        cmp r4,#0
        beq @@skip
        cmp r5,#0
        ble @@skip
        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@skip
        ldrsh r9,[r0,#0x10]
        cmp r9,#0
        ble @@skip

        ; Initialize damage_data at sp + 0x10
        add r0,sp,#0x10
        bl ResetDamageData

        ; Create temporary attacker at sp + 0x24
        add r0,sp,#0x24
        bl CreateTemporaryEntity
        add r8,sp,#0x24            ; Temporary entity pointer

        ; Start a new message group for this collision.
        mov r0,#1
        bl SetMessageLogGroupStartFlag

        ; Set [string:0] to the target's name.
        mov r0,#0                   ; Global message preprocessor
        mov r1,#0                   ; [string:0]
        ldr r2,[r4,#0xB4]           ; Target monster struct
        mov r3,#0                   ; Unused
        str r3,[sp]                 ; Fifth arg: normal monster name
        bl SetPreprocessorArgsStringToName

        ; Select message language (English default, French = 2).
        bl GetLanguageType
        cmp r0,#2
        ldreq r1,[r7,#4]            ; French string pointer
        ldrne r1,[r7]               ; English string pointer

        ; Log custom message with temporary entity.
        mov r0,r8                   ; Same attacker as damage
        mov r2,#1                   ; Show popup
        bl LogMessage

        ; Keep next message in the same group
        mov r0,#0
        bl SetMessageLogGroupStartFlag

        ; Initialize damage_data (native wrapper behavior)
        mov r3,#0

        mov r0,#2
        str r0,[sp,#0x18]          ; MATCHUP_NEUTRAL

        str r5,[sp,#0x10]          ; damage
        str r3,[sp,#0x14]          ; DAMAGE_MESSAGE_MOVE

        strb r3,[sp,#0x1C]
        strb r3,[sp,#0x1E]
        strb r3,[sp,#0x1F]
        strb r3,[sp,#0x20]

        ; Prepare stack arguments
        str r3,[sp,#0x00]          ; exp_on_faint = false
        str r6,[sp,#0x04]          ; damage_source
        str r3,[sp,#0x08]          ; defender_response = false
        str r3,[sp,#0x0C]          ; fissure = false

        ; ApplyDamageAndEffects
        mov r0,r8                  ; Temporary attacker
        mov r1,r4                  ; Defender
        add r2,sp,#0x10            ; damage_data
        mov r3,#0                  ; false_swipe = false

        bl ApplyDamageAndEffects

        ; Return net HP lost after all native damage/revival processing.
        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@zero_hp_after
        ldrsh r0,[r0,#0x10]
        cmp r0,#0
        movlt r0,#0
        b @@compute_loss

    @@zero_hp_after:
        mov r0,#0

    @@compute_loss:
        sub r0,r9,r0
        cmp r0,#0
        movlt r0,#0
        b @@end

    @@skip:
        mov r0,#0

    @@end:
        add sp,sp,#0xE0
        pop {r4-r10,pc}

.pool