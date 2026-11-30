%import input
%import input_keyboard
%import input_platform
%import strings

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

    ubyte screen_width = 80
    ubyte screen_height = 25
    const ubyte title_width = 80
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
    pointer[25] bomb_array = [row0, row1, row2, row3, row4, row5, row6, row7, row8, row9, row10,
                            row11, row12, row13, row14, row15, row16, row17, row18, row19,
                            row20, row21, row22, row23, row24]
    ubyte max_difficulty = 5
    ubyte[5] grid_width = [20,24,32,46,54]
    ubyte[5] grid_height =[8,10,14,16,19]
    ubyte[5] grid_density = [11,10,8,8,7] ;lower number means more bombs
    ubyte[7] grid_mode = [80,80,80,80,80,80,80] ;screen mode for this difficulty level
    ubyte restore_width = 0                     ; video mode to restore to on exit
    ubyte restore_height = 0                    ; video mode to restore to on exit
    ubyte restore_bdcolor = 0                   ; save border color
    ubyte restore_bgcolor = 0                   ; save background color
    ubyte restore_color = 0                     ; save text color color
    bool sound_on
    ;temporary labels for controls
    str[6] input_direction = ["wasd","up/dn/lt/rt","up/dn/lt/rt","up/dn/ly/ry","up/dn/lt/rt","up/dn/lt/rt"]
    str[6] input_flag = ["f","fire+dn","fire+dn","a","a","a"]
    str[6] input_uncover = ["u","fire+up","fire+up","b","b","b"]
    str[6] input_new = ["n","fire+rt","fire+rt","x","x","x"]
    str[6] input_help = ["c","c","c","c","c","c"]
    str[6] input_start = ["enter","fire/a","fire/a","fire/a","fire/a","fire/a"]
    str game_title = "   mac fart b*mbs!  "

    sub cleanup() {

    }

    sub set_screen_mode(ubyte mode) {

    }

    sub get_screen_mode() -> ubyte, ubyte, ubyte {
    return 0,0,0
    }


   sub init() {
    ubyte menu_offset = platform.screen_width / 2 - 10
    @($401c) = 128  ; cursor off
;    @($4023) = 'X'  ; set cursor to X
;    @($401c) = 0    ; cursor on
;    @($4020) = 10
;    @($4021) = 10
   }

    long last_ticks
    sub blink_timer() -> bool {
        long temp = macos.ticks() - last_ticks
        if temp > 20 {
            last_ticks = macos.ticks()
            return true
        }
        return false
    }

    sub seed() {
        math.rndseed_rom(sys.entropy(), sys.entropy())
    }

    sub splash_back() {
        ubyte scrc_index
        ubyte scrr_index
        platform.seed()
        const ubyte left_start = 1
        const ubyte right_start = 71
        const ubyte splash_len = 9
        const ubyte SPLASH_CHAR = '#' ; 134
        ubyte[splash_len] backsplash = [ SPLASH_CHAR ] * splash_len
        backsplash[splash_len-1] = 0
        for scrr_index in 1 to (screen_height - 2) {
            txt.plot(left_start, scrr_index)
            txt.print(backsplash)
            txt.plot(right_start, scrr_index)
            txt.print(backsplash)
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
            'n', 10 -> return game.EVENT_NEW_GAME
            'a', 157 -> return game.EVENT_LEFT
            'd', 29 -> return game.EVENT_RIGHT
            's', 17 -> return game.EVENT_DOWN
            'w', 145 -> return game.EVENT_UP
            'f' -> return game.EVENT_FLAG
            'c' -> return game.EVENT_HELP
            ' ' -> return game.EVENT_UNCOVER
            0 -> return game.EVENT_NONE
            else -> {
                txt.spc()
                txt.print_ub(key)
            }
        }
        return game.EVENT_NONE
    }

    sub sound_init() {
        sound_on = true
    }

    sub sound_toggle() {
        if sound_on
            sound_on = false
        else
            sound_on = true
    }

    sub sound_mute() {
        @(59467)=0
    }

    sub sound_clear() {
        @(59467)=16
        @(59466)=85
        @(59664)=177
        sys.wait(3)
        sound_mute()
    }

    sub sound_flag() {
        @(59467)=16
        @(59466)=15
        @(59664)=177
        sys.wait(1)
        sound_mute()
    }

    sub sound_small_bomb() {
        @(59467)=16
        @(59466)=85
        @(59664)=100
        sys.wait(1)
        sound_mute()
    }

    sub sound_large_bomb() {

    }

    sub sound_won() {
        ubyte[] notes_array = [16,85,177,3,16,15,177,3,16,85,120,1,0,0,0,3,16,85,140,6,0,0,0,3,16,85,100,10,
                               16,85,177,3,16,15,177,3,16,85,120,1,0,0,0,3,16,85,140,6,0,0,0,3,16,85,100,10,
                               16,85,177,3,16,15,177,3,16,85,120,1,0,0,0,3,16,85,140,3,16,85,100,3]
        ubyte note
        for note in 0 to ((sizeof(notes_array)) - 1) step 4 {
            @(59467)=notes_array[note]
            @(59466)=notes_array[note+1]
            @(59664)=notes_array[note+2]
            sys.wait(notes_array[note+3])
        }
    }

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
    const ubyte board_upperline = 209
    const ubyte board_lowerline = 209
    const ubyte board_leftline = '|'
    const ubyte board_rightline = '|'
    ;const ubyte board_tile_covered = $82
    const ubyte board_tile_covered = 'o'
    const ubyte board_tile_revcovered = board_tile_covered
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
    ubyte cursor_char = 'X'
    ubyte difficulty
    uword uncovered


    ;
    ; This overrides (monkey-patches) the one in main.p8
    ;
    sub askyesno() -> ubyte {
        bool done = false
        str yes = "yes"
        str no = "no "
        pointer[2] yesnotext = [no, yes] ; match boolean to index (0=false, 1=true)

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
        ubyte menu_offset_add = ((platform.screen_width - (strings.length(platform.input_help[platform.active_input]) + 17)) / 2) - menu_offset
        str blank="                   "
        txt.plot(menu_offset+menu_offset_add,line_start)
        txt.print(blank)
        txt.plot(menu_offset+menu_offset_add,line_start + 1)
        txt.print(blank)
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
            txt.print("  mac fart b*mbs! ")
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
            txt.plot(menu_offset+menu_offset_add,13)
            txt.color(board_tile_flagcolor)
            txt.print(platform.input_start[platform.active_input])
            txt.color(board_fgcolor)
            txt.print(" to ")
            txt.color(board_tile_flagcolor)
            txt.print("start")
            txt.color(board_fgcolor)

            menu_offset_add = ((platform.screen_width - (strings.length(platform.input_help[platform.active_input]) + 17)) / 2) - menu_offset
            txt.plot(menu_offset+menu_offset_add,14)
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
        pointer[7] leveltext = [level1, level2, level3, level4, level5, level6, level7]
        str gamepad1 = "keyboard"
        str gamepad2 = "bongos"
        pointer[2] gamepadtext = [gamepad1, gamepad2]

        ; set to maximum possible controllers. (8 for now)
;        uword[8] @nosplit gamepadtext
;        ubyte i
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
        ^^Selector levels = memory("levels", sizeof(Selector), 1)
        levels.index = last_level
        levels.num = platform.max_difficulty
        levels.column = 33
        levels.row = 9
        levels.width = 8
        levels.active = true
        levels.choices = &leveltext

        ^^Selector gamepads = memory("gamepads", sizeof(Selector), 1)
        gamepads.index = last_gamepad
        gamepads.num = 2
        gamepads.column = 30
        gamepads.row = 11
        gamepads.width = 21
        gamepads.active = false
        gamepads.choices = &gamepadtext

        ^^Selector temp

        ; "contains non constant elements"
;        uword[] selector_array = [levels, gamepads]
        ; this ends up in ram.
        pointer[2] selector_array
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
;        tmp_device = input.getdev(gamepads.index)
;        if (tmp_device.buttons < 2) {
;            platform.fire_overload = true
;        } else {
;            platform.fire_overload = false
;        }
        platform.fire_overload = false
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

    ;
    ; this is currently used by the leave / new game Y/N code.
    ;
    sub GETIN2() -> ubyte {
        if macos.keypressed() {
            ;ubyte temp = macos.chrin()
            return macos.chrin()
        }
;        if temp != last_inkey {
;            last_inkey = temp
;            return temp
;        }
        return $00
    }

    ; workaround
    sub STOP2() -> bool {
        return false
    }
}

txt {
%option merge
    sub print(str text) {
        ^^ubyte p = text
        while @(p) != 0 {
            macos.chrout(strings.upperchar_iso(@(p)))
            p++
        }
    }
}
