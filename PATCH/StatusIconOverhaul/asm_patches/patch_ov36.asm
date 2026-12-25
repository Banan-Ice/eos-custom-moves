; BurnHpPoisonRotationEU v0.9.2 — replaces BurnHpRotationEU v0.8
; ROM: EoS EU with ExtraSpace. This overlays the same 0x400-byte ov36 range.
; Data layout: 0x23D7FF0..0x23D81DF  burn+poison+cache hook
;              0x23D81E0..0x23D838F HP rotation+renderer hook
;              0x23D8390..0x23D83E7 indexed monster* cache (22*4)
;
; First hook: DisplayMonster immediately after FillMonsterStatusIconInfo.
; r5=monster*, r7=entity*. The original instruction was `mov r0,r7`.
.org BurnIconHookCodeEU
.area 0x1F0
    b BurnAndHpCacheHook
    .word 0x41504942                 ; 'BIPA' magic, version 0.9.2

BurnAndHpCacheHook:
    push {r4-r10,lr}
    mov r8,r5                       ; monster*
    ; r9 is set only after identifying Burn/Poison; no initial copy needed.
    cmp r8,#0
    beq @@done_burn

    ; Get the icon info and cache this monster* under its 0..21 icon slot.
    ldr r0,[r8,#0xB0]              ; statuses.unique_id
    bl GetMonsterStatusIconInfoEU
    cmp r0,#0
    beq @@done_burn
    mov r10,r0                     ; monster_status_icon_info*

    ldr r1,=STATUS_ICON_CONTROL_PTR_EU
    ldr r1,[r1]
    cmp r1,#0
    beq @@done_burn
    add r1,r1,#4                   ; info of slot 0
    sub r2,r10,r1                  ; offset within 22*0x50 records
    cmp r2,#0
    blt @@done_burn
    ldr r1,=0x6E0                 ; 22*0x50
    cmp r2,r1
    bhs @@done_burn
    mov r3,#0
@@cache_index:
    cmp r2,#0x50
    blt @@cache_store
    sub r2,r2,#0x50
    add r3,r3,#4                   ; 4 bytes per record
    b @@cache_index
@@cache_store:
    ldr r1,=HpMonsterCacheEU
    str r8,[r1,r3]                 ; store pointer to monster

    ; Native group: 1=Burn, 2=Poison, 3=Badly Poisoned.
    ; Reuse monster+0x0B with distinct markers, preventing cross-status leaks.
    ldrb r0,[r8,#0xBF]
    cmp r0,#1
    moveq r7,#2                     ; Burn head icon bit
    moveq r9,#0xA0                  ; Burn stacks marker
    beq @@stack_status_ok
    cmp r0,#2
    moveq r7,#4                     ; Poison (white skull)
    moveq r9,#0xB0                  ; Poison stacks marker
    beq @@stack_status_ok
    cmp r0,#3
    moveq r7,#8                     ; Toxic (purple skull)
    moveq r9,#0xB0                  ; Shared poison stacks marker
    beq @@stack_status_ok

    ; No custom status: display hook is READ-ONLY, never reset stacks here.
    ; Cure/new application functions own all mutations of monster+0x0B.
    b @@done_burn

@@stack_status_ok:
    ldrb r6,[r8,#0x0B]
    and r0,r6,#0xF0
    cmp r0,r9                       ; Burn=A, Poison=B
    bne @@done_burn
    and r6,r6,#0x0F
    cmp r6,#2
    blt @@done_burn
    cmp r6,#10
    bgt @@done_burn

    ldrb r0,[r10,#0x14]
    cmp r0,#0
    beq @@done_burn
    ldr r0,=STATUS_ICON_CONTROL_PTR_EU
    ldr r0,[r0]
    cmp r0,#0
    beq @@done_burn
    ldrb r0,[r0,#0x6E8]
    cmp r0,#0
    beq @@done_burn

    ; Do not draw the stack digit while the virtual HP phase is active
    ; (negative timer), nor on the frame just before phase begins.
    ldr r0,[r10,#0x34]
    cmp r0,#0
    ble @@done_burn
    ldr r0,[r10,#0x2C]
    cmp r0,r7                       ; Icon must match actual status
    bne @@done_burn
    ldr r0,[r10,#0x30]
    cmp r0,#0
    bne @@done_burn

    ; Same position approved in v0.7 (native moving sprite anchor).
    ldr r0,=DUNGEON_PTR_EU
    ldr r0,[r0]
    cmp r0,#0
    beq @@done_burn
    add r0,r0,#0x1A000
    add r0,r0,#0x200
    ldrsh r5,[r10,#0x16]
    ldrsh r1,[r10,#0x1A]
    add r5,r5,r1
    ldrsh r1,[r0,#0x24]
    sub r5,r5,r1
    ldrsh r4,[r10,#0x18]
    ldrsh r1,[r10,#0x1C]
    add r4,r4,r1
    ldrsh r1,[r0,#0x26]
    sub r4,r4,r1
    sub r4,r4,#16

    cmn r5,#16
    blt @@done_burn
    cmp r5,#272
    bge @@done_burn
    cmn r4,#8
    blt @@done_burn
    cmp r4,#192
    bge @@done_burn

    sub sp,sp,#16
    cmp r9,#0xA0                    ; Burn marker?
    moveq r0,#1                     ; RED (tested in v0.7)
    movne r0,#PoisonNumberColorEU   ; Poison candidate color (editable)
    str r0,[sp]
    str r6,[sp,#4]
    mov r0,#0
    str r0,[sp,#8]
    mov r0,r5
    mov r1,r4
    mov r2,#0
    mov r3,#255
    bl RenderStaticNumberOv29EU
    add sp,sp,#16
@@done_burn:
    pop {r4-r10,lr}
    mov r0,r7                      ; replay original instruction
    bx lr
.pool
.endarea

; Second hook: invoked instead of DisplayStatusIcon(info,0,camera) each frame.
; HP is inserted for 60 frames after the final HEAD icon in the cycle.
; Burn and Poison are ordinary native head icons, so they need no new slot.
; A negative frames_until_icon_change represents the virtual HP phase.
; If there are no head icons, HP is drawn every frame.
; CENTER icons continue through the original 0x022DE358 call.
.org HpRotationHookCodeEU
.area 0x1B0
HpRotationHook:
    push {r4-r10,lr}
    mov r8,r0                       ; info*
    mov r9,r2                       ; camera_pixel_pos*

    ldr r6,[r8,#0x0C]              ; HEAD available status flags
    cmp r6,#0
    beq @@no_head_icons

    ldr r0,[r8,#0x34]              ; native head countdown (60..0)
    cmp r0,#0
    blt @@hp_phase
    bne @@native_head

    ; On the last head icon when the native countdown reaches 0,
    ; insert an additional HP slot before the engine wraps to first.
    ldr r1,[r8,#0x2C]             ; current icon mask, first half
    cmp r1,#0
    beq @@native_head
    ldr r2,[r8,#0x30]             ; second half should be zero for head
    cmp r2,#0
    bne @@native_head
    sub r2,r1,#1                   ; bits lower than current bit
    bic r2,r6,r2                  ; all active bits at or above current
    cmp r2,r1                      ; current bit is highest active bit?
    bne @@native_head

    mvn r0,#60                     ; -61: 60 HP frames, then native resume
    str r0,[r8,#0x34]
@@hp_phase:
    ldr r0,[r8,#0x34]
    add r0,r0,#1
    str r0,[r8,#0x34]            ; -60..-1 => draw HP (60 frames)
    cmp r0,#0
    beq @@native_head             ; preserve last mask: native wraps correctly
    b @@draw_hp

@@no_head_icons:
    ; No head status icons: clear stale native head selection and show HP.
    ; The separate CENTER status icon call remains entirely native.
    mov r0,#0
    str r0,[r8,#0x2C]
    str r0,[r8,#0x30]
    str r0,[r8,#0x34]
    b @@draw_hp

@@native_head:
    mov r0,r8
    mov r1,#0
    mov r2,r9
    bl DisplayStatusIconEU
    b @@done_hp

@@draw_hp:
    ldrb r0,[r8,#0x14]            ; native visibility condition
    cmp r0,#0
    beq @@done_hp
    ldr r0,=STATUS_ICON_CONTROL_PTR_EU
    ldr r0,[r0]
    cmp r0,#0
    beq @@done_hp
    ldrb r1,[r0,#0x6E8]           ; native bottom-screen display enabled
    cmp r1,#0
    beq @@done_hp

    ; Find the cached monster* by the icon info's index (0..21).
    add r0,r0,#4
    sub r2,r8,r0
    cmp r2,#0
    blt @@done_hp
    ldr r3,=0x6E0
    cmp r2,r3
    bhs @@done_hp
    mov r3,#0
@@lookup_slot:
    cmp r2,#0x50
    blt @@got_slot
    sub r2,r2,#0x50
    add r3,r3,#4
    b @@lookup_slot
@@got_slot:
    ldr r0,=HpMonsterCacheEU
    ldr r7,[r0,r3]
    cmp r7,#0
    beq @@done_hp
    ldr r0,[r7,#0xB0]             ; check monster unique ID matches slot
    ldr r1,[r8,#4]
    cmp r0,r1
    bne @@done_hp
    ldrsh r6,[r7,#0x10]           ; current HP (signed 16-bit)
    cmp r6,#0
    ble @@done_hp

    ; Same moving sprite anchor and Y bias as v0.7 burn badge.
    ldrsh r5,[r8,#0x16]
    ldrsh r1,[r8,#0x1A]
    add r5,r5,r1
    ldrsh r1,[r9]
    sub r5,r5,r1
    ldrsh r4,[r8,#0x18]
    ldrsh r1,[r8,#0x1C]
    add r4,r4,r1
    ldrsh r1,[r9,#2]
    sub r4,r4,r1
    sub r4,r4,#16

    cmn r5,#16
    blt @@done_hp
    cmp r5,#272
    bge @@done_hp
    cmn r4,#8
    blt @@done_hp
    cmp r4,#192
    bge @@done_hp

    sub sp,sp,#16
    mov r0,#10                     ; NUMBER_COLOR_GREEN_0xA
    str r0,[sp]
    str r6,[sp,#4]                ; actual current HP
    mov r0,#0
    str r0,[sp,#8]                ; no sign
    mov r0,r5                     ; centered x
    mov r1,r4                     ; y
    mov r2,#0
    mov r3,#255
    bl RenderStaticNumberOv29EU
    add sp,sp,#16
@@done_hp:
    pop {r4-r10,pc}
.pool
.endarea

; Data: 22 icon records -> current monster pointer by native icon slot.
; Safe from reused icon slots because unique_id is checked on each draw.
.org HpMonsterCacheEU
.area 0x58
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
.endarea
