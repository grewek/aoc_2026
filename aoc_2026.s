HARDWARE_BASE equ $dff000
DMACON  equ     $096
COP1LC  equ     $080
COPJMP1 equ     $088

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
        move.w  #$8180,DMACON(a5)

        ;; Test our bitplane, we write a single byte ($FF) at the start of our buffer, this should show 8 COLOR01 pixels
        ;move.b  #$80,screen_buffer
        ;; Another test write #$ff to our screen_buffer+40
        ;move.b  #$ff,screen_buffer+40

        move.w  #0,d0
        move.w  #0,d1
        bra     put_pixel

        move.w  #319,d0
        move.w  #0,d1
        bra     put_pixel

        move.w  #0,d0
        move.w  #255,d1
        bra     put_pixel

        move.w  #160,d0
        move.w  #128,d1
        bra     put_pixel

        move.w  #319,d0
        move.w  #255,d1
        bra     put_pixel
loop:
        bra     loop

        ;;; Ich möchte eine Routine schreiben, welche ein Pixel anhand eines Koordinatenpaares (x,y) auf die Vordergrund
        ;;; Farbe setzt (COLOR01). Hierfür müssen die folgenden Operationen durchgeführt werden:
        ;;; 1. Berechne Position des Bytes welches das Pixel beeinhaltet.
        ;;; 2. Finde das korrekte Bit, welches für den Pixel verantwortlich ist.
        ;;; 3. Aktiviere das gefundene Bit.
        ;;; PutPixel(x: int, y: int)
        ;;;
        ;;; D0 -> X Koordinate
        ;;; D1 -> Y Koordinate
        ;;;
        ;;; Beispiel PutPixel(0, 0) -> Aktiviere das erste Pixel in der ersten Zeile des Bildschirms
        ;;; Beispiel PutPixel(319, 255) -> Aktiviere das letzte Pixel unten Rechts

;; PutPixel(d0: &mut X-Coordinate, d1: Y-Coordinate) -> void
;; Local Variables
;; D3 = Calculated Offset
;; D4 = Bitindex of the pixel
;; A4 = start of screen buffer
put_pixel:
        lea     screen_buffer,a4
        ;; Calculate the index of the pixel first
        move.w  d0,d4
        not.b   d4
        ;; 1. Calculate the correct byte in our screen_buffer
        move.w  #40,d3
        mulu.w  d1,d3
        lsr.w   #3,d0
        add.w   d0,d3
        bset.b  d4,(a4,d3.w)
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
