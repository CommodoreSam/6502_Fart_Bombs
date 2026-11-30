
;
; Cartridge launcher for MEGA65
;
    *= $8000
    jmp  _entry                 ; cold start vector
    jmp  _entry                 ; warm start vector
    .byte %00000001             ; flags: bit 0 = 1 is autostart
    .byte 'M', '6', '5'         ; M65 signature.
_entry:
    jsr  copyprog               ; EDMA copy upper 8KB of cartridge ROM 
    jsr  setuptimer             ; CIA2 timers need init/start
    jsr  setup                  ; Any other required setup prior to launch
    jmp  $2015                  ; Start the embedded RAM Prog8 code

    ;
    ; unreachable, we are done above
    ; so trigger machine code monitor
    ;
    brk

setuptimer:
        ; CIA1 seems to be setup and runs the same as normal or cart loaded.
        ; setup CIA2 as it is not running when the cart is started

        lda  #$ff
        ; set CIA2 Timer A to $ffff
        sta  $dd04
        sta  $dd05
        ; set CIA2 Timer B to $ffff
        sta  $dd06
        sta  $dd07

        ; set CIA2 Timer B latches
        sta  $dd12
        sta  $dd13

        ; enable CIA2 timers
        lda  #$03
        sta  $dd0d
        lda  #$41
        sta  $dd0e
        sta  $dd0f

        ; done
        rts

; CBM kernal setup routines
setup:
        CINT   = $FF81
        IOINIT = $FF84
        RAMTAS = $FF87
        RESTOR = $FF8A
        ; I'm not sure how much of this we want on MEGA65.
        jsr  IOINIT
        jsr  RAMTAS
        jsr  RESTOR
        jsr  CINT
        rts

;
; EDMA physical I/O address space to $2001 in the first 64KB.
; This copies the embedded Prog8 program to the normal startup spot in RAM. 
;
copyprog:
        ; Hardware Registers
        DMA_TRIGGER    = $D700      ; DMA trigger for regular mode
        DMACG_ADDR_M   = $D701      ; DMA List Address (Mid)
        DMACG_ADDR_H   = $D702      ; DMA List Address (High/Bank)
        DMACG_EN       = $D703      ; Sub-register for enabling DMA mode
        EDMA_MEGABYTE  = $D704      ; megabyte slice of start of DMA list. defaults to $00
        EDMA_TRIGGER   = $D705      ; Write DMA List Address (Low) to trigger EDMA

        lda #$00
        sta DMACG_EN            ; clear dma mode to F018A or default EDMA mode
        sta DMACG_ADDR_H        ; clear out the $D702 high byte
                                ; also clears $D704 mega-byte address parameter

        ; set the EDMA list address
        lda #>_dma_list          ; High byte of list address
        sta DMACG_ADDR_M        ; to middle byte
        lda #<_dma_list          ; Low-byte and trigger.
        sta EDMA_TRIGGER      ; The copy happens instantly here
        rts

.align 256
; -------- ENHANCED DMA OPTION LIST --------
_dma_list:
    .byte $0a               ; Option: Use F018A DMA list format
                            ; (no subcommand byte before modulo)
    .byte $80               ; Option: set source address megabyte offset
    .byte $40               ; Value: the '4' in $4008000? (or $40) (cart address)
    .byte $81               ; Option: set destination address megabyte offset
    .byte $00               ; Value: Base system 64KB
    .byte $00               ; End of enhanced option list

    ; Standard C65 F018A DMA body
    .byte $00               ; Command: $00 = copy (no chain)
    .word l_prog_end-l_prog_start   ; bytes to copy

    ; source
    .word l_prog_start  ; source address in ROM
    .byte $00               ; source bank byte (the '00' after '4' in $4008000)

    ; dest
    .word $2001             ; dest address in base ram
    .byte $00               ; dest bank byte

    ; modulo not used for standard copy
    .word $0000

;
; The embedded Prog8 code
;
l_prog_start:
.binary "../build/6502fb-mega65.prg" , 2
l_prog_end:
;
; end-of-file
;
