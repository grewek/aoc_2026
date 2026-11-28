HARDWARE_BASE EQU    $DFF000
DMACON        EQU    $096
COP1LC        EQU    $080
COPJMP1       EQU    $088

_start:
       move.l $4.w,A6                  ; Save the execution base address (This is the base address for "exec.library")
       move.l #HARDWARE_BASE,A5        ; A5 as Base Address to the Hardware Registers (See above for the correct offsets)
       jsr -$78(A6)                    ; LVO = -$78 Call Disable(void) -> void
       move.w #$180,DMACON(A5)         ; Disable BPLEN and COPEN in the DMACON Register

       lea    copper_list,A0
       move.l A0,COP1LC(A5)            ; Set the copper list (COP1LC)
       move.w #0,COPJMP1(A5)           ; Reset the copper (COPJMP1)

       move.w #$8080,DMACON(A5)
       
loop:
       jmp loop
       rts

       SECTION data,data_c

copper_list:
       ;Initial Color for the Copperlist
       dc.w $0180, $000F
       ; Wait at 1st Line (Next Color: Red Color)
       dc.w $2C09, $FFFE
       dc.w $0180, $0F00
       ; Wait at 2nd Line (Next Color: Orange Color)
       dc.w $3609, $FFFE
       dc.w $0180, $0FA0
       ; Wait at 3rd Line (Next Color: Yellow Color)
       dc.w $4009, $FFFE
       dc.w $0180, $0FF0
       ; Wait at 4th Line (Next Color: Green Color)
       dc.w $4A09, $FFFE
       dc.w $0180, $00F0
       ; Wait at 5th Line (Next Color: Blue Color)
       dc.w $5409, $FFFE
       dc.w $0180, $000F
       ; Wait at 6th Line (Next Color: Indigo Color)
       dc.w $5E09, $FFFE
       dc.w $0180, $A0A
       ; Wait at 7th Line (Next Color: Violet Color)
       dc.w $6809, $FFFE
       dc.w $0180, $70F

       ;; Color half a line with red and the rest blue
       dc.w $7281, $FFFE
       dc.w $0180, $0F00
       ;End
       dc.w $7309, $FFFE
       dc.w $0180, $000F
       dc.w $FFFF, $FFFE