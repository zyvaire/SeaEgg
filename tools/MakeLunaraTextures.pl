# Draws the pictures of the Lunara showcase into Models/Lunara/Textures. Run from the repository root:
#   perl tools/MakeLunaraTextures.pl
# Palettes use the layout of LunaraAtlas.png: 8 by 4 flat colours of 32 px, number 0 bottom left.
use strict; use warnings; use Compress::Zlib; use POSIX qw(floor);
my $out="Models/Lunara/Textures"; mkdir $out;
sub png { my($name,$w,$h,$px)=@_; # $px->(x,y) gives r,g,b,a from 0 to 255
	my $raw=""; for my $y(0..$h-1){ $raw.="\0"; for my $x(0..$w-1){ $raw.=pack("C4",map{$_<0?0:$_>255?255:int($_+.5)}$px->($x,$y)) } }
	my $chunk=sub{ my($t,$d)=@_; pack("N",length $d).$t.$d.pack("N",crc32($t.$d)) };
	open my $f,">:raw","$out/$name.png" or die; print $f "\x89PNG\r\n\x1a\n".$chunk->("IHDR",pack("NNC5",$w,$h,8,6,0,0,0)).$chunk->("IDAT",compress($raw,9)).$chunk->("IEND",""); close $f; print "$name\n" }
my @base=qw(110d32 21134c 352075 4c2ba4 6336ce 854afa ac70ff d6b6ff 373d9d 575ddb 878bff b2c9ff 1077ae 1de4f5 97ffff edfeff fff4e2 e6d3ec b38160 e17914 ffb715 ffea70 130c26 8e1f54 ff6582 0e173c 10226d 209eff 6d18a1 eb62fb ffd8ff ffffff);
sub rgb { map{hex substr($_[0],$_,2)}(0,2,4) }
sub cells { my($name,$cell)=@_; my @c=map{[$cell->($_)]}0..31; png($name,256,128,sub{ my($x,$y)=@_; @{$c[floor($x/32)+(3-floor($y/32))*8]} }) }
sub palette { my($name,$armour,$trim,$gems)=@_; my @p=@base; @p[0..11]=@$armour; @p[18..21]=@$trim if $trim; @p[28..31]=@$gems; cells($name,sub{(rgb($p[$_[0]]),255)}) }
palette("Silver",[qw(1a212b 2b3644 485668 6d7d91 95a6b9 bccad8 dce6ef f8fcff 8094ac a7bace ccdbe8 f0f7ff)],undef,[qw(8fa8c4 c8def5 f3faff ffffff)]);
palette("Golden",[qw(3d1a03 642e05 934a07 c06d0b e68f12 ffb021 ffce4d ffea9d c9761a efa02b ffc957 fff1b8)],[qw(b99a6e efe0c0 fff6dc ffffff)],[qw(c9760a ffb61e fff0b0 ffffff)]);
palette("Diamond",[qw(0c2f4c 14507a 1f7cab 35a6d8 62ccf2 95e4fc c4f5ff effdff 46abdc 80d6f5 b4f0ff ebfdff)],[qw(8aa4bc bcd8ea e4f5ff ffffff)],[qw(4fc4f2 a4ecff eafcff ffffff)]);
palette("Abyssal",[qw(0a0620 170c40 281268 431da6 5e2be0 8147fb aa68ff e2b4ff 332a9c 5148d6 7f86ff aecbff)],undef,[qw(7a18c0 f060ff ffc4ff ffffff)]);
# Rainbow: the plates are only light and shade over nothing, so the part's own colour, which moves, shows through.
my %shade=(0=>-.84,1=>-.72,2=>-.56,3=>-.36,4=>-.16,5=>0,6=>.28,7=>.6,8=>-.42,9=>-.14,10=>.2,11=>.5,28=>-.35,29=>0,30=>.55);
cells("Rainbow",sub{ my $n=shift; return (rgb($base[$n]),255) unless exists $shade{$n}; my $s=$shade{$n}; my $c=$s>0?255:12; ($c,$c,$s>0?255:40,255*abs $s) });
my %glow=(5=>.08,6=>.28,7=>.6,10=>.28,11=>.6,13=>.3,14=>.7,15=>.6,29=>1,30=>1);
cells("Glow",sub{ my $g=255*($glow{$_[0]}//0); ($g,$g,$g,255) });
my %plate=map{$_=>1}(0..11,18..21);
cells("Metal",sub{ my $g=$plate{$_[0]}?120:0; ($g,$g,$g,255) });
cells("Polish",sub{ my $n=shift; my $g=$plate{$n}?70:($n>=12&&$n<=15)?50:150; ($g,$g,$g,255) }); # roughness
# The aura: white, with the shape in the alpha. Currents run left to right.
my $TAU=8*atan2(1,1);
sub smooth { my($a,$b,$x)=@_; my $t=($x-$a)/($b-$a); $t=$t<0?0:$t>1?1:$t; $t*$t*(3-2*$t) }
sub shape { my($name,$w,$h,$alpha)=@_; png($name,$w,$h,sub{ (255,255,255,255*$alpha->(($_[0]+.5)/$w,($_[1]+.5)/$h)) }) }
sub polar { my($x,$y)=@_; (2*sqrt(($x-.5)**2+($y-.5)**2),atan2($y-.5,$x-.5)) }
shape("Flow",256,128,sub{ my($x,$y)=@_; my $c=abs($y-.5)*2; my $s=.3*(1-$c)**2; # braided filaments, no seam
	for my $i(1..4){ my $m=.5+.29*sin($TAU*($x*($i%2?1:2)+$i/4)); $s+=(.5+.5*sin($TAU*($x*$i+$i*.21)))*exp(-(($y-$m)/(.02+.012*$i))**2) } $s*smooth(1,.7,$c) });
shape("Soft",64,64,sub{ my(undef,$y)=@_; exp(-(($y-.5)/.17)**2)*smooth(.5,.36,abs($y-.5)) });
shape("Star",128,128,sub{ my($x,$y)=map{abs($_-.5)*2}@_; 1.2*(exp(-$x*30)*(1-$y)**2+exp(-$y*30)*(1-$x)**2)+exp(-($x*$x+$y*$y)*70) });
shape("Bubble",128,128,sub{ my($x,$y)=@_; my($r)=polar($x,$y); .85*exp(-(($r-.84)/.06)**2)+.1*smooth(.86,.7,$r)+exp(-((($x-.33)/.06)**2+(($y-.31)/.06)**2)) });
shape("Ripple",512,512,sub{ my($r,$a)=polar(@_); my $w=.012*sin($a*7); exp(-(($r-.9+$w)/.018)**2)+.4*exp(-(($r-.74-$w)/.01)**2)+.22*smooth(.45,.9,$r)*smooth(.95,.9,$r) });
# A galaxy: two broad arms, finer dust lanes, scattered suns and a dark eye.
srand(11); my @suns=map{ my $a=rand($TAU); my $r=.18+.7*sqrt rand; [.5+.5*$r*cos $a,.5+.5*$r*sin $a,.0022+.0035*rand()**2,.5+.5*rand] }1..170;
my @sky=(0)x(512*512); for my $s(@suns){ my($cx,$cy,$z,$b)=@$s; for my $y(int(($cy-.02)*512)..int(($cy+.02)*512)){ for my $x(int(($cx-.02)*512)..int(($cx+.02)*512)){ next if $x<0||$y<0||$x>511||$y>511; $sky[$y*512+$x]+=$b*exp(-((($x+.5)/512-$cx)**2+(($y+.5)/512-$cy)**2)/$z**2) } } }
shape("Vortex",512,512,sub{ my($x,$y)=@_; my($r,$a)=polar($x,$y); my $t=$a+5.2*log($r+.12);
	my $arm=(.5+.5*cos(2*$t))**3; my $dust=.6+.4*cos(6*$t+9*$r); my $fine=(.5+.5*cos(11*$t-14*$r))**6;
	(($arm*$dust+.22*$fine)*smooth(.12,.34,$r)+.9*$sky[int($y*512)*512+int($x*512)])*smooth(1,.55,$r) });
