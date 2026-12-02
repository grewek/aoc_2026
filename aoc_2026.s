HARDWARE_BASE equ $dff000
DMACON  equ     $096
DMACONR equ     $002
VPOSR   equ     $004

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

; BLITTER HARDWARE REGISTERS VALUES
BLTCON0_BIT_CHANNEL_D equ (1<<8)
BLTCON0_VALUE equ BLTCON0_BIT_CHANNEL_D         ; We can OR more things together here
BLTCON1_VALUE equ 0
BLTCON_COMBINED_VALUE equ (BLTCON0_VALUE<<16)|BLTCON1_VALUE

BLTSIZE_HEIGHT_IN_LINES equ 256
BLTSIZE_WIDTH_IN_WORDS equ 20
BLTSIZE_VALUE equ (BLTSIZE_HEIGHT_IN_LINES<<6)|BLTSIZE_WIDTH_IN_WORDS

VPOSR_SCREEN_END_VALUE equ ($12c<<8)
VPOSR_MASK equ  $0001ff00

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

        lea     pixel_position_x,a2
loop:
        bsr     wait_for_frame
        bsr     clear_screen
        bsr     wait_for_blitter
draw:
        move.w  #0,d0
        move.w  #2,d1
        move.w  #'A',d2
        bsr     draw_glyph
        
        move.w  #1,d0
        move.w  #2,d1
        move.w  #'B',d2
        bsr     draw_glyph
        clr.l   d0

        ;move.w  (a2),d0
        ;move.w  #128,d1
        ;bsr     put_pixel
        

        ;cmpi.w  #319,(a2)
        ;bhs     .reset_x_position
        ;addi.w  #1,(a2)
        bra     loop
.reset_x_position:
        move.w  #0,(a2)
        bra     loop

;; DrawString(a2: *Text, d3: start_x, d4: start_y)
draw_string:
;; while *a2 != 0
.loop:
;;    d2 = *a2
        move.b (a2)+,d2
;;    call DrawGlyph(d3, d4, d2)
        move.w d3,d0
        move.w d4,d1
        bsr draw_glyph
;;    a2 = a2 + 1
;;    d0 = d0 + 1
        cmp.b #39,d3
        bne .continue
;;    if d0 > 255
;;      d4 = d4 + 1
;;      d3 = 0
.continue
        beq .loop
        rts

;; DrawGlyph(d0: cell_index, d1: text_row_index, d2: ascii_code)
;; Local Variables
;; => A0 (Pointer to source bitmap)
;; => A1 (Pointer to screen_buffer)
;; => D0 (Loop Counter)
draw_glyph:
        movem.w d2,-(a7)
        ;; Initialize Variables
        lea     glyph_a,a0
        lea     screen_buffer,a1
        
        ;; Derive the correct glyph index from the ASCII code
        subi.b  #'A',d2
        
        ;; Calculate the glyph starting point from glyph index
        mulu.w  #8,d2
        adda.w  d2,a0
        
        ;; Calculate row and cell index
        ;; We can use d0 for these calculations
        ;; we add the result of this onto the screen_buffer
        ;; so we don't need the x value anylonger.
        mulu.w  #320,d1
        adda.w  d1,a1
        adda.w  d0,a1

        ;; Start of loop
        move.l  #7,d0                           ;D0 = index
.copy_loop:
        ;; Retrieve the byte from a0 and increment it to point at the next byte, then put the read byte into the screen_buffer
        move.b  (a0)+,(a1)
        ;; advance a1 by 40 bytes
        adda.l  #40,a1
        ;; do
        dbra    d0,.copy_loop
        
        movem.w (a7)+,d2
        rts

;; PutPixel(d0: &mut X-Coordinate, d1: &mut Y-Coordinate) -> void
;; Local Variables (Values are overwritten):
;; => A0 (Pointer to the Screen Buffer)
put_pixel:
        lea     screen_buffer,a0
        mulu.w  #40,d1
        adda.w  d1,a0
        move.w  d0,d1
        lsr.w   #3,d1
        not.b   d0
        bset.b  d0,(a0,d1.w)
        rts


wait_for_frame:
.loop_wait_left_line_300:
        move.l  VPOSR(a5),d0
        and.l   #VPOSR_MASK,d0
        cmp.l   #VPOSR_SCREEN_END_VALUE,d0
        beq     .loop_wait_left_line_300
.loop_wait_line_300:
        move.l  VPOSR(a5),d0
        and.l   #VPOSR_MASK,d0
        cmp.l   #VPOSR_SCREEN_END_VALUE,d0
        bne     .loop_wait_line_300
        
        rts

wait_for_blitter:
        btst    #6,DMACONR(a5)                  ; Weird shenanigans for agnus >_<
.wait:
        btst    #6,DMACONR(a5)
        bne     .wait
        rts

;; clear_screen(a5: HARDWARE_BASE_ADDRESS) -> void
;; Clear the screen by using the blitter
;; __NOTE__: It is assumed that the caller waits for the BBUSY bit after clearing the screen before continuing to draw anything
;;           into the screen_buffer. Failure to comply will lead to a race condition.
;; Modified Blitter Hardware Registers:
;; { BLTCON0, BLTCON1 } => Written as one longword
;; => BLTDPTH
;; => BLTMOD
;; => BLTSIZE
clear_screen:
        bsr     wait_for_blitter                ; Wait for any outstanding blitter operations(BBUSY Bit) before processing the clear screen operation
        move.l  #BLTCON_COMBINED_VALUE,BLTCON0(a5) ; Enable Channel D for writing data to the target buffer
        move.l  #screen_buffer,BLTDPTH(a5)      ; Target that we want to clear needs to be in BLTDPTH
        move.w  #0,BLTDMOD(a5)                  ; We set a blitter modulo of 0 to clear the whole screen.
        move.w  #BLTSIZE_VALUE,BLTSIZE(a5)      ; Set the size to the full display size, this also starts the blit
        rts


        section data,data_c

copper_list:
        ;; Copperlist initialization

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


pixel_position_x: dc.w 0



glyph_a:
        dc.b    %00011000
        dc.b    %00100100
        dc.b    %01000010
        dc.b    %01000010
        dc.b    %01111110
        dc.b    %01000010
        dc.b    %01000010
        dc.b    %00000000
glyph_b:
        dc.b    %01111100
        dc.b    %01000010
        dc.b    %01000100
        dc.b    %01111000
        dc.b    %01000100
        dc.b    %01000010
        dc.b    %01111100
        dc.b    %00000000
        section bss,bss_c
screen_buffer:
        ds.b    10240                           ;Screenbuffer, as we only have one bit per plane every byte can store 8 pixels per byte
