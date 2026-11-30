%import input
%import input_keyboard
;%import input_joystick
%import input_platform

platform {

    ubyte screen_width = 40
    ubyte screen_height = 25
    const ubyte title_width = 40
    ubyte[40] row0
    ubyte[40] row1
    ubyte[40] row2
    ubyte[40] row3
    ubyte[40] row4
    ubyte[40] row5
    ubyte[40] row6
    ubyte[40] row7
    ubyte[40] row8
    ubyte[40] row9
    ubyte[40] row10
    ubyte[40] row11
    ubyte[40] row12
    ubyte[40] row13
    ubyte[40] row14
    ubyte[40] row15
    ubyte[40] row16
    ubyte[40] row17
    ubyte[40] row18
    ubyte[40] row19
    ubyte[40] row20
    ubyte[40] row21
    ubyte[40] row22
    ubyte[40] row23
    ubyte[40] row24
    uword[25] bomb_array = [row0, row1, row2, row3, row4, row5, row6, row7, row8, row9, row10,
                            row11, row12, row13, row14, row15, row16, row17, row18, row19, row20,
                            row21, row22, row23, row24]
    ubyte max_difficulty = 5
    ubyte[5] grid_width = [12,24,30,36,36]
    ubyte[5] grid_height =[12,15,19,19,19]
    ubyte[5] grid_density = [11,10,8,8,7] ;lower number means more bombs
    ubyte[5] grid_mode = [40,40,40,40,40] ;screen mode for this difficulty level
    ubyte restore_width = 0                     ; video mode to restore to on exit
    ubyte restore_height = 0                    ; video mode to restore to on exit
    ubyte restore_bdcolor = 0                   ; save border color
    ubyte restore_bgcolor = 0                   ; save background color
    ubyte restore_color = 0                     ; save text color color
    bool sound_on
    bool first_time = true
    ;temporary labels for controls
    str[6] input_direction = ["wasd","up/dn/lt/rt","up/dn/lt/rt","up/dn/lt/rt","up/dn/lt/rt","up/dn/lt/rt"]
    str[6] input_flag = ["f","fire+dn","fire+dn","a","a","a"]
    str[6] input_uncover = ["u","fire+up","fire+up","b","b","b"]
    str[6] input_new = ["n","fire+rt","fire+rt","x","x","x"]
    str[6] input_help = ["c","c","c","c","c","c"]
    str[6] input_start = ["enter","fire/a","fire/a","fire/a","fire/a","fire/a"]
    str game_title = "  6502 fart b*mbs!  "

    sub cleanup() {

    }

    sub set_screen_mode(ubyte mode) {

    }

    sub get_screen_mode() -> ubyte, ubyte, ubyte {
    return 0,0,0
    }


    sub init() {
        ubyte menu_offset = platform.screen_width / 2 - 10
    }

    uword blink_count
    const uword BLINK_POLLS = 2000      ; tune by eye

    sub blink_timer() -> bool {
        blink_count++
        if blink_count >= BLINK_POLLS {
            blink_count = 0
            return true
        }
        return false
    }


    ; incremented in input busy loops
    uword prngcnt
;    bool seeded = false
    sub seed() {
        ; only seed once
;        if seeded {
;            return
;        }
;        seeded = true
        math.rndseed_rom(peekw($4e) ^ prngcnt | 1, prngcnt * 21 + 692 | 1)
    }

    sub splash_back() {
        ubyte scrc_index
        ubyte scrr_index
        for scrc_index in 1 to (screen_width - 2) {
            for scrr_index in 1 to (screen_height - 2) {
                if scrc_index <= 8 or scrc_index >= 31 {
                    ;txt.setchr(scrc_index,scrr_index,'#')
                    txt.setchr(scrc_index,scrr_index,$7f)
                    txt.setclr(scrc_index,scrr_index,cbm.COLOR_GREY)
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
            3 -> return game.EVENT_CONFIG
            'N', 'n', 13 -> return game.EVENT_NEW_GAME
            'A', 'a', 8 -> return game.EVENT_LEFT
            'D', 'd', 21 -> return game.EVENT_RIGHT
            'S', 's', 10 -> return game.EVENT_DOWN
            'W', 'w', 11 -> return game.EVENT_UP
            'F', 'f' -> return game.EVENT_FLAG
            'C', 'c' -> return game.EVENT_HELP
            ' ' -> return game.EVENT_UNCOVER
;            0 -> return game.EVENT_NONE
;            else -> {
;                txt.spc()
;                txt.print_ub(key)
;            }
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
        ;c64.MVOL = 0
    }

    sub sound_start() {

    }

    sub sound_clear() {
        ;c64.MVOL = 5
        ;c64.AD1 = %00100010
        ;c64.SR1 = %00000000
        ;c64.FREQ1 = 15600
        ;c64.CR1 = %10000000
        ;c64.CR1 = %10000001
        sys.wait(10)
        sound_mute()
    }

    sub sound_flag() {
        ;c64.MVOL = 8
        ;c64.AD1 = %01010111
        ;c64.SR1 = %00000000
        ;c64.FREQ1 = 5500
        ;c64.CR1 = %00010000
        ;c64.CR1 = %00010001
        sys.wait(10)
        sound_mute()
    }

    sub sound_small_bomb() {
        ;c64.MVOL = 10
        ;c64.AD1 = %01100110
        ;c64.SR1 = %00000000
        ;c64.FREQ1 = 1600
        ;c64.CR1 = %10000000
        ;c64.CR1 = %10000001
        sys.wait(math.randrange(4))
    }

    sub sound_large_bomb() {
        ;c64.MVOL = 15
        ;c64.AD1 = %01101010
        ;c64.SR1 = %00000000
        ;c64.FREQ1 = 2600
        ;c64.CR1 = %10000000
        ;c64.CR1 = %10000001
        sys.wait(70)
    }

    sub sound_won() {
        const ubyte waveform = %0001       ; triangle
        ;c64.AD1 = %00011010
        ;c64.SR1 = %00000000
        ;c64.AD2 = %00011010
        ;c64.SR2 = %00000000
        ;c64.MVOL = 15
        uword note
        for note in notes {
            ubyte note1 = lsb(note)
            ubyte note2 = msb(note)
            ;c64.FREQ1 = music_freq_table[note1]    ; set lo+hi freq of voice 1
            ;c64.FREQ2 = music_freq_table[note2]    ; set lo+hi freq of voice 2

            ; retrigger voice 1 and 2 ADSR
            ;c64.CR1 = waveform <<4 | 0
            ;c64.CR2 = waveform <<4 | 0
            ;c64.CR1 = waveform <<4 | 1
            ;c64.CR2 = waveform <<4 | 1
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
    const ubyte board_upperleft = '+'
    const ubyte board_upperright = '+'
    const ubyte board_lowerleft = '+'
    const ubyte board_lowerright = '+'
    const ubyte board_upperline = '-'
    const ubyte board_lowerline = '-'
    ;const ubyte board_leftline = ']'
    ;const ubyte board_rightline = '['
    const ubyte board_leftline = '!'
    const ubyte board_rightline = '!'
    const ubyte board_tile_covered = $7f
    const ubyte board_tile_revcovered = $7f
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
    ubyte cursor_char = sc:'x'
    ubyte difficulty
    uword uncovered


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
        yesno.column = (platform.grid_mode[game.difficulty] / 2) + 1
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
        draw_menu()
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
            txt.print("instructions")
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
            platform.prngcnt++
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

    ; ;c64 colors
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

    asmsub CHROUT(ubyte character @ A) {
        ; ---- print the character where the cursor is, through the monitor's output hook
        ;      (so an 80 column card or a printer gets it too).  A new line is 13 or 10.
        ;      Four of the Commodores' codes do here what they do there, for the text
        ;      routines the machines share: 147 clears the screen, 19 puts the cursor at
        ;      the top left, 18 and 146 turn inverse text on and off.  Inverse text has no
        ;      lower case: such a letter is shown as its capital.
        ;      A, X and Y are kept.
        %asm {{
            pha
            cmp  #$61       ; 'a'
            bcc  _done      ; below 'a'
            cmp  #$7b       ; past 'z'
            bcs  _done      ; above 'z'
            and  #$df       ; clear bit 5 ($20) to make uppercase
_done       cmp  #10
            beq  _newline
            cmp  #147
            beq  _clear
            cmp  #19
            beq  _home
            cmp  #18
            beq  _inverse
            cmp  #146
            beq  _normal
            ora  #$80
            cmp  #$e0
            bcc  _out
            bit  appleii.INVFLG
            bmi  _out
            and  #$df           ; inverse (and flashing) text has no lower case: the capital
_out        jsr  appleii.COUT
            pla
            rts
_newline    lda  #$8d
            bne  _out
_clear      tya
            pha
            jsr  appleii.HOME
            pla
            tay
            pla
            rts
_home       lda  #0
            sta  appleii.CH
            jsr  appleii.TABV
            pla
            rts
_inverse    lda  #appleii.REVERSE_TEXT
            .byte  $2c          ; (BIT: the next instruction is passed by)
_normal     lda  #appleii.NORMAL_TEXT
            sta  appleii.INVFLG
            pla
            rts
        }}
    }

}
