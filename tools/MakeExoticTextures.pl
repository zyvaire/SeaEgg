# Draws the palettes of the exotic creatures and their eggs into Models/Exotics/Textures. Run from the repository root:
#   perl tools/MakeExoticTextures.pl
# Every palette has 4 by 4 flat colours, number 0 bottom left, in the layout of the supplied model it is for:
# Tidecrown.png for the dragon, StingEgg.glb for its egg and PrismEgg.glb for Lunara's.
use strict; use warnings; use Compress::Zlib;
my $out="Models/Exotics/Textures"; mkdir "Models/Exotics"; mkdir $out;
sub palette { my($name,@c)=@_; die "$name has ".@c unless @c==16;
	my @p=map{my $c=$_;pack("C3",map{hex substr($c,$_,2)}0,2,4)}@c; my $raw="";
	for my $y(0..127){ $raw.="\0"; for my $x(0..127){ $raw.=$p[int($x/32)+(3-int($y/32))*4] } }
	my $chunk=sub{ my($t,$d)=@_; pack("N",length $d).$t.$d.pack("N",crc32($t.$d)) };
	open my $f,">:raw","$out/$name.png" or die; print $f "\x89PNG\r\n\x1a\n".$chunk->("IHDR",pack("NNC5",128,128,8,2,0,0,0)).$chunk->("IDAT",compress($raw,9)).$chunk->("IEND",""); print "$name\n" }
# Body dark to light, belly | eye, fangs, highlight | antlers | fins dark to light, mouth
palette("TidecrownSilver", qw(26313f 47586c 7d91a8 b4c6d8 e2edf7 0b1220 ffffee f4f9ff 5d6f86 a9bdd2 eef6ff 5b7f9e 9cc4de cfe9f8 f6fdff 862543));
palette("TidecrownGolden", qw(5a2c04 9c5207 d98612 ffb52a ffe07a 1c0d02 fffff2 fff3c4 a9b4c4 e8eef8 ffffff 9a3c06 e0681a ffa23c ffe0a0 862543));
palette("TidecrownDiamond",qw(1b6f9e 37a5d6 74d3f5 b0ecff e8fbff 06263a ffffff ffffff 7fa8d8 c8dcff ffffff 3f8fd0 7cc4ff bfe6ff f4fcff 5a6fb8));
palette("TidecrownRainbow",qw(6a22e0 2b6bff 16c4ea 2fe07c ffe64a 140a2c ffffff ffffff ffb21e ffe04a fff6b0 ff7a26 ff4766 ff62cc ffc2ee 862543));
palette("TidecrownAbyssal",qw(0b0418 1f0b3e 3c1474 6a24c4 ff4fd8 020006 f4e6ff c79bff 5c0f7c d23cff ffc0ff 2a0b66 7a2cff b66bff f0c8ff ff2f9c));
palette("TidecrownEgg",    qw(103f9e 1b8fe0 061737 6ff2ff 0a1f4c 04122e ffffff 21efdd 102965 ffad1e ffb21e 1379d7 ffc437 ffe98c 0b2452 52bcff));
palette("LunaraEgg",       qw(5b34c8 cdb4ff 1b1246 fff4e2 352075 130c26 ffffff eb62fb 4c2ba4 ffd98a 1de4f5 1077ae ffe9b8 fff6dc 21134c d8a4ff));
