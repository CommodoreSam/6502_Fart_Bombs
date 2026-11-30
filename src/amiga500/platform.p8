%import input
%import input_keyboard
;;%import input_joystick
%import input_platform
%import easygfx
%import graphics
%import intuition
%import timer

platform {
    %asm {{
;.word MACRO
    macro .word
    dc.l \1
    ALIGN 4
    ENDM
    macro .byte
    dc.b \1
    ENDM
    }}

    const ubyte screen_width = 80
    const ubyte screen_height = 25
    const ubyte title_width = 80
    ubyte[80] @shared row0
    ubyte[80] @shared row1
    ubyte[80] @shared row2
    ubyte[80] @shared row3
    ubyte[80] @shared row4
    ubyte[80] @shared row5
    ubyte[80] @shared row6
    ubyte[80] @shared row7
    ubyte[80] @shared row8
    ubyte[80] @shared row9
    ubyte[80] @shared row10
    ubyte[80] @shared row11
    ubyte[80] @shared row12
    ubyte[80] @shared row13
    ubyte[80] @shared row14
    ubyte[80] @shared row15
    ubyte[80] @shared row16
    ubyte[80] @shared row17
    ubyte[80] @shared row18
    ubyte[80] @shared row19
    ubyte[80] @shared row20
    ubyte[80] @shared row21
    ubyte[80] @shared row22
    ubyte[80] @shared row23
    ubyte[80] @shared row24
    pointer[25] @shared bomb_array = [row0, row1, row2, row3, row4, row5, row6, row7, row8, row9, row10,
                            row11, row12, row13, row14, row15, row16, row17, row18, row19, row20,
                            row21, row22, row23, row24]
    ubyte max_difficulty = 5
    ubyte[5] grid_width = [22,32,52,62,72]
    ubyte[5] grid_height =[12,14,16,18,18]
    ubyte[5] grid_density = [11,10,8,8,7] ;lower number means more bombs
    ubyte[7] grid_mode = [80,80,80,80,80,80,80] ;screen mode for this difficulty level
    ;ubyte restore_width = 0                     ; video mode to restore to on exit
    ;ubyte restore_height = 0                    ; video mode to restore to on exit
    ;ubyte restore_bdcolor = 0                   ; save border color
    ;ubyte restore_bgcolor = 0                   ; save background color
    ;ubyte restore_color = 0                     ; save text color color
    bool sound_on = false
    bool first_time = true
    ;temporary labels for controls
    str[6] input_direction = ["wasd","up/dn/lt/rt","up/dn/lt/rt","up/dn/ly/ry","up/dn/lt/rt","up/dn/lt/rt"]
    str[6] input_flag = ["f","fire+dn","fire+dn","a","a","a"]
    str[6] input_uncover = ["u","fire+up","fire+up","b","b","b"]
    str[6] input_new = ["n","fire+rt","fire+rt","x","x","x"]
    str[6] input_help = ["c","fire+lt/c","fire+lt/c","c","c","c"]

    ; not being called yet
    sub cleanup() {
        ; free init.data
        exec.FreeMem(platform.init.data, txt.MAX_CUSTOM*16)
        ; free init.patterns
        exec.FreeMem(platform.init.patterns, platform.init.pattern_size)
        ; close screen/window
        easygfx.close()
        ; unload timer
        timer.closedevice()
        sys.exit(0)
    }

    sub set_screen_mode(ubyte mode) {

    }

    sub get_screen_mode() -> ubyte, ubyte, ubyte {
    return 0,0,0
    }

    uword[16] c64_palette = [
        $000, ; 0: black
        $FFF, ; 1: white
        $933, ; 2: red
        $7CB, ; 3: cyan
        $849, ; 4: purple
        $695, ; 5: green
        $438, ; 6: blue
        $CD7, ; 7: yellow
        $853, ; 8: orange
        $540, ; 9: brown
        $A77, ; 10: light red
        $444, ; 11: dark gray
        $777, ; 12: medium gray
        $BE7, ; 13: light green
        $79C, ; 14: light blue
        $AAA] ; 15: light gray

    ;^^intuition.Window win
    sub init() {
        ubyte menu_offset = platform.screen_width / 2 - 10

        if not easygfx.fullscreen(640, 200, 4, graphics.HIRES, 0) {
            ; exit
            sys.exit(1)
        }

        ; load custom palette
        easygfx.palette(c64_palette, 16)

        ; save *Screen's* rasterport for direct rendering
        txt.rastport = easygfx.rastport

        ; textio needs access to the window
        txt.window = easygfx.window

        ; set text to white (C64 palette)
;        graphics.SetAPen(txt.rastport, 1)
;        graphics.SetAPen(txt.RPort, 1)
        ; set background to black (C64 palette)
;        graphics.SetBPen(txt.rastport, 0)
;        graphics.SetBPen(txt.RPort, 0)

        ; clear the window. (initializes txt.Screen / txt.Color + raster port)
        txt.cls()

        ; copy custom font to *chip* ram for blitter access
        pointer data = exec.AllocMem(txt.MAX_CUSTOM*16, exec.MEMF_PUBLIC | exec.MEMF_CHIP)
        sys.memcopy(&txt.softfont, data, txt.MAX_CUSTOM*16)
        txt.custom_font = data

        ; copy custom patterns to *chip* ram for blitter access 
        const ubyte NUM_PATTERNS = 2
        const uword pattern_size = 2 * 8 * NUM_PATTERNS  ; 16 bits x 8 rows x N patterns
        pointer patterns = exec.AllocMem(pattern_size, exec.MEMF_PUBLIC | exec.MEMF_CHIP)
        sys.memcopy(&txt.patterns, patterns, pattern_size)
        ;txt.custom_patterns = patterns

        if not timer.opendevice() {
            txt.print("cannot open timer.device")
        }

        ; debug:
        ; clear bomb_array (debug: will this fix the random text I see in the playfield?)
;        ubyte i,j
;        ^^ubyte temp
;        for i in 0 to screen_height-1 {
;            temp = bomb_array[i]
;            for j in 0 to screen_width-1 {
;                temp[j] = 0
;            }
;        }
    }

    bool last_timer = false
    sub blink_timer() -> bool {
        ; HACK - should use a timer irq (or whatever is 1.3 compatible)
        long secs, micros = timer.getsystime()
        bool temp = ((micros & %10000000000000000000) == 0) as bool
        if temp != last_timer {
            last_timer = temp
            return true
        }
        return false
    }

    sub seed() {
        long secs, micros = timer.getsystime()
        ;math.rndseed(peekw($a1)+1,peekw($d012)+1)
        math.rndseed(lsw(micros)+1,msw(micros)+1)
    }

    sub SetAfPt(^^graphics.RastPort rp, pointer ptr_pattern, byte power_of_two) {
        rp.AreaPtrn = ptr_pattern
        rp.AreaPtSz = power_of_two
    }

    const word splash_height = 8*(screen_height-2)
    const word splash_width = 8*9
    ; use RectFill() to draw the background on the left/right
    sub splash_back() {
        alias w=txt.window

        platform.seed()

        ; wait for vertical blank
        graphics.WaitTOF()

        ; we want gray on black
        graphics.SetAPen(txt.rastport, 11)
        graphics.SetBPen(txt.rastport, 0)
        SetAfPt(txt.rastport, platform.init.patterns, 3)
        ; left side
        graphics.RectFill(txt.rastport, w.BorderLeft, w.BorderTop + txt.FONT_HEIGHT, w.BorderLeft+splash_width,w.Height-txt.FONT_HEIGHT)
        ; right side
        graphics.RectFill(txt.rastport, w.Width - splash_width, w.BorderTop + txt.FONT_HEIGHT, w.Width, w.Height-txt.FONT_HEIGHT)
        SetAfPt(txt.rastport, 0, 0)
    }

    uword last_scan
    ; index of gamepad selector is the input device we use
    ; NOTE: we can't use GETIN2 *and* keyboard joystick input
    ; or we get double events. (so input_keyboard commented out above)
    bool last_dpad_up
    bool last_dpad_down
    bool last_dpad_left
    bool last_dpad_right
    bool last_button_a
    bool fire_overload
    alias active_input = game.last_gamepad
    sub input_scan(bool scan_all) -> ubyte {
        ubyte key = cbm.GETIN2()
        uword snes

        ^^intuition.IntuiMessage msg = exec.GetMsg(txt.window.UserPort) as ^^intuition.IntuiMessage
        while msg != 0 {
            when msg.Class {
                intuition.IDCMP_VANILLAKEY -> key = msg.Code as ubyte
                intuition.IDCMP_RAWKEY -> key = msg.Code as ubyte
            }
            exec.ReplyMsg(msg as ^^exec.Message)
            msg = exec.GetMsg(txt.window.UserPort) as ^^intuition.IntuiMessage
        }

        when key {
            136 -> return game.EVENT_CONFIG
            54,68 -> return game.EVENT_NEW_GAME ; 'n' (or enter)
            17, 76 -> return game.EVENT_UP      ; 'w'
            32, 79 -> return game.EVENT_LEFT    ; 'a'
            33, 77 -> return game.EVENT_DOWN    ; 's'
            34, 78 -> return game.EVENT_RIGHT   ; 'd'
            35 -> return game.EVENT_FLAG        ; 'f'
            51 -> return game.EVENT_HELP        ; 'c'
            64 -> return game.EVENT_UNCOVER     ; ' '
            69 -> cleanup()                     ; escape to exit for now
        }
        ; debug
        return game.EVENT_NONE
        ; debug
        scan_all = false
        if scan_all {
            ;input.scan_all()

            if input.dpad_up != last_dpad_up and input.dpad_up == true {
                last_dpad_up = input.dpad_up
                return game.EVENT_UP
            }
            if input.dpad_down != last_dpad_down and input.dpad_down == true {
                last_dpad_down = input.dpad_down
                return game.EVENT_DOWN
            }
            if input.dpad_left != last_dpad_left and input.dpad_left == true {
                last_dpad_left = input.dpad_left
                return game.EVENT_LEFT
            }
            if input.dpad_right != last_dpad_right and input.dpad_right == true {
                last_dpad_right = input.dpad_right
                return game.EVENT_RIGHT
            }
            if input.button_a != last_button_a and input.button_a == true {
                last_button_a = input.button_a
                return game.EVENT_FLAG
            }
            last_dpad_up = input.dpad_up
            last_dpad_down = input.dpad_down
            last_dpad_left = input.dpad_left
            last_dpad_right = input.dpad_right
            last_button_a = input.button_a
            return game.EVENT_NONE
        } else {
            ;snes = input.get(active_input)
            txt.print("after snes")
        }
        if snes == last_scan return game.EVENT_NONE
        last_scan = snes
        if fire_overload {
            if (snes & input.BUTTON_A) == 0 {                                   ; fire pressed
                if ((snes & input.DPAD_UP) == 0) and ((snes & input.DPAD_DOWN) == 0) return game.EVENT_NONE
                if (snes & input.DPAD_UP) == 0 return game.EVENT_UNCOVER
                if (snes & input.DPAD_DOWN) == 0 return game.EVENT_FLAG
                if (snes & input.DPAD_RIGHT) == 0 return game.EVENT_NEW_GAME
            }
            if (snes & input.BUTTON_B) == 0 return game.EVENT_FLAG
            if (snes & input.BUTTON_X) == 0 return game.EVENT_UNCOVER
        } else {                                                            ; normal
            if ((snes & input.DPAD_UP) == 0) and ((snes & input.DPAD_DOWN) == 0) return game.EVENT_NEW_GAME
            if (snes & input.BUTTON_A) == 0 return game.EVENT_FLAG
            if (snes & input.BUTTON_B) == 0 return game.EVENT_UNCOVER
            if (snes & input.BUTTON_X) == 0 return game.EVENT_NEW_GAME
        }
        if (snes & input.DPAD_UP) == 0 return game.EVENT_UP
        if (snes & input.DPAD_DOWN) == 0 return game.EVENT_DOWN
        if (snes & input.DPAD_LEFT) == 0 return game.EVENT_LEFT
        if (snes & input.DPAD_RIGHT) == 0 return game.EVENT_RIGHT
        return game.EVENT_NONE
    }

    sub sound_init() {
        if first_time
            sound_on = true
        first_time=false
    }

    sub sound_toggle() {
        if sound_on
            sound_on = false
        else
            sound_on = true
    }

    sub sound_mute() {
    }

    sub sound_start() {

    }

    sub sound_clear() {
        sys.wait(10)
        sound_mute()
    }

    sub sound_flag() {
        sys.wait(10)
        sound_mute()
    }

    sub sound_small_bomb() {
        sys.wait(math.randrange(4))
    }

    sub sound_large_bomb() {
        sys.wait(70)
    }

    sub sound_won() {
        const ubyte waveform = %0001       ; triangle
        uword note
        for note in notes {
            ubyte note1 = lsb(note)
            ubyte note2 = msb(note)
            sys.wait(8)
        }
    }

    uword[] notes = [
        $1622, $1d26, $2229, $252e, $1424, $1f27, $2029, $2730,
        $122a, $122c, $1e2e, $1231, $202c, $3337, $212d, $3135,
        $1622, $162e, $161d, $1624, $1420, $1430, $1424, $1420,
        $1622, $162e, $161d, $1624, $1e2a, $1e3a, $1e2e, $1e2a,
        $142c, $142c, $141b, $1422, $1c28, $1c38, $1c2c, $1c28,
        $111d, $292d, $111f, $292e, $0f27, $0f27, $1633, $1627
    ]


    uword[] music_freq_table = [
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        732, 778, 826, 876, 928, 978, 1042, 1100, 1170, 1238, 1312, 1390, 1464, 1556,
        1652, 1752, 1856, 1956, 2084, 2200, 2340, 2476, 2624, 2780, 2928, 3112, 3304,
        3504, 3712, 3912, 4168, 4400, 4680, 4952, 5248, 5560, 5856, 6224, 6608, 7008,
        7424, 7824, 8336, 8800, 9360, 9904, 10496, 11120, 11712
    ]

}

game {
%option merge
    alias bomb_array = platform.bomb_array
    alias menu_offset = platform.init.menu_offset
    uword bombs_total
    uword bombs_found
    uword bombs_left
    ubyte col_count
    ubyte row_count
    ubyte board_topx
    ubyte board_topy
    ubyte col_current
    ubyte row_current
    ubyte x
    ubyte y
    const ubyte board_upperleft = 1
    const ubyte board_upperright = 2
    const ubyte board_lowerleft = 3
    const ubyte board_lowerright = 4
    const ubyte board_upperline = 5
    const ubyte board_lowerline = 5
    const ubyte board_leftline = 6
    const ubyte board_rightline = 6
    const ubyte board_tile_covered = 7
    const ubyte board_tile_revcovered = 7
    const ubyte board_tile_flag = '!'
    const ubyte board_tile_bomb = '*'
    const ubyte border_color = cbm.COLOR_BLUE
    const ubyte board_bgcolor = cbm.COLOR_BLACK
    const ubyte board_fgcolor = cbm.COLOR_YELLOW
    const ubyte board_tile_color = cbm.COLOR_YELLOW
    const ubyte board_scorecolor = cbm.COLOR_GREEN
    const ubyte board_tile_flagcolor = cbm.COLOR_RED
    const ubyte board_tile_bombcolor = cbm.COLOR_RED
    const bool reverse_covered_tile = false
    ubyte[] board_tile_num = [' ','1','2','3','4','5','6','7','8']
    ubyte[] board_tile_num_color = [board_bgcolor,
                                    cbm.COLOR_WHITE,
                                    cbm.COLOR_GREEN,
                                    cbm.COLOR_PURPLE,
                                    cbm.COLOR_CYAN,
                                    cbm.COLOR_YELLOW,
                                    cbm.COLOR_BLUE,
                                    cbm.COLOR_LIGHT_BLUE,
                                    cbm.COLOR_PINK]
    ubyte current_char
    ubyte cursor_char = 8
    ubyte difficulty
    uword uncovered


    ;
    ; This overrides (monkey-patches) the one in main.p8
    ;
    pointer[2] yesnotext = ["no ", "yes"] ; match boolean to index (0=false, 1=true)
    ;
    sub askyesno() -> ubyte {
        bool done = false
        ;pointer[2] yesnotext = ["no ", "yes"] ; match boolean to index (0=false, 1=true)

        ; ends up in ram
        ^^Selector yesno = memory("yesno", sizeof(Selector), 1)
        ;ubyte[sizeof(Selector)] yesno_storage
        ;^^Selector yesno = &yesno_storage
        yesno.index = 1
        yesno.num = 2
        yesno.column = 42
        yesno.row = board_topy + row_count + 1
        yesno.width = 3
        yesno.active = true
        yesno.choices = &yesnotext

        ; draw the selector first
        selector(yesno, game.EVENT_NONE)

        ; scan input
        ; these are events in the *menu* not gameplay so
        ; might seem slightly confusing. :)
        do {
          when platform.input_scan(false) {
              game.EVENT_LEFT -> {
                  selector(yesno, game.EVENT_LEFT)
              }
              game.EVENT_RIGHT -> {
                  selector(yesno, game.EVENT_RIGHT)
              }
              ; accept any button press to return answer.
              EVENT_FLAG, EVENT_NEW_GAME, EVENT_UNCOVER -> {
                  done = true
              }
          }
        } until done
        ; return whether it was yes or no.
        ; this and the play_again() caller should probably
        ; switch to returning a bool true/false.
        if yesno.index == 1 {
            return 'y'
        }
        return 'n'
    }

    ; shows help / object of the game
    sub draw_help(ubyte line_start) {
        txt.cls()
        platform.splash_back()
        txt.rvs_on()
        txt.plot(menu_offset+1,1)
        txt.print(" help ")
        txt.rvs_off()
        txt.plot(menu_offset+1,3)
        txt.color(board_scorecolor)
        txt.print("object:")
        txt.plot(menu_offset+1,4)
        txt.color(board_scorecolor)
        txt.print("-clear tiles.")
        txt.plot(menu_offset+1,5)
        txt.print("-flag bomb tiles.")
        txt.plot(menu_offset+1,6)
        txt.print("-number tiles")
        txt.plot(menu_offset+1,7)
        txt.print(" show bombs next")
        txt.plot(menu_offset+1,8)
        txt.print(" to that tile.")
        txt.plot(menu_offset+1,9)
        txt.print("-don't hit a b*mb!")
        txt.color(board_fgcolor)
        txt.plot(menu_offset+1,11)
        txt.rvs_on()
        txt.print(" game control ")
        txt.rvs_off()
        txt.plot(menu_offset+1,12)
        txt.color(board_scorecolor)
        txt.print("use ")
        txt.print(game.gamepadtext[game.last_gamepad])
        txt.plot(menu_offset+1,13)
        txt.print("move:")
        txt.plot(menu_offset+9,13)
        txt.color(board_fgcolor)
        txt.chrout(10)
        txt.rvs_on()
        txt.print(platform.input_direction[platform.active_input])
        txt.rvs_off()
        txt.plot(menu_offset+1,14)
        txt.color(board_scorecolor)
        txt.print("uncover:")
        txt.color(board_fgcolor)
        txt.plot(menu_offset+9,14)
        txt.chrout(10)
        txt.rvs_on()
        txt.print(platform.input_uncover[platform.active_input])
        txt.rvs_off()
        txt.color(board_scorecolor)
        txt.plot(menu_offset+1,15)
        txt.print("flag:")
        txt.plot(menu_offset+9,15)
        txt.color(board_fgcolor)
        txt.chrout(10)
        txt.rvs_on()
        txt.print(platform.input_flag[platform.active_input])
        txt.rvs_off()
        txt.plot(menu_offset+1,16)
        txt.color(board_scorecolor)
        txt.print("mark b*mbs to win")
        txt.color(board_tile_flagcolor)
        txt.chrout(game.board_tile_flag)
        txt.plot(menu_offset+1,18)
        txt.color(board_fgcolor)
        txt.print("exit help ")
        txt.color(board_tile_flagcolor)
        txt.print(platform.input_help[platform.active_input])
        txt.color(board_fgcolor)

        ; wait for input
        while platform.input_scan(true) == game.EVENT_NONE {}
    }

    sub draw_splash() {
        bool done = false
        difficulty=0
        do {
            txt.cls()
            platform.splash_back()
            ubyte exit_title = 'n'
            txt.color(board_fgcolor)
            txt.rvs_on()
            ;txt.plot(menu_offset+1,0)
            ;txt.print(" row zero........ ")
            txt.plot(menu_offset+1,1)
            txt.print("                   ")
            txt.plot(menu_offset+1,2)
            txt.print(" 68000 fart b*mbs! ")
            txt.plot(menu_offset+1,3)
            txt.print("       v2.4        ")
            txt.plot(menu_offset+1,4)
            txt.print("                   ")
            txt.rvs_off()
            txt.plot(menu_offset,6)
            txt.print("  by @commodoresam")
            txt.plot(menu_offset,7)
            txt.print("  & andrew gillham")

            txt.plot(menu_offset+2,15)
;            txt.color(board_fgcolor)
;            txt.print("press ")
            txt.color(board_tile_flagcolor)
            txt.print("fire/a")
            txt.color(board_fgcolor)
            txt.print(" to ")
            txt.color(board_tile_flagcolor)
            txt.print("start")
            txt.color(board_fgcolor)

            txt.plot(menu_offset+1,17)
;            txt.color(board_fgcolor)
;            txt.print("press ")
            txt.color(board_tile_flagcolor)
            txt.print("c")
            txt.color(board_fgcolor)
            txt.print(" for ")
            txt.color(board_tile_flagcolor)
            txt.print("control help")
            txt.color(board_fgcolor)

            ; call new selector handling
            ; use 255 as a signal to show help.
            difficulty = title_menu()
            if difficulty == 255 {
                game.draw_help(17)
            } else {
                done = true
            }
        } until done
    }

    sub draw_title() {
        ;This inits the main game counts at start and play agains
        bombs_total=0
        bombs_found=0
        bombs_left=0
        txt.cls()
        platform.splash_back()
        txt.color(board_fgcolor)
        txt.plot(menu_offset,0)
        txt.rvs_on()
        txt.print("  68000 fart b*mbs! ")
        txt.rvs_off()
    }

    ; override this to allow using RectFill() for speed
    sub midpart() {
        ; playboard middle tiles
        ; wait for vertical blank
        ;graphics.WaitTOF()
        ; we want gray on black
        graphics.SetAPen(txt.rastport, board_fgcolor)
        graphics.SetBPen(txt.rastport, board_bgcolor)
        platform.SetAfPt(txt.rastport, platform.init.patterns+16, 3)
        ; playfield midpart *for one line* right now
        ;graphics.RectFill(txt.rastport, (board_topx+1)*8, (board_topy+1)*8, (board_topx+1+col_count-2)*8,(board_topy+1+row_count-1)*8)
        ;graphics.RectFill(txt.rastport, txt.vcol*8, txt.vrow*8, (txt.vcol+col_count-2)*8,txt.vrow*8+7)
        graphics.RectFill(txt.rastport, txt.vcol as word *8, txt.vrow as word *8, ((txt.vcol+col_count) as word-2)*8,txt.vrow as word *8+7)
        platform.SetAfPt(txt.rastport, 0, 0)

        ; update screen/color ram (could memset it)
        uword toffset = (txt.vrow as uword)*txt.DEFAULT_WIDTH+txt.vcol
        ubyte tsize = col_count-2
        sys.memset(&txt.Screen[toffset], tsize, board_tile_covered)
        sys.memset(&txt.Color[toffset], tsize, board_fgcolor)
        txt.vcol += col_count-2
    }


    ; track last selection so each
    ; time we hit the menu we don't have to reconfigure.
    ubyte last_level
    ubyte last_gamepad
    ; we should draw the front menu and scan for input
    ; if the input is dpad we see if it is up/down/left/right
    ; and what that does for our menu.
    ; should we have a menu struct or just per selector struct?
    str @shared level1 = "level 01"
    str @shared level2 = "level 02"
    str @shared level3 = "level 03"
    str @shared level4 = "level 04"
    str @shared level5 = "level 05"
    str @shared level6 = "level 06"
    str @shared level7 = "level 07"
    pointer[7] @shared leveltext = [level1, level2, level3, level4, level5, level6, level7]
    str gamepad1 = "keyboard"
    str gamepad2 = "mouse"
    str gamepad3 = "joystick 1"
    str gamepad4 = "joystick 2"
    pointer[4] @shared gamepadtext = [gamepad1, gamepad2, gamepad3, gamepad4]
    ;
    sub title_menu() -> ubyte {
        bool done = false
        const ubyte level_choices = platform.max_difficulty
        ; set to maximum possible controllers. (8 for now)
        ;pointer[8] gamepadtext
        ubyte i
;        ubyte dev_count = input.count()
;        ^^input.Device tmp_device
;        for i in 0 to dev_count - 1 {
;            tmp_device = input.getdev(i)
;            gamepadtext[i] = tmp_device.name
;        }

        ; ends up in rom
;        ^^Selector levels = ^^Selector: [ 5, 4, 10, 8, leveltext ]
;        ^^Selector gamepads = ^^Selector: [ 2, 4, 12, 12, gamepadtext ]

        ; ends up in ram
        ^^Selector @shared levels = memory("levels", sizeof(Selector), 1)
        levels.index = last_level
        levels.num = platform.max_difficulty
        levels.column = 33
        levels.row = 10
        levels.width = 8
        levels.active = true
        levels.choices = &leveltext

        ^^Selector @shared gamepads = memory("gamepads", sizeof(Selector), 1)
        gamepads.index = last_gamepad
        ;gamepads.num = dev_count
        gamepads.num = 4
        gamepads.column = 30
        gamepads.row = 12
        gamepads.width = 21
        gamepads.active = false
        gamepads.choices = &gamepadtext

        ^^Selector temp

        ; "contains non constant elements"
;        uword[] selector_array = [levels, gamepads]
        ; this ends up in ram.
        pointer[2] @shared selector_array
        selector_array[0] = levels
        selector_array[1] = gamepads
        ubyte active_selector = 0

        ; initial draw of two selectors

        selector(levels, game.EVENT_NONE)
        selector(gamepads, game.EVENT_NONE)

        ; scan input
        ; these are events in the *menu* not gameplay so
        ; might seem slightly confusing. :)
        do {
            ; this is used to seed rnd(), varies by user input delay
;            platform.prngcnt++
            last_gamepad = gamepads.index
            when platform.input_scan(true) {
                EVENT_UP -> {
                    if active_selector > 0 {
                    ; deactivate old selector & redraw it
                    temp = selector_array[active_selector]
                    temp.active = false
                    selector(temp, EVENT_NONE)

                    active_selector--

                    ; activate new selector & redraw it
                    temp = selector_array[active_selector]
                    temp.active = true
                    selector(temp, EVENT_NONE)
                  }
              }
              EVENT_DOWN -> {
                  if active_selector < 1 {
                    ; deactivate old selector & redraw it
                    temp = selector_array[active_selector]
                    temp.active = false
                    selector(temp, EVENT_NONE)

                    active_selector++

                    ; activate new selector & redraw it
                    temp = selector_array[active_selector]
                    temp.active = true
                    selector(temp, EVENT_NONE)
                  }
              }
              EVENT_LEFT -> {
                  selector(selector_array[active_selector], EVENT_LEFT)
              }
              EVENT_RIGHT -> {
                  ; pass to active selector
                  selector(selector_array[active_selector], EVENT_RIGHT)
              }
              EVENT_NEW_GAME, EVENT_FLAG, EVENT_UNCOVER -> {
                  ; pressed START, so play game
                  done = true
              }
              EVENT_HELP -> {
                  ; pressed button C ("help" in menu), call help
                  return 255    ; signal we want the help screen.
              }
          }
          ; debug
        } until done
        ; keep track of menu selections.
        last_level = levels.index
;        ^^input.Device tmp_device
        ;tmp_device = input.getdev(gamepads.index)
        ;if (tmp_device.buttons < 2) {
        ;    platform.fire_overload = true
        ;} else {
        ;    platform.fire_overload = false
        ;}
        platform.fire_overload = true
        ; return difficulty level (0 based)
        return levels.index
    }

}

cbm {
%option merge

    ; C64 colors
    const ubyte COLOR_BLACK = 0
    const ubyte COLOR_WHITE = 1
    const ubyte COLOR_RED = 2
    const ubyte COLOR_CYAN = 3
    const ubyte COLOR_PURPLE = 4
    const ubyte COLOR_GREEN = 5
    const ubyte COLOR_BLUE = 6
    const ubyte COLOR_YELLOW = 7
    const ubyte COLOR_ORANGE = 8
    const ubyte COLOR_BROWN = 9
    const ubyte COLOR_PINK = 10
    const ubyte COLOR_DARK_GRAY = 11
    const ubyte COLOR_DARK_GREY = 11
    const ubyte COLOR_GRAY = 12
    const ubyte COLOR_GREY = 12
    const ubyte COLOR_LIGHT_GREEN = 13
    const ubyte COLOR_LIGHT_BLUE = 14
    const ubyte COLOR_LIGHT_GRAY = 15
    const ubyte COLOR_LIGHT_GREY = 15

    sub GETIN2() -> ubyte {
        ;return 'b'
        return 0
    }

    sub STOP2() -> bool {
        return false
    }
}

math {
%option merge
    sub randrange_rom(ubyte range) -> ubyte {
        return math.randrange(range)
    }
}
