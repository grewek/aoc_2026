HARDWARE_BASE equ $dff000
DMACON  equ     $096
DMACONR equ     $002

; COPPER HARDWARE REGISTERS ADDRESSES
COP1LC  equ     $080
COPJMP1 equ     $088

; BLITTER HARDWARE REGISSTERS ADDRESSES
BLTCON0 equ     $040
BLTCON1 equ     $042
BLTDPTH equ     $054
BLTDPTL equ     $056
BLTDMOD equ     $066
BLTSIZE equ     $058

_start:
        move.l  $4.w,a6                         ; Save the execution base address (This is the base address for "exec.library")
        move.l  #HARDWARE_BASE,a5               ; A5 as Base Address to the Hardware Registers (See above for the correct offsets)
        jsr     -$78(a6)                        ; LVO = -$78 Call Disable(void) -> void
        move.w  #$180,DMACON(a5)                ; Disable BPLEN and COPEN in the DMACON Register

        lea     copper_list,a0
        move.l  a0,COP1LC(a5)                   ; Set the copper list (COP1LC)
        move.w  #0,COPJMP1(a5)                  ; Reset the copper (COPJMP1)


        ;; Setup the playfield pointers to the correct position
        lea     screen_buffer,a1
        move.l  a1,d0
        move.w  d0,copper_bpl_init+2
        swap    d0
        move.w  d0,copper_bpl_init+6
        move.w  #$83c0,DMACON(a5)

        ;; Test our bitplane, we write a single byte ($FF) at the start of our buffer, this should show 8 COLOR01 pixels
        ;move.b  #$80,screen_buffer
        ;; Another test write #$ff to our screen_buffer+40
        ;move.b  #$ff,screen_buffer+40

        bsr     wait_for_blitter

; TEST CODE
        move    #0,d0
        move    #0,d1
        bsr     put_pixel

        move    #319,d0
        move    #0,d1
        bsr     put_pixel

        bsr     clear_screen
        bsr     wait_for_blitter
        move.w  #160,d0
        move.w  #128,d1
        bsr     put_pixel
;END TEST CODE
loop:
        bra     loop
        bsr     clear_screen
        bsr     wait_for_blitter
draw:
        move.w  #160,d0
        move.w  #128,d1
        jsr     put_pixel
        
        bra     loop

;; PutPixel(d0: &mut X-Coordinate, d1: Y-Coordinate) -> void
;; Local Variables
;; D3 = Calculated Offset
;; D4 = Bitindex of the pixel
;; A4 = start of screen buffer
put_pixel:
        movem.l d2-d7/a2-a6,-(sp)
        lea     screen_buffer,a4
        move.w  d0,d4
        not.b   d4
        move.w  #40,d3
        mulu.w  d1,d3
        lsr.w   #3,d0
        add.w   d0,d3
        bset.b  d4,(a4,d3.w)
        movem.l +(sp),d2-d7/a2-a6
        rts

wait_for_blitter:
        btst    #6,DMACONR(a5)                  ; Weird shenanigans for agnus >_<
wait:
        btst    #6,DMACONR(a5)
        bne     wait
        rts

;; Clear Screen(a5: HARDWARE_BASE_ADDRESS) -> void
;; This Route clears the screen_buffer with the help of the blitter.
clear_screen:
        ;0. Initialization and wait for blitter
        bsr     wait_for_blitter
        lea     screen_buffer,a4
        move.w  #$0100,BLTCON0(a5)              ; Enable Channel D for writing data to the target buffer
        move.w  #0,BLTCON1(a5)                  ; No settings necessary so we clear the register to zero
        move.l  a4,BLTDPTH(a5)                  ; Target that we want to clear needs to be in BLTDPTH
        move.w  #0,BLTDMOD(a5)                  ; No Modulo value necessary because we clear the whole screen and not a part of it
        move.w  #$4014,BLTSIZE(a5)              ; Set the size to the full display size, this also starts the blit
        rts


        section data,data_c

copper_list:
        ;; Copperlist initilization

        ;; Load BPLxPTH/L with the correct pointer value, the values here are just dummy values as we don't
        ;; know the position until the loader of the amiga os loads our code.
copper_bpl_init:
        dc.w    $00e2,$0000
        dc.w    $00e0,$0000
        ; Load BPLCON0
        dc.w    $0100,$1200
        ; Load BPLCON1
        dc.w    $0102,$0000
        ; Load BPLCON2
        dc.w    $0104,$0000
        ; Load BPLMOD
        dc.w    $0108,$0000
        ; Load DIWSTRT
        dc.w    $008e,$2c81
        ; Load DIWSTOP
        dc.w    $0090,$2cc1
        ; Load DDFSTRT
        dc.w    $0092,$0038
        ; Load DDFSTOP
        dc.w    $0094,$00d0
       
        ; Try a black background and the "programmers favorite(tm)" as foreground
        dc.w    $0180,$000
        ; Graphics programmers favorite color :)
        dc.w    $0182,$f0f
       
        ;; OLD CODE, Rainbow
        ;Initial Color for the Copperlist
        ;dc.w $0180, $000F
        ; Wait at 1st Line (Next Color: Red Color)
        ;dc.w $2C09, $FFFE
        ;dc.w $0180, $0F00
        ; Wait at 2nd Line (Next Color: Orange Color)
        ;dc.w $3609, $FFFE
        ;dc.w $0180, $0FA0
        ; Wait at 3rd Line (Next Color: Yellow Color)
        ;dc.w $4009, $FFFE
        ;dc.w $0180, $0FF0
        ; Wait at 4th Line (Next Color: Green Color)
        ;dc.w $4A09, $FFFE
        ;dc.w $0180, $00F0
        ; Wait at 5th Line (Next Color: Blue Color)
        ;dc.w $5409, $FFFE
        ;dc.w $0180, $000F
        ; Wait at 6th Line (Next Color: Indigo Color)
        ;dc.w $5E09, $FFFE
        ;dc.w $0180, $A0A
        ; Wait at 7th Line (Next Color: Violet Color)
        ;dc.w $6809, $FFFE
        ;dc.w $0180, $70F

        ;; Color half a line with red and the rest blue
        ;dc.w $7281, $FFFE
        ;dc.w $0180, $0F00
        ;End
        ;dc.w $7309, $FFFE
        ;dc.w $0180, $000F
        ;; OLD CODE END, Rainbow
        dc.w    $ffff,$fffe

        section bss,bss_c
screen_buffer:
        ds.b    10240                           ;Screenbuffer, as we only have one bit per plane every byte can store 8 pixels per byte
