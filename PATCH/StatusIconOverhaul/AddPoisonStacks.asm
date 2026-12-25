; -----------------------------------------------------------------------------
; AddPoisonStacks — Explorers of Sky EU
;
; Use after successfully inflicting Poison (native status 2) or Toxic (3).
; This helper does NOT apply a status or print messages; it only writes stacks.
; It works independently of the SkyPatch but matches its storage convention.
;
; r0 = target entity*
; r1 = positive number of stacks to add
; r2 = 1 if the target ALREADY had Poison/Toxic BEFORE the current attack;
;      0 if Poison/Toxic was newly applied (reset old counter).
; return r0 = new total (1..10), or 0 if target/status/count invalid
;
; Storage monster+0x0B: 0xB0 | stacks. Burn uses 0xA0 | stacks.
; Mark old-status-before-applying, NOT status-after-applying; this ensures
; that fresh poison starts at 0 even if a stale B marker survived a cure.
; -----------------------------------------------------------------------------
AddPoisonStacks:
    cmp r0,#0
    beq @@invalid
    cmp r1,#0
    ble @@invalid
    ldr r3,[r0,#0xB4]
    cmp r3,#0
    beq @@invalid
    ldrb r12,[r3,#0xBF]
    cmp r12,#2
    beq @@status_ok
    cmp r12,#3
    bne @@invalid
@@status_ok:
    mov r12,#0
    cmp r2,#0
    beq @@add
    ldrb r12,[r3,#0x0B]
    and r0,r12,#0xF0
    cmp r0,#0xB0
    andeq r12,r12,#0x0F
    movne r12,#0
    cmp r12,#10
    movgt r12,#10
@@add:
    rsb r0,r12,#10
    cmp r1,r0
    movlt r0,r1
    add r0,r12,r0
    orr r12,r0,#0xB0
    strb r12,[r3,#0x0B]
    bx lr
@@invalid:
    mov r0,#0
    bx lr
