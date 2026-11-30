; Prog8 definitions for the Text I/O and Screen routines for Amiga 500
; Creates a virtual text screen in a bitmapped window.

%import syslib
%import conv
%import intuition
%import easygfx

txt {

    %option no_symbol_prefixing, ignore_unused

    ; 40x25 with 8x8 font = 320 * 200 pixels.
    ; 80x25 with 8x8 font = 640 * 200 pixels.
    const uword DEFAULT_WIDTH = 80
    const uword DEFAULT_HEIGHT = 25

    ; zero relative index
    const ubyte MAX_CUSTOM = 9

    ; per character pixel dimensions
    const word FONT_WIDTH = 8
    const word FONT_HEIGHT = 8

    ; storage for virtual screen & color ram
    ubyte[DEFAULT_WIDTH * DEFAULT_HEIGHT] Screen
    ubyte[DEFAULT_WIDTH * DEFAULT_HEIGHT] Color
    ; 128 = print inverse character, 0 = normal
    ubyte inverse_mode = 0

    ; application window
    ^^intuition.Window window
    ; rasterport to render to
    ^^graphics.RastPort rastport

    ; pointer to custom font characters
    pointer custom_font

    ; virtual screen coords/color
    ubyte vcol
    ubyte vrow
    ubyte vcolor = 1        ; text color white (TODO: const colors)
    ubyte bcolor = 0        ; text background color 
    ; temporary screen coords/color (for txt.set* mostly))
    ubyte tcol
    ubyte trow
    ubyte tcolor = 1        ; text color white (TODO: const colors)
    ubyte icolor = 0        ; background / inverse color (black normally)

sub clear_screen() {
    vcolor = 1
    bcolor = 0
    ; clear Screen to blank (space) and Color to white
    sys.memset(txt.Screen, DEFAULT_WIDTH * DEFAULT_HEIGHT, 32)
    sys.memset(txt.Color, DEFAULT_WIDTH * DEFAULT_HEIGHT, vcolor)
    ; clear window to black
    easygfx.clear(bcolor)
}

sub cls() {
    clear_screen()
}

sub home() {
    plot(0,0)
}

sub nl() {
    chrout('\n')
;    vrow++
;    vcol=0
}

sub spc() {
    chrout(' ')
}

sub rvs_on() {
    inverse_mode = 1
}

sub rvs_off() {
    inverse_mode = 0
}

sub bell() {
;    chrout($fd)
}

sub column(ubyte col) {
    ; ---- set the cursor on the given column (starting with 0) on the current line
    vcol = col
}

sub get_column() -> ubyte {
    return vcol
}

sub row(ubyte rownum) {
    ; ---- set the cursor on the given row (starting with 0) on the current line
    vrow = rownum
}

sub get_row() -> ubyte {
    return vrow
}

;asmsub  fill_screen (ubyte character @ A, ubyte color @ Y) clobbers(A)  {
;    ; ---- fill the character screen with the given fill character and character color.
;    ;      (assumes screen and color matrix are at their default addresses)
;    ;      TODO
;
;    %asm {{
;        rts
;    }}
;}

;asmsub  clear_screenchars (ubyte character @ A) clobbers(Y)  {
;	; ---- clear the character screen with the given fill character (leaves colors)
;	;      (assumes screen matrix is at the default address)
;	; TODO
;	%asm {{
;	    rts
;	}}
;}

;asmsub  clear_screencolors (ubyte color @ A) clobbers(Y)  {
;	; ---- clear the character screen colors with the given color (leaves characters).
;	;      (assumes color matrix is at the default address)
;	; TODO
;	%asm {{
;	    rts
;        }}
;}

sub color (ubyte txtcol) {
    vcolor = txtcol
}

sub lowercase() {
    ; remove?
}

sub uppercase() {
    ; remove?
}

;asmsub  scroll_left  (bool alsocolors @ Pc) clobbers(A, Y)  {
;	; ---- scroll the whole screen 1 character to the left
;	;      contents of the rightmost column are unchanged, you should clear/refill this yourself
;	;      Carry flag determines if screen color data must be scrolled too
;	;  TODO
;
;	%asm {{
;	    rts
;        }}
;}

;asmsub  scroll_right  (bool alsocolors @ Pc) clobbers(A)  {
;	; ---- scroll the whole screen 1 character to the right
;	;      contents of the leftmost column are unchanged, you should clear/refill this yourself
;	;      Carry flag determines if screen color data must be scrolled too
;	; TODO
;	%asm {{
;	    rts
;        }}
;}

sub scroll_up  (bool alsocolors) {
	; ---- scroll the whole screen 1 character row up
	;      contents of the bottom row are unchanged, you should refill/clear this yourself
	;      alsocolors flag determines if screen color data must be scrolled too
	; TODO
        ; text screen
        sys.memcopy(&txt.Screen + DEFAULT_WIDTH, &txt.Screen, DEFAULT_WIDTH * (DEFAULT_HEIGHT-1))
        ; color screen
        sys.memcopy(&txt.Color + DEFAULT_WIDTH, &txt.Color, DEFAULT_WIDTH * (DEFAULT_HEIGHT-1))
        ; scroll frame buffer / bitmap / window

        ; clear bottom row of Screen ram
        sys.memset(&txt.Screen + (DEFAULT_WIDTH*(DEFAULT_HEIGHT-1)), DEFAULT_WIDTH, $20)
        ; clear bottom row of Color ram to current text color
        sys.memset(&txt.Color + (DEFAULT_WIDTH*(DEFAULT_HEIGHT-1)), DEFAULT_WIDTH, vcolor)
        ; clear bottom row of framebuffer / bitmap / window
}

;asmsub  scroll_down  (bool alsocolors @ Pc) clobbers(A)  {
;	; ---- scroll the whole screen 1 character down
;	;      contents of the top row are unchanged, you should refill/clear this yourself
;	;      Carry flag determines if screen color data must be scrolled too
;	; TODO
;	%asm {{
;	    rts
;        }}
;}

sub chrout(ubyte @shared char) {
        ubyte i

        ; linefeed
        if char == $0d {
            ; do something.
            ; set vcol to DEFAULT_WIDTH -1 then advance_cursor() to handle?
            ; advance_cursor checks vcol >= DEFAULT_WIDTH after it increments
            vcol = DEFAULT_WIDTH-1
            advance_cursor()
            return
        }

        ; update screen / color ram
        ; calculate text/color matrix offset
        uword t = vrow as uword * DEFAULT_WIDTH + vcol
        Screen[t] = char
        Color[t] = vcolor

        ; update graphics / window
        ; scroll if needed

        ; custom characters
        ; we have already updated screen/color ram (for cursor / covered block)
        if char <= MAX_CUSTOM {
            blit_char(vcol, vrow, char, vcolor)
            advance_cursor()
            return
        }

        ; we need to see if chrout or chrout_fb scrolls up if necessary.
        if inverse_mode != 0 {
            graphics.SetAPen(rastport, bcolor)
            graphics.SetBPen(rastport, vcolor)
        } else {
            graphics.SetAPen(rastport, vcolor)
            graphics.SetBPen(rastport, bcolor)
        }
        graphics.Move(rastport, vcol as word * FONT_WIDTH, vrow as word * FONT_HEIGHT+rastport.Font.Baseline)
        ; we want to replace the whole 8x8 block without any transparency
        graphics.SetDrMd(rastport, graphics.RP_JAM2)
        void graphics.Text(rastport, &char, 1)
        advance_cursor()
    }

    ;
    ; moves the cursor, scrolling if necessary
    ;
    sub advance_cursor() {
        vcol++
        if vcol >= DEFAULT_WIDTH {
            vcol = 0
            vrow++
            if vrow >= DEFAULT_HEIGHT {
                vrow--
                scroll_up(true)
            }
        }
    }

    ; draw via blitter
    sub blit_char(ubyte col, ubyte row, ubyte character, ubyte charcolor) {
        ; don't allow custom characters we don't have.
        if character > MAX_CUSTOM return
        graphics.SetAPen(rastport, charcolor)
        graphics.SetBPen(rastport, bcolor)
        graphics.SetDrMd(rastport, graphics.RP_JAM2)
        graphics.BltTemplate(
            custom_font + ((character as long) * 16),
            0,
            2,
            rastport,
            col as word * 8,
            row as word * 8,
            8,
            8)
    }

    ubyte[] softfont = [
        ; character 0 - hash pattern
        %11001100, $0,
        %11001100, $0,
        %00110011, $0,
        %00110011, $0,
        %11001100, $0,
        %11001100, $0,
        %00110011, $0,
        %00110011, $0,
        ; character 1 - upper left corner
        %00000000, $0,
        %00000000, $0,
        %00000000, $0,
        %00011111, $0,
        %00011111, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        ; character 2 - upper right corner
        %00000000, $0,
        %00000000, $0,
        %00000000, $0,
        %11111000, $0,
        %11111000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        ; character 3 - lower left corner
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011111, $0,
        %00011111, $0,
        %00000000, $0,
        %00000000, $0,
        %00000000, $0,
        ; character 4 - lower right corner
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %11111000, $0,
        %11111000, $0,
        %00000000, $0,
        %00000000, $0,
        %00000000, $0,
        ; character 5 - upper/lower line
        %00000000, $0,
        %00000000, $0,
        %00000000, $0,
        %11111111, $0,
        %11111111, $0,
        %00000000, $0,
        %00000000, $0,
        %00000000, $0,
        ; character 6 - left/right line
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        %00011000, $0,
        ; character 7 - covered tile
        %00000000, $0,
        %01111110, $0,
        %01111110, $0,
        %01111110, $0,
        %01111110, $0,
        %01111110, $0,
        %01111110, $0,
        %00000000, $0,
        ; character 8 - cursor crosshair
        %11100111, $0,
        %10000001, $0,
        %10000001, $0,
        %00000000, $0,
        %00000000, $0,
        %10000001, $0,
        %10000001, $0,
        %11100111, $0,
        ; character 9 - random character to find bugs
        %11100111, $0,
        %10000001, $0,
        %10000001, $0,
        %00011000, $0,
        %00011000, $0,
        %10000001, $0,
        %10000001, $0,
        %11100111, $0,
        ]

    ubyte[] patterns = [
        ; keep this as 16 bits x 8 since I need that for the covered tile
        ; pattern 0 - hash pattern
        %11001100, %11001100,
        %11001100, %11001100,
        %00110011, %00110011,
        %00110011, %00110011,
        %11001100, %11001100,
        %11001100, %11001100,
        %00110011, %00110011,
        %00110011, %00110011,
        ; pattern 1 - covered tile
        %00000000, %00000000,
        %01111110, %01111110,
        %01111110, %01111110,
        %01111110, %01111110,
        %01111110, %01111110,
        %01111110, %01111110,
        %01111110, %01111110,
        %00000000, %00000000,

        ]

sub print (str text) {
	; ---- print zero terminated string from A/Y
	; note: the compiler contains an optimization that will replace
	;       a call to this subroutine with a string argument of just one char,
	;       by just one call to CHROUT of that single char.

        ; print that thing
        ubyte i
        while text[i] != 0 {
            chrout(text[i])
            i++
        }
}

    sub print_bool(bool value) {
        if value
            txt.print("true")
        else
            txt.print("false")
    }

sub print_ub0  (ubyte value) {
	; ---- print the ubyte in A in decimal form, with left padding 0s (3 positions total)
;	%asm {{
;		jsr  conv.internal_ubyte2decimal
;		pha
;		tya
;		jsr  chrout
;		txa
;		jsr  chrout
;		pla
;		jmp  chrout
;	}}
}

sub print_ub  (ubyte value) {
    ubyte i
    str @shared temp = "   "

    if value == 0 {
        chrout('0')
        return
    }
    temp[0] = ' '
    temp[1] = ' '
    temp[2] = ' '
    temp[3] = 0

    i = 0
    while value > 0 {
        temp[2-i] = (value % 10) + '0'
        i++
        value /= 10
    }
    temp[3] = 0
    print(temp)
}

sub print_b  (byte value) {
	; ---- print the byte in A in decimal form, without left padding 0s
;	%asm {{
;		pha
;		cmp  #0
;		bpl  +
;		lda  #'-'
;		jsr  chrout
;+		pla
;		jsr  conv.internal_byte2decimal
;		jmp  print_ub._print_byte_digits
;	}}
}

sub print_ubhex  (ubyte value, bool prefix) {
	; ---- print the ubyte in A in hex form (if Carry is set, a radix prefix '$' is printed as well)
;	%asm {{
;		bcc  +
;		pha
;		lda  #'$'
;		jsr  chrout
;		pla
;+		jsr  conv.internal_ubyte2hex
;		jsr  chrout
;		tya
;		jmp  chrout
;	}}
}

sub print_ubbin  (ubyte value, bool prefix) {
	; ---- print the ubyte in A in binary form (if Carry is set, a radix prefix '%' is printed as well)
;	%asm {{
;		sta  P8ZP_SCRATCH_B1
;		bcc  +
;		lda  #'%'
;		jsr  chrout
;+		ldy  #8
;-		lda  #'0'
;		asl  P8ZP_SCRATCH_B1
;		bcc  +
;		lda  #'1'
;+		jsr  chrout
;		dey
;		bne  -
;		rts
;	}}
}

sub print_uwbin(uword value, bool prefix) {
	; ---- print the uword in A/Y in binary form (if Carry is set, a radix prefix '%' is printed as well)
;	%asm {{
;		pha
;		tya
;		jsr  print_ubbin
;		pla
;		clc
;		jmp  print_ubbin
;	}}
}

sub print_uwhex(uword value, bool prefix) {
	; ---- print the uword in A/Y in hexadecimal form (4 digits)
	;      (if Carry is set, a radix prefix '$' is printed as well)
;	%asm {{
;		pha
;		tya
;		jsr  print_ubhex
;		pla
;		clc
;		jmp  print_ubhex
;	}}
}

sub print_uw0(uword value) {
	; ---- print the uword in A/Y in decimal form, with left padding 0s (5 positions total)
;	%asm {{
;		jsr  conv.internal_uword2decimal
;		ldy  #0
;-		lda  conv.internal_uword2decimal.decTenThousands,y
;        beq  +
;		jsr  chrout
;		iny
;		bne  -
;+		rts
;	}}
}

sub print_uw(uword value) {
	; ---- print the uword in A/Y in decimal form, without left padding 0s
    if value == 0 {
        chrout('0')
        return
    }
    str @shared temp = "      "
    ubyte i
    while value > 0 {
        temp[4-i] = (value % 10) as ubyte + '0'
        i++
        value /= 10
    }
    temp[5] = 0
    i = 0
    while temp[i] == ' ' {
        i++
    }
    print(&temp[i])
}

sub print_w(word value) {
	; ---- print the (signed) word in A/Y in decimal form, without left padding 0's
;	%asm {{
;		cpy  #0
;		bpl  +
;		pha
;		lda  #'-'
;		jsr  chrout
;		tya
;		eor  #255
;		tay
;		pla
;		eor  #255
;		clc
;		adc  #1
;		bcc  +
;		iny
;+		jmp  print_uw
;	}}
}

sub input_chars(^^ubyte buffer) -> ubyte {
	; ---- Input a string (max. 80 chars) from the keyboard. Returns length in Y. (string is terminated with a 0 byte as well)
	;      It assumes the keyboard is selected as I/O channel!
	;  TODO
        return 0
}

sub setchr(ubyte col, ubyte row, ubyte @shared character) {
	; set the character in the screen matrix at the given position
        uword toffset = row as uword * DEFAULT_WIDTH + col
        Screen[toffset] = character
        ; custom characters
        ; we have already updated screen/color ram (for cursor / covered block)
        if character <= MAX_CUSTOM {
            blit_char(col, row, character, Color[toffset])
            return
        }
        ; update framebuffer
        graphics.SetAPen(rastport, Color[toffset])
        graphics.Move(rastport, col as word * FONT_WIDTH, row as word * FONT_HEIGHT+rastport.Font.Baseline)
        void graphics.Text(rastport, &character, 1)
}

sub getchr(ubyte col, ubyte row) -> ubyte {
	; get the character from a specific location in screen ram
        return Screen[row as uword * DEFAULT_WIDTH + col]
}

sub setclr(ubyte col, ubyte row, ubyte color) {
	; set the color in the screen matrix at the given position
        uword troffset = row as uword * DEFAULT_WIDTH + col
        Color[troffset] = color
        if Screen[troffset] <= MAX_CUSTOM {
            blit_char(col, row, Screen[troffset], color)
            return
        }
        ; update framebuffer
        graphics.SetAPen(rastport, color)
        graphics.Move(rastport, col as word * FONT_WIDTH, row as word * FONT_HEIGHT+rastport.Font.Baseline)
        void graphics.Text(rastport, &Screen[troffset], 1)
}

sub getclr(ubyte col, ubyte row) -> ubyte {
	; ---- get the color in the screen color matrix at the given location
        return Color[row as word * DEFAULT_WIDTH + col]
}

sub setcc(ubyte col, ubyte row, ubyte @shared character, ubyte charcolor)  {
	; ---- set char+color at the given position on the screen
        Screen[row as uword * DEFAULT_WIDTH + col] = character
        Color[row as uword * DEFAULT_WIDTH + col] = charcolor
        ; update framebuffer
        if character <= MAX_CUSTOM {
            blit_char(col, row, character, charcolor)
            return
        }
        graphics.SetAPen(rastport, charcolor)
        graphics.Move(rastport, col as word * FONT_WIDTH, row as word * FONT_HEIGHT+rastport.Font.Baseline)
        void graphics.Text(rastport, &character, 1)
}

sub plot(ubyte col, ubyte rownum) {
    vcol = col
    vrow = rownum
}

sub get_cursor() -> ubyte, ubyte {
    return get_column(), get_row()
}

sub waitkey() -> ubyte {
    return 0
}

sub width() -> ubyte {
    ; -- returns the text screen width (number of columns)
    return DEFAULT_WIDTH
}

sub height() -> ubyte {
    ; -- returns the text screen height (number of rows)
    return DEFAULT_HEIGHT
}

sub size() -> ubyte, ubyte {
    ; -- returns the text screen width in X and height in Y (number of columns and rows)
    return DEFAULT_WIDTH, DEFAULT_HEIGHT
}

}
