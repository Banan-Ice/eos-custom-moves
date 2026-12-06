;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

;-----------------------------------------------------------------
; MESSAGE FLAGS
;-----------------------------------------------------------------

    .ifndef MESSAGE_STRING_0
        .definelabel MESSAGE_STRING_0, 1
    .endif
    .ifndef MESSAGE_STRING_1
        .definelabel MESSAGE_STRING_1, 2
    .endif
    .ifndef MESSAGE_NEW_GROUP
        .definelabel MESSAGE_NEW_GROUP, 4
    .endif

SendMessageCustom:
    ;-----------------------------------------------------------------
    ; Displays a message with optional Pokemon name substitutions.
    ;
    ; r0: Message context entity pointer
    ; r1: Message string pointer
    ; r2: Entity for [string:0] (if enabled)
    ; r3: Flags (bit 0 = string:0, bit 1 = string:1,
    ;            bit 2 = new message group)
    ; stack[0]: Entity for [string:1] ONLY if bit 1 is set
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r8,lr}             ; 24 bytes, 8-byte aligned

        mov r4,r0                  ; Message context
        mov r5,r1                  ; Message string
        mov r6,r2                  ; [string:0] entity
        mov r7,r3                  ; Flags

        tst r7,#MESSAGE_STRING_0
        beq @@string_1
        cmp r6,#0
        beq @@string_1
        mov r0,#0
        mov r1,r6
        mov r2,#0
        bl ChangeString

    @@string_1:

        tst r7,#MESSAGE_STRING_1
        beq @@group
        ldr r8,[sp,#24]           ; Fifth argument: only read if enabled
        cmp r8,#0
        beq @@group
        mov r0,#1
        mov r1,r8
        mov r2,#0
        bl ChangeString

    @@group:

        tst r7,#MESSAGE_NEW_GROUP
        beq @@send
        mov r0,#1
        bl SetMessageLogGroupStartFlag

    @@send:

        mov r0,r4
        mov r1,r5
        bl SendMessageWithStringLog

        pop {r4-r8,pc}

.pool