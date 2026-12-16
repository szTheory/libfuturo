# Twentysixhundo original input fixture

`fixture.h` builds one deterministic 8 KiB F8 image in memory. Its guest is a
small original color demo: P0 Right changes the TIA background color and P0
Fire enables a tone. The guest sets up a steady audio channel, writes one
WSYNC per scanline, and emits three complete VSYNC-high line starts before
each falling boundary. There are exactly 262 lines and 228 color clocks per
line in each steady-state guest interval.

The image starts in F8 bank 1 and boots only through the standard reset vector;
the fixture does not write a bank-switch hotspot. The only cartridge identity
is the named F8 8 KiB board selected by the explicit player configuration.

The image is generated from byte values authored in this file. It contains no
third-party assembly, graphics, commercial ROM, firmware or copied binary.
This provenance statement does not assign a repository-wide license.
