%import input
%import input_keyboard
%import input_joystick
%import input_platform

platform {
    ; F256 io mapping save byte
    ubyte map

    ubyte screen_width = 80
    ubyte screen_height = 60
    const ubyte title_width = 40
    ubyte[80] row0
    ubyte[80] row1
    ubyte[80] row2
    ubyte[80] row3
    ubyte[80] row4
    ubyte[80] row5
    ubyte[80] row6
    ubyte[80] row7
    ubyte[80] row8
    ubyte[80] row9
    ubyte[80] row10
    ubyte[80] row11
    ubyte[80] row12
    ubyte[80] row13
    ubyte[80] row14
    ubyte[80] row15
    ubyte[80] row16
    ubyte[80] row17
    ubyte[80] row18
    ubyte[80] row19
    ubyte[80] row20
    ubyte[80] row21
    ubyte[80] row22
    ubyte[80] row23
    ubyte[80] row24
    ubyte[80] row25
    ubyte[80] row26
    ubyte[80] row27
    ubyte[80] row28
    ubyte[80] row29
    ubyte[80] row30
    ubyte[80] row31
    ubyte[80] row32
    ubyte[80] row33
    ubyte[80] row34
    ubyte[80] row35
    ubyte[80] row36
    ubyte[80] row37
    ubyte[80] row38
    ubyte[80] row39
    ubyte[80] row40
    ubyte[80] row41
    ubyte[80] row42
    ubyte[80] row43
    ubyte[80] row44
    ubyte[80] row45
    ubyte[80] row46
    ubyte[80] row47
    ubyte[80] row48
    ubyte[80] row49
    ubyte[80] row50
    ubyte[80] row51
    ubyte[80] row52
    ubyte[80] row53
    ubyte[80] row54
    ubyte[80] row55
    ubyte[80] row56
    ubyte[80] row57
    ubyte[80] row58
    ubyte[80] row59
    uword[60] bomb_array = [row0, row1, row2, row3, row4, row5, row6, row7, row8, row9, row10,
                            row11, row12, row13, row14, row15, row16, row17, row18, row19, row20,
                            row21, row22, row23, row24, row25, row26, row27, row28, row29, row30,
                            row31, row32, row33, row34, row35, row36, row37, row38, row39, row40,
                            row41, row42, row43, row44, row45, row46, row47, row48, row49, row50,
                            row51, row52, row53, row54, row55, row56, row57, row58, row59]
    ubyte max_difficulty = 7
    ubyte[7] grid_width = [12,22,30,36,60,76,76]
    ubyte[7] grid_height =[12,20,24,24,50,50,50]
    ubyte[7] grid_density = [11,10,9,8,10,10,9] ;lower number means more bombs
    ubyte[7] grid_mode = [40,40,40,40,80,80,80] ;screen mode for this difficulty level
    ubyte restore_width = 0                     ; video mode to restore to on exit
;    ubyte restore_height = 0                    ; video mode to restore to on exit
;    ubyte restore_bdcolor = 0                   ; save border color
;    ubyte restore_bgcolor = 0                   ; save background color
;    ubyte restore_color = 0                     ; save text color color
    bool sound_on
    bool first_time = true
    ;temporary labels for controls
    str[6] input_direction = ["wasd","up/dn/lt/rt","up/dn/lt/rt","up/dn/ly/ry","up/dn/lt/rt","up/dn/lt/rt"]
    str[6] input_flag = ["f","fire+dn","fire+dn","a","a","a"]
    str[6] input_uncover = ["u","fire+up","fire+up","b","b","b"]
    str[6] input_new = ["n","fire+rt","fire+rt","x","x","x"]
    str[6] input_help = ["c","c","c","c","c","c"]
    str[6] input_start = ["a","fire/a","fire/a","fire/a","fire/a","fire/a"]
    str game_title = "  6502 fart b*mbs!  "

    sub cleanup() {
        ; Restore initial screen size
        if restore_width != 0 {
            ; restore video mode
            set_screen_mode(restore_width)
        }
    }

    sub set_screen_mode(ubyte mode) {
        ubyte temp = 0 
        when mode {
            40 -> {
                f256.set_screen_mode(3)
                screen_height=30
            }
            80 -> {
                f256.set_screen_mode(0)
                screen_height=60
            }
            ; do nothing for invalid modes
            else -> {
                txt.print("BOGUS SCREEN MODE")
                repeat {}
            }
        }
        screen_width = mode
        platform.init.menu_offset = screen_width / 2 - 10
    }

    sub get_screen_mode() -> ubyte, ubyte, ubyte {
        return 0,80,60
    }


    sub init() {
        void, screen_width, screen_height = get_screen_mode()
        ubyte menu_offset = platform.screen_width / 2 - 10
        restore_width = 80
    }

    ; cleanup before exit, restoring video mode and/or colors.

    bool last_timer = false
    uword last_count = 3500
    sub blink_timer() -> bool {
        io_map()
        ; maybe use the high byte? ($d01b)
        ;bool temp = (@($d01a) >>7) as bool
        bool temp = (@($d01a) >>7) & (@($d01b) >>1) as bool
        io_unmap()
        
        if temp != last_timer {
            last_timer = temp
            last_count+=1
        }
        if last_count > 4000 {
            last_count = 0
            return true
        }
        return false
    }

    sub seed() {
        io_map()
        math.rndseed_rom(@($d018)+1, @($d01a)+1)
        io_unmap()
    }


    inline asmsub io_map() {
        %asm {{
            phy
            ldy  f256.io_ctrl
            sty  p8b_platform.p8v_map
            ldy  #0
            sty  f256.io_ctrl
            ply
        }}
    }

    inline asmsub io_unmap() {
        %asm {{
            phy
            ldy  p8b_platform.p8v_map
            sty  f256.io_ctrl
            ply
        }}
    }

    sub splash_back() {
        ubyte scrc_index
        ubyte scrr_index
        platform.seed()
        for scrc_index in 1 to (screen_width - 2) {
            for scrr_index in 1 to (screen_height - 2) {
                if scrc_index <= (screen_width / 2 - 12) or scrc_index >= screen_width / 2 + 11 {
                    txt.setchr(scrc_index,scrr_index,16)
                    txt.setclr(scrc_index,scrr_index,cbm.COLOR_BLACK|cbm.COLOR_GRAY>>4)
                }
            }
        }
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
        when key {
            136 -> return game.EVENT_CONFIG
            'n', 13 -> return game.EVENT_NEW_GAME
            'a', 157 -> return game.EVENT_LEFT
            'd', 29 -> return game.EVENT_RIGHT
            's', 17 -> return game.EVENT_DOWN
            'w', 145 -> return game.EVENT_UP
            'f' -> return game.EVENT_FLAG
            'c' -> return game.EVENT_HELP
            ' ' -> return game.EVENT_UNCOVER
        }
        if scan_all {
            input.scan_all()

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
            snes = input.get(active_input)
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
    }

    sub sound_large_bomb() {
    }

    sub sound_lost() {
        sound_large_bomb()
        sys.wait(70)
        sound_mute()
    }

    sub sound_won() {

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
    ; drawing characters
    const ubyte board_upperleft = 169
    const ubyte board_upperright = 170
    const ubyte board_lowerleft = 171
    const ubyte board_lowerright = 172
    const ubyte board_upperline = 173
    const ubyte board_lowerline = 173
    const ubyte board_leftline = 174
    const ubyte board_rightline = 174
    const ubyte board_tile_covered = 227
    const ubyte board_tile_revcovered = 227
    const ubyte board_tile_flag = 33
    const ubyte board_tile_bomb = 42

    ; colors
    const ubyte border_color = cbm.COLOR_BLUE
    const ubyte board_bgcolor = cbm.COLOR_BLACK
    const ubyte board_fgcolor = cbm.COLOR_YELLOW
    const ubyte board_tile_color = cbm.COLOR_YELLOW
    const ubyte board_scorecolor = cbm.COLOR_GREEN
    ; looks better reversed (>>4) but then splash isn't reversed
    const ubyte board_tile_flagcolor = cbm.COLOR_RED
    ; looks better reversed (>>4), but fills splash background
    const ubyte board_tile_bombcolor = cbm.COLOR_RED
    const bool reverse_covered_tile = true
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
    ubyte cursor_char = 'X'
    ubyte difficulty
    uword uncovered

    sub cursor_off(ubyte xb, ubyte yb) {
        ;redraws a tile in right color once cursor leaves or tile is modified by a process
        if txt.getchr(board_topx+xb,board_topy+yb) == cursor_char
            txt.setchr(board_topx+xb,board_topy+yb,current_char)
        when txt.getchr(board_topx+xb,board_topy+yb) {
            board_tile_covered -> {
                txt.setclr(board_topx+xb,board_topy+yb,board_tile_color >> 4)
            }
            ' ' -> {
                txt.setclr(board_topx+xb,board_topy+yb,board_tile_color)
            }
            board_tile_flag -> {
                txt.setclr(board_topx+xb,board_topy+yb,board_tile_flagcolor >> 4)
            }
            '1','2','3','4','5','6','7','8' -> {
                txt.setclr(board_topx+xb,board_topy+yb,board_tile_num_color[txt.getchr(board_topx+xb,board_topy+yb)-48])
            }
        }
    }


    ;
    ; This overrides (monkey-patches) the one in main.p8
    ;
    sub askyesno() -> ubyte {
        bool done = false
        str yes = "yes"
        str no = "no "
        uword[2] @nosplit yesnotext = [no, yes] ; match boolean to index (0=false, 1=true)

        ; ends up in ram
        ^^Selector yesno = memory("yesno", sizeof(Selector), 1)
        yesno.index = 1
        yesno.num = 2
        yesno.column = 21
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
        str blank="                   "
        txt.plot(menu_offset+menu_offset_add,line_start)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        ubyte menu_offset_add = ((platform.screen_width - (strings.length(platform.input_help[platform.active_input]) + 17)) / 2) - menu_offset
        txt.plot(menu_offset+menu_offset_add,line_start)
        txt.color(board_scorecolor)
        txt.print(" use ")
        txt.print(game.title_menu.gamepadtext[game.last_gamepad])
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        ; help slide 1
        txt.print(" move: ")
        txt.color(board_fgcolor)
        txt.rvs_on()
        txt.print(platform.input_direction[platform.active_input])
        txt.rvs_off()
        sys.wait(120)
        ; help slide 2
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.color(board_scorecolor)
        txt.print(" uncover: ")
        txt.color(board_fgcolor)
        txt.rvs_on()
        txt.print(platform.input_uncover[platform.active_input])
        txt.rvs_off()
        txt.color(board_scorecolor)
        sys.wait(120)
        ; help slide 3
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.color(board_scorecolor)
        txt.print(" flag: ")
        txt.color(board_fgcolor)
        txt.rvs_on()
        txt.print(platform.input_flag[platform.active_input])
        txt.rvs_off()
        sys.wait(120)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        ; help slide 4
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.color(board_scorecolor)
        txt.print(" new game: ")
        txt.color(board_fgcolor)
        txt.rvs_on()
        txt.print(platform.input_new[platform.active_input])
        txt.rvs_off()
        sys.wait(120)
        txt.plot(menu_offset+menu_offset_add,line_start)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        ; help slide end
        txt.plot(menu_offset+menu_offset_add,line_start)
        txt.print("  flag all bombs")
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(" correctly to win!")
        sys.wait(120)
        txt.plot(menu_offset+menu_offset_add,line_start)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
        ;draw_menu()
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
            txt.plot(menu_offset+1,1)
            txt.print("                  ")
            txt.plot(menu_offset+1,2)
            txt.print(" 6502 fart b*mbs! ")
            txt.plot(menu_offset+1,3)
            txt.print("      v2.5        ")
            txt.plot(menu_offset+1,4)
            txt.print("                  ")
            txt.rvs_off()
            txt.plot(menu_offset,6)
            txt.print("  by @commodoresam")
            txt.plot(menu_offset,7)
            txt.print("  & andrew gillham")

            ubyte menu_offset_add = ((platform.screen_width - (strings.length(platform.input_start[platform.active_input]) + 9)) / 2) - menu_offset
            txt.plot(menu_offset+menu_offset_add,15)
            txt.color(board_tile_flagcolor)
            txt.print(platform.input_start[platform.active_input])
            txt.color(board_fgcolor)
            txt.print(" to ")
            txt.color(board_tile_flagcolor)
            txt.print("start")
            txt.color(board_fgcolor)

            menu_offset_add = ((platform.screen_width - (strings.length(platform.input_help[platform.active_input]) + 17)) / 2) - menu_offset
            txt.plot(menu_offset+menu_offset_add,17)
            txt.color(board_tile_flagcolor)
            txt.print(platform.input_help[platform.active_input])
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

    ; track last selection so each
    ; time we hit the menu we don't have to reconfigure.
    ubyte last_level
    ubyte last_gamepad
    ; we should draw the front menu and scan for input
    ; if the input is dpad we see if it is up/down/left/right
    ; and what that does for our menu.
    ; should we have a menu struct or just per selector struct?
    sub title_menu() -> ubyte {
        bool done = false
        const ubyte level_choices = platform.max_difficulty
        str level1 = "level 01"
        str level2 = "level 02"
        str level3 = "level 03"
        str level4 = "level 04"
        str level5 = "level 05"
        str level6 = "level 06"
        str level7 = "level 07"
        ; zero terminated probably a waste of bytes as we should known size.
        uword[7] @nosplit leveltext = [level1, level2, level3, level4, level5, level6, level7]
;        str gamepad1 = "controller 1"
;        str gamepad2 = "controller 2"
;        uword[2] @nosplit gamepadtext = [gamepad1, gamepad2]

        ; set to maximum possible controllers. (8 for now)
        uword[8] @nosplit gamepadtext
        ubyte i
        ubyte dev_count = input.count()
        ^^input.Device tmp_device
        for i in 0 to dev_count - 1 {
            tmp_device = input.getdev(i)
            gamepadtext[i] = tmp_device.name
        }

        ; ends up in rom
;        ^^Selector levels = ^^Selector: [ 5, 4, 10, 8, leveltext ]
;        ^^Selector gamepads = ^^Selector: [ 2, 4, 12, 12, gamepadtext ]

        ; ends up in ram
        ^^Selector levels = memory("levels", sizeof(Selector), 1)
        levels.index = last_level
        levels.num = platform.max_difficulty
        levels.column = 13
        levels.row = 10
        levels.width = 8
        levels.active = true
        levels.choices = &leveltext

        ^^Selector gamepads = memory("gamepads", sizeof(Selector), 1)
        gamepads.index = last_gamepad
        gamepads.num = dev_count
        gamepads.column = 10
        gamepads.row = 12
        gamepads.width = 21
        gamepads.active = false
        gamepads.choices = &gamepadtext

        ^^Selector temp

        ; "contains non constant elements"
;        uword[] selector_array = [levels, gamepads]
        ; this ends up in ram.
        uword[2] selector_array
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
        tmp_device = input.getdev(gamepads.index)
        if (tmp_device.buttons < 2) {
            platform.fire_overload = true
        } else {
            platform.fire_overload = false
        }
        ; return difficulty level (0 based)
        return levels.index
    }

}


cbm {
%option merge

    sub STOP2() -> bool {
        return false
    }

    ; Foenix F256K2 colors
    const ubyte COLOR_BLACK = 0 << 4
    const ubyte COLOR_RED = 1 << 4
    const ubyte COLOR_DARK_BLUE = 2 << 4
    const ubyte COLOR_PURPLE = 3 << 4
    const ubyte COLOR_GREEN = 4 << 4
    const ubyte COLOR_DARK_GRAY = 5 << 4
    const ubyte COLOR_DARK_GREY = 5 << 4
    const ubyte COLOR_GRAY = 5 << 4
    const ubyte COLOR_GREY = 5 << 4
    const ubyte COLOR_BLUE = 6 << 4
    const ubyte COLOR_CYAN = 7 << 4
    const ubyte COLOR_BROWN = 8 << 4
    const ubyte COLOR_ORANGE = 9 << 4
    const ubyte COLOR_LIGHT_GRAY = 10 << 4
    const ubyte COLOR_LIGHT_GREY = 10 << 4
    const ubyte COLOR_PINK = 11 << 4
    const ubyte COLOR_LIGHT_GREEN = 12 << 4
    const ubyte COLOR_YELLOW = 13 << 4
    const ubyte COLOR_LIGHT_BLUE = 14 << 4
    const ubyte COLOR_WHITE = 15 << 4
}

