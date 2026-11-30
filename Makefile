#
# Simple Makefile for a Prog8 program.
#

# Cross-platform commands
ifeq ($(OS),Windows_NT)
    CLEAN = del /Q build\*
    CP = copy
    RM = del /Q
    MD = mkdir
    SEP = \\
else
    CLEAN = rm -f build/*
    CP = cp -p
    RM = rm -f
    MD = mkdir -p
    SEP = /
endif

# disk image settings
DISKTYPE=d64
DISKNAME=6502fb
DISK=build/$(DISKNAME).$(DISKTYPE)

# Emulator settings
EMU_CMD=x64sc
EMU_BASE=-default -keymap 1 -model ntsc
EMU_DISK08=-8 $(DISK) -drive8type 1542
#EMU_DISK10=-fs10 build -device10 1 -iecdevice10 -virtualdev10
EMU_DISK10=
EMU_CART=
EMU_DISK=$(EMU_DISK08) $(EMU_DISK10)
EMU_DOS=
EMU_KERNAL=
EMU_REUSIZE=512
EMU_REU=-reu -reusize $(EMU_REUSIZE)
EMU=$(EMU_CMD) $(EMU_BASE) $(EMU_KERNAL) $(EMU_DISK) $(EMU_DOS) $(EMU_REU)

PCC=p8c
PCCARGS=-asmlist
PCCARGSBASE=-asmlist -out build
PCCARGSDIRS=-srcdirs src:input$(SEP)src
PCCARGSC64=$(PCCARGSBASE) -target c64
PCCARGSX16=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)cx16:input$(SEP)src$(SEP)cx16 -target cx16
PCCARGSP32=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)pet32:input$(SEP)src$(SEP)pet32 -target pet32
PCCARGS128=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)c128:input$(SEP)src$(SEP)c128 -target c128
PCCARGSVIC=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)vic20:input$(SEP)src$(SEP)vic20 -target config$(SEP)vic20plus8.properties
PCCARGS264=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)plus4:input$(SEP)src$(SEP)plus4 -target config$(SEP)plus4.properties
PCCARGSM65=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)mega65:input$(SEP)src$(SEP)mega65 -target config$(SEP)mega65.properties
PCCARGSF256=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)f256:input$(SEP)src$(SEP)f256 -target config$(SEP)f256.properties
PCCARGSGTC=-meminfo -asmlist $(PCCARGSDIRS):src$(SEP)gametank:input$(SEP)src$(SEP)gametank -varsgolden -target gametank
PCCARGSCOCO=$(PCCARGSDIRS):src$(SEP)coco:input$(SEP)src$(SEP)coco -target coco2 --address 0x2500
PCCARGSTRS80=$(PCCARGSDIRS):src$(SEP)trs80:input$(SEP)src$(SEP)trs80 -target trs80
PCCARGSTRS80M4=$(PCCARGSDIRS):src$(SEP)trs80m4:input$(SEP)src$(SEP)trs80m4 -target trs80m4
PCCARGSAII=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)appleii:input$(SEP)src$(SEP)appleii -target appleii -cpu 6502
PCCARGSA800=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)atari:input$(SEP)src$(SEP)atari -target atari
PCCARGSAST=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)atarist:input$(SEP)src$(SEP)atarist -target atarist
PCCARGSDOS=$(PCCARGSBASE) -srcdirs src:src/dos:input/src:input/src/dos -target dos
PCCARGSMAC=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)macplus:input$(SEP)src$(SEP)macplus -target macplus
PCCARGSA500=$(PCCARGSBASE) $(PCCARGSDIRS):src$(SEP)amiga500:input$(SEP)src$(SEP)amiga500 -target amiga500

PROGS	= build/6502fb-c64.prg build/6502fb-cx16.prg build/6502fb-pet32.prg build/6502fb-c128.prg build/6502fb-vic20.prg build/6502fb-plus4.prg build/6502fb-mega65.prg
PROGS_EXTRA = build/6502fb-f256.pgz build/z80fb-trs80.cmd build/z80fb-trs80m4.cmd build/6502fb-gametank.gtr build/6502fb-appleii.bin build/6502fb-coco.bin build/6502fb-atari.xex build/6502fb-atarist.tos build/6502fb-dos.com build/6502fb-macplus.bin build/6502fb-amiga500.bin

SRCS	= src/main.p8

all: build $(PROGS)

extra: build all $(PROGS_EXTRA)

build:
	$(MD) build

build/6502fb-c64.prg: $(SRCS) src/c64/platform.p8
	dirs=$$(p8lib srcdirs -target c64 --own) || exit 1; \
	$(PCC) -srcdirs "$$dirs" -target c64 $(PCCARGS) -o $@ $<

build/6502fb-cx16.prg: $(SRCS) src/cx16/platform.p8
	$(PCC) $(PCCARGSX16) -o $@ $<

build/6502fb-pet32.prg: $(SRCS) src/pet32/platform.p8
	$(PCC) $(PCCARGSP32) -o $@ $<

build/6502fb-c128.prg: $(SRCS) src/c128/platform.p8
	$(PCC) $(PCCARGS128) -o $@ $<

build/6502fb-vic20.prg: $(SRCS) src/vic20/platform.p8
	$(PCC) $(PCCARGSVIC) -o $@ $<

build/6502fb-plus4.prg: $(SRCS) src/plus4/platform.p8
	$(PCC) $(PCCARGS264) -o $@ $<

build/6502fb-mega65.prg: $(SRCS) src/mega65/platform.p8
	$(PCC) $(PCCARGSM65) -o $@ $<

build/cartloadm65.bin: src/cartloadm65.asm build/6502fb-mega65.prg
	64tass --nostart --list=build/cartloadm65.list --output $@ $<
	truncate -s 16k $@
	cartconv -t normal -i $@ -o build/m65cart.crt

build/6502fb-f256.pgz: src/main.p8 src/f256/platform.p8
	$(PCC) $(PCCARGSF256) -o $@ $<

build/6502fb-gametank.gtr: src/main_rom.p8 src/main.p8 src/gametank/platform.p8
	$(PCC) $(PCCARGSGTC) -o $@ $<

build/z80fb-trs80.cmd: $(SRCS) src/trs80/platform.p8
	$(PCC) $(PCCARGSTRS80) -o $@ $<

build/z80fb-trs80-p8c.cmd: $(SRCS) src/trs80/platform.p8
	p8c -srcdirs src:input/src:src/trs80:input/src/trs80 -target trs80 -o build/z80fb-trs80-p8c.cmd src/main.p8

build/z80fb-trs80m4.cmd: $(SRCS) src/trs80m4/platform.p8
	$(PCC) $(PCCARGSTRS80M4) -o $@ $<

build/z80fb-trs80m4-p8c.cmd: $(SRCS) src/trs80m4/platform.p8
	p8c -srcdirs src:input/src:src/trs80m4:input/src/trs80m4 -target trs80m4 -o build/z80fb-trs80m4-p8c.cmd src/main.p8

build/6502fb-coco.bin: $(SRCS) src/coco/platform.p8
	$(PCC) $(PCCARGSCOCO) -o $@ $<

build/6502fb-appleii.bin: $(SRCS) src/appleii/platform.p8
	$(PCC) $(PCCARGSAII) -o $@ $<

build/6502fb-atari.xex: $(SRCS) src/atari/platform.p8
	$(PCC) $(PCCARGSA800) -o $@ $<

build/6502fb-atarist.tos: $(SRCS) src/atarist/platform.p8
	$(PCC) $(PCCARGSAST) -o $@ $<

build/6502fb-macplus.bin: $(SRCS) src/macplus/platform.p8
	$(PCC) $(PCCARGSMAC) -o $@ $<

build/6502fb-amiga500.bin: $(SRCS) src/amiga500/platform.p8
	$(PCC) $(PCCARGSA500) -o $@ $<

build/6502fb-dos.com: $(SRCS) src/dos/platform.p8
	$(PCC) $(PCCARGSDOS) -o $@ $<

build/cartload64.bin: src/cartload64.p8 build/6502fb-c64.prg
	$(PCC) $(PCCARGSC64) -varshigh 1 $<
	truncate -s 16k $@

build/6502fb-c64.crt: build/cartload64.bin
	cartconv -t normal -i $< -o $@

build/cartload128.bin: src/cartload128.p8 build/6502fb-c128.prg
	$(PCC) $(PCCARGS128) -varsgolden $<
	truncate -s 16k $@

build/6502fb-c128.crt: build/cartload128.bin
	cartconv -t c128 -l 0x8000 -i $< -o $@

clean:
	$(RM) build$(SEP)*

disk:
	c1541 -format $(DISKNAME),52 $(DISKTYPE) $(DISK)
	c1541 -attach $(DISK) -write build/6502fb-c64.prg 6502fb-c64,p

emu-c64:	build/6502fb-c64.prg
	$(EMU) -autostartprgmode 1 build/6502fb-c64.prg

emu-c64-cart:	build/6502fb-c64.crt
	$(EMU) $<

emu-cx16:	build/6502fb-cx16.prg
	x16emu -scale 2 -run -prg build/6502fb-cx16.prg

emu-pet32:	build/6502fb-pet32.prg
	xpet -model 4032 -autostartprgmode 1 build/6502fb-pet32.prg

emu-c128:	build/6502fb-c128.prg
	x128 -autostartprgmode 1 build/6502fb-c128.prg

emu-c128-cart:	build/6502fb-c128.crt
	x128 $<

emu-vic20:	build/6502fb-vic20.prg
	xvic -model vic20ntsc -memory 8k -autostartprgmode 1 build/6502fb-vic20.prg

emu-plus4:	build/6502fb-plus4.prg
	xplus4 -default -model plus4ntsc -autostartprgmode 1 build/6502fb-plus4.prg

emu-mega65:	build/6502fb-mega65.prg
	xmega65 -model 5 -besure -videostd 1 -prgmode 65 -prg build/6502fb-mega65.prg

emu-mega65-cart:	build/cartloadm65.bin
	xmega65 -model 5 -besure -videostd 1 -prgmode 65 -cart $<

emu-f256:	build/6502fb-f256.pgz
	env MTOOLSRC=../f256/mtools.rc mcopy -n -o build/6502fb-f256.pgz p:6502fb.pgz
	(cd ../f256 && ./f256 f256k -sound none -window -resolution 1440x900 -harddisk ./sdcard.img)

emu-gametank:	build/6502fb-gametank.gtr
	GameTankEmulator $<

emu-trs80:	build/z80fb-trs80.cmd
	~/Applications/trs80gp.app/Contents/MacOS/trs80gp -m3 -ld $<

emu-trs80m4:	build/z80fb-trs80m4.cmd
	~/Applications/trs80gp.app/Contents/MacOS/trs80gp -m4 -ld $<

emu-coco:	build/6502fb-coco.bin
	decb dskini build/C.DSK
	decb copy build/6502fb-coco.bin build/C.DSK,COCOFB.BIN -2
	xroar -machine coco3 -ram 32 -load-fd0 build/C.DSK

emu-appleii:	build/6502fb-appleii.bin
	bobbin --delay-until INPUT --load $< --load-at 1ffc --jump-to 2000

push-to-c64u:	build/6502fb-c64.prg
	c64u runners run-prg-upload build/6502fb-c64.prg

flash-gametank:	build/6502fb-gametank.gtr
	echo Run this: gtld load $<

#
# end-of-file
#
