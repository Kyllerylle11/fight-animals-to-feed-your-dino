--!strict
-- Bygger skovens dyr (Rabbit, Squirrel, Fox, Wolf, Bear) af Parts i ServerStorage.Animals.<Navn>. Køres ÉN gang i Studio.
-- Lavet af til_parts_dyr.py (skov_dyr.py med 3D-skillen stud-voxel-figurer) – ret ikke tallene i hånden.
-- Samme opbygning som dinoernes skabelon: én Model pr. led med en usynlig "Joint"-del i omdrejningspunktet + "Root".
-- Leddenes ramme: X = frem (hovedet), Y = op, Z = bredde. Hver blok har én stud pr. voxel: MaterialVariant "Studs_<vox>"
-- (kopi af "Studs" med StudsPerTile = voxelstørrelsen). Findes et dyr allerede, springes det over (intet slettes).
local ServerStorage = game:GetService("ServerStorage")
local MaterialService = game:GetService("MaterialService")
local base = MaterialService:FindFirstChild("Studs") :: MaterialVariant
assert(base, "MaterialVariant 'Studs' mangler")

-- b = tekst med 7 tegn pr. blok: x0, y0, z0, x1, y1, z1, farve (voxel-indeks; tegn = 35 + tal).
-- Studs = (indeks + off) * vox. Fødderne står på y = 0, og dyrets midte er x = 0.
local ANIMALS: { [string]: any } = {
	Rabbit = { vox = 0.1, off = Vector3.new(-16.0, 0, -8), pal = { "#9b7650", "#6e4f32", "#efe4cc", "#b08a60", "#e39a9a", "#d96f7a", "#5a1620", "#fff6e0", "#c8402a", "#120a08", "#4a3220" }, joints = {
			{ name = "Krop", parent = nil, pivot = Vector3.new(-0.2, 0.9, 0.0), b = "'()8)-&'))8,*$')*8+-$'*(8+.$'+*8-,&'+,8,-$',)8--&('(5).&()'6-/$(-(7.)$(-))/-&(--7..$)&(5..&)''5-/&))&5-0$)-'2..%)-././$).(2/.%)/*-0,%*%)//-&*&',./&*'&/(0$*(&+)0&*-&,./%*-//.0$*.',//%*/(,0.%+$)./*&+$,./-&+%(//.&+(&.-0$+)%.,1$,&'-//$,,%--1$,-&/.0$,/(/0.',0*-1,'-&'/./&-.'///$.(&4)0&/%*4/,&/-.2./%//)20-%0%)2/-&0-&1.0$0.'2//%1-&2./%1-/2.0$2-'5./$2.(3/.'2/)40-'3.'4//$4.(5/.$5&)6.-&5'(6..$5('6-/$5.)6/-$6')7--&6((7.*$6(-7..$6)'7,/$6-*8.,&6-,7..$7)(8-)$7)-8-.$8))9,-&" },
			{ name = "Hals", parent = "Krop", pivot = Vector3.new(0.4, 1.1, 0.0), b = "2,*:/,'3+)8--$3,(8/)$3,-8/.$3-):0-'3/(40.'4*)60-$4+(80.$4.'8//$40)<1-'5,'8//$51*<2,'6*)81-&60(<1.$61)72-'62*93,$71(;2.$8+)92-&8,(9..&8.(;2.$82);3*$82,;3-$9+*:2,&9,):2-&9-(:..&92*<3,':,*;2,&:-);2-&;-*<2,&;.)<2-$;/(<1.$<.*=2,$</)=1-$" },
			{ name = "Hoved", parent = "Hals", pivot = Vector3.new(0.65, 1.3, 0.0), b = "6/*@0,'60*?1,'6:(9;)$6:-9;.$6;(9<)%6;-9<.%6<(8=)%6<-8=.%7.(=1.$71(>2*$71*?2,'71,>2.$72(:4.$75(:8)$75-:8.$76)98*$76,98.$78'8:*$78,8:/$7:'8;)$7:)8;*(7:,8;.(7:.8;/$7;'8<*%7;,8</%7<'8=)%7<.8=/%8-(:4.&8.'=2/$82':4/$84(:6*$84*>5,'84,:6.$86'98/$88'9:)$88)9:*(88,9:-(88-9:/$95*:6.$96):8*(96,:8-(:-(>.)$:-);4-&:-->..$:2(;4.,:4(>5.':5);6*$:5,;6-$;-)>4*$;-*?2,&;-,>..$;2(>3.-;3(>4..<2'>3/$=.(>4.*=/'>4/$>-)?.-&>.)?1-*>/(?1.&>1(?4)$>1)?2-&>1-?4.$>2)?4.$?.)@/*+?.*@0,*?.,@/-+?/)@0-&?0)@1-$?1*@2,$@/*A0,&@0*A1+)" },
			{ name = "Kaebe", parent = "Hoved", pivot = Vector3.new(0.8, 1.16, 0.0), b = ":-*?.,&:.*</,&:/*<0,$;-)>.*$;-,>.-$;.)</-$<.*=/,$>-)?.-&" },
			{ name = "Hale1", parent = "Krop", pivot = Vector3.new(-0.95, 1.0, 0.0), b = "%,**.,&%.*)/,&&+*(0,&&,)(/-&'+)(.*$'+,(.-$',((..&(+**.,$(,)*--$(-))/-&(/*)0,&)-)*.-%).**/,%*,*+-,$*-*+.,%" },
			{ name = "ForbenV", parent = "Krop", pivot = Vector3.new(0.32, 0.75, -0.27), b = "4((7*)&5&(7,)$5''7,)$5')7**&5*)6+*$6*)7+*&7'(8+)$" },
			{ name = "ForskinnebenV", parent = "ForbenV", pivot = Vector3.new(0.32, 0.42, -0.27), b = "4%(7&)$5$'7()$5%)6&*$6#(7$)&" },
			{ name = "ForpoteV", parent = "ForskinnebenV", pivot = Vector3.new(0.32, 0.14, -0.27), b = "5#'8$)&5$'7%)$" },
			{ name = "BagbenV", parent = "Krop", pivot = Vector3.new(-0.65, 0.85, -0.36), b = ")('0)(&))'0+($*'&/('$*''/))&*(&+))&*)&+-)$+&&.-'$+&',-(&+)(/*)&+*%.,*$+,%,-*$+-&,.'%+-'..($+-(,.)%,&'-.($,&(--)&,(%--($,,)--*',-&..)$-&'.-(&-,%.-*$.(&/))&.)&/-($.*(/-)$" },
			{ name = "BagskinnebenV", parent = "BagbenV", pivot = Vector3.new(-0.65, 0.42, -0.36), b = "+$'.&($+&&.('$+&'.((&,#&-$(&,$&-(($,$(-%)$,%(-()&,('-)(&" },
			{ name = "BagpoteV", parent = "BagskinnebenV", pivot = Vector3.new(-0.65, 0.14, -0.36), b = "+#&1$)&+$'.%($,$&-%)$,%'-&($-$(.%)&" },
			{ name = "ForbenH", parent = "Krop", pivot = Vector3.new(0.32, 0.75, 0.27), b = "4(-7*.&5&-7,.$5',7*-&5'.7,/$5*,6+/$6*,7+.&7'-8+.$" },
			{ name = "ForskinnebenH", parent = "ForbenH", pivot = Vector3.new(0.32, 0.42, 0.27), b = "4%-7&.$5$-7(/$5%,6&/$6#-7$.&" },
			{ name = "ForpoteH", parent = "ForskinnebenH", pivot = Vector3.new(0.32, 0.14, 0.27), b = "5#-8$/&5$-7%/$" },
			{ name = "BagbenH", parent = "Krop", pivot = Vector3.new(-0.65, 0.85, 0.36), b = ")(.0)/&)).0+/$*'-/)/&*'//(0$*(/+)0&*)-+-0$+&.,-/&+&/..0$+)-/*/&+*,.,1$+,,,-1$+--,./%,&---.&,&.-.0$,(0--1$,,,--0',--..0$-&..-/&-,,.-1$.(//)0&.)//-0$.*-/-0$" },
			{ name = "BagskinnebenH", parent = "BagbenH", pivot = Vector3.new(-0.65, 0.42, 0.36), b = "+$..&/$+&..(/&+&/.(0$,#.-)/&,#/-$0&,$--%0$,%--(/&,%/-(0$" },
			{ name = "BagpoteH", parent = "BagskinnebenH", pivot = Vector3.new(-0.65, 0.14, 0.36), b = "+#-1$0&+$..%/$,$--%0$,%.-&/$-$-.%.&" },
		} },
	Squirrel = { vox = 0.1, off = Vector3.new(-15.5, 0, -7), pal = { "#b4511f", "#7a3112", "#f0dcb0", "#cc6a2c", "#a0461a", "#3a2418", "#2a1a10", "#120a08", "#4a1e0a" }, joints = {
			{ name = "Krop", parent = nil, pivot = Vector3.new(0.15, 0.75, 0.0), b = "-')9)+&-((:),&-)'9*($-)(9+,(-),9*-$-+(9,)(-+)9-+%-++9,,(.&)8-+&.'(7,,&.('7)-&.*'9,-$.,'8--$.-(8.,'/&(7-,&/''2--$/(&3*.$/*&2+.$/+&1,.$/.)7/+'0%(1.,&0&'2.($0&,2.-$0'&2+.$0,&2-.$0.(7/,'1%)2.+&1+&8,.&2''7,-&2*&8,.&2-'7.-$3(&5).&3)&7*.$3,&5-.$7'(8-,$7('8--$8,(9-,$8-)9.+'9)(:+,&9+(:,)$9+):,+&9++:,,$9,):-+$:));*+&" },
			{ name = "Hals", parent = "Krop", pivot = Vector3.new(0.6, 0.9, 0.0), b = "5*):,+$5+(;,)&5++;,,&5,)<-+'6)(:,,&6+'8,-&6,(=-,$6-(<.,'7*'8,-&7,';.-$7.(8/,'8*':.-$8.(;/,$8/);0+$9/(;0,$:*(;/,&:.';/-$;*)</+&;+(<.)$;++<.,$;-'<.-$;.(<0)*;.+<0,*;/)<0+'<-(=.,$<.(=/)+<.)=/+$<.+=/,+" },
			{ name = "Hoved", parent = "Hals", pivot = Vector3.new(0.8, 1.05, 0.0), b = "8/(;0)$8/+;0,$9+(:1)$9+)<,+&9++:1,$9,';0-$90)>1,$:+';2($:+(;1,&:+,;2-$:1(>2,':2';4(%:2(;3)%:2+;3-%:3,;4-%;+(>.)$;++>.,$;,'@.($;,,@.-$;.(<1,*;0'<2($;0,<2-$<+)=1+$<.(?/,+</(>1,,<0'>1-$=+)>1+&=.'?/-$>+(?0,&>/'?0-$>0(?1,'?,(@/,&?/(@0,$@,(A-,&@-)A.+)@.)A/+$" },
			{ name = "Kaebe", parent = "Hoved", pivot = Vector3.new(0.95, 0.93, 0.0), b = ";+)<,+&;,)=.+$<+)=.+$=+(>,)$=+)@,+&=++>,,$>+(@,,&" },
			{ name = "Hale1", parent = "Krop", pivot = Vector3.new(-0.45, 0.75, 0.0), b = "%-(,.,%%.(,0,(&,(.-)%&,)..+(&,+..,%&-',/-(&/'+0-(&0(*1,('+()1,%','.--('0'*1-('1(*2)('1)(2+%'1+*2,((.&)/.((1))2,()*)/,+()+(.-+()++..,%)1)*2+%**(.-+(**++1,(*+'.--(*0(+1+%+))/,+(+*+..,%,()-/+(,)(.-+(,)+-.,%,*'.--(,-(-.+(,.(-/)%,.+-/,(-()/,+&-)+.-,(--(..)%.)(0*)$.)+0*,$.*(/-)$.*+/-,$.,)/-+'/))0*+&/*(0,)&/*)0,+$/*+0,,&" },
			{ name = "Hale2", parent = "Hale1", pivot = Vector3.new(-1.0, 1.15, 0.0), b = "$1),4+%$3(,4+%$3++4,($4(,7)($4),5+($4++7,%$5),7+%%,),-+(%-(+.,%%.(+1,(%1'*4-%%4'+7-(%7(,8)(%7),8+%%7++8,%&+)'8+(&,(*8,%&-'+8,(&-,+7-(&1&*7.(&7,)8-%&8('9)(&8)+9+%&8+)9,%'+()9,%','+8-('-&*7.('7&)8.('8'(9-%'9)):+%(8'*9(((8,*9-()+(*9)()+)+9+%)++*8,%)8++9,(*5&+6.(*8(+9)(+-(,.)(+-),.+%+-+,1,(+.(,/)%+.),1,(+/(,3)(+1+,4,%+4+,8,(+5',6)(+5,,6-(" },
			{ name = "Hale3", parent = "Hale2", pivot = Vector3.new(-1.03, 1.85, 0.0), b = "$4(,5+($4++7,%$5(-7)($5)-7+%%2)+8+%%3'&4-%%4'+7-(%7(-8)(%7+-8,%&2('8,%&3'+8((&3,+7-(&4&*7.(&7,+8-%&8(-9)(&8)/9+%&8+-9,%'1)(:+%'2'*8)('2+*8-('3&)8.('8'(9-%'9(.:)('9+.:,((1));+((8'-9-()7&+8.()9'.:-():(/;)():).;,(*2(+:,%*6&+8.(*;)/<+(+3),4+%+4+,;,(+5',;-(+;(.<+(+;+,<,%+<).=+(,5+-<,(,7'-;-(-6).7+(-7(.;+%-7+.<,(-:'.;-(.9(/:)%.9)/:+(.9+/:,%.:)/;+%.:+/;,(" },
			{ name = "ForbenV", parent = "Krop", pivot = Vector3.new(0.55, 0.6, -0.22), b = "7&'9')$7''8*($7'(9()$7((9*)&8('9*($" },
			{ name = "ForskinnebenV", parent = "ForbenV", pivot = Vector3.new(0.55, 0.32, -0.22), b = "6%(9&)$7#'9'($7$(9')$7%)8&*$" },
			{ name = "ForpoteV", parent = "ForskinnebenV", pivot = Vector3.new(0.55, 0.12, -0.22), b = "7#':$)$7$'9%)$" },
			{ name = "BagbenV", parent = "Krop", pivot = Vector3.new(-0.2, 0.7, -0.3), b = ".&'3'($.'&3*'$.''2(($.('3)(&.)'3*($.*&2+($/%'2+($/&&2+($/'%2+($/'(2))&/)(0*)$/*(2+)&/+&1,'$/+'2,(&0%&1,'$0)(2+)&0+%1,'$0+(1,)&1+&2,(&2''3)(&2*&3+(&" },
			{ name = "BagskinnebenV", parent = "BagbenV", pivot = Vector3.new(-0.2, 0.34, -0.3), b = "/&&2'($0#&1(($" },
			{ name = "BagpoteV", parent = "BagskinnebenV", pivot = Vector3.new(-0.2, 0.12, -0.3), b = "/#&4$($0$&1%($" },
			{ name = "ForbenH", parent = "Krop", pivot = Vector3.new(0.55, 0.6, 0.22), b = "7&+9(,$7&,9'-$7',8*-$7(+9*,&8(,9*-$" },
			{ name = "ForskinnebenH", parent = "ForbenH", pivot = Vector3.new(0.55, 0.32, 0.22), b = "6%+9&,$7#,9'-$7$+9'-$7%*8&-$" },
			{ name = "ForpoteH", parent = "ForskinnebenH", pivot = Vector3.new(0.55, 0.12, 0.22), b = "7#+:$-$7$+9%-$" },
			{ name = "BagbenH", parent = "Krop", pivot = Vector3.new(-0.2, 0.7, 0.3), b = ".&,3'-$.',2(.$.(,3)-&.(-3*.$.),3*.$.*,2+.$/%,2+-$/&-2+.$/'+2).&/'.2+/$/)+0*/$/*+2+.&/+,2,-&/+-1,.$0%-1,.$0)+2+.&0++1,-&0+.1,/$1+-2,.&2',3)-&2'-3*.$2*,3+.&" },
			{ name = "BagskinnebenH", parent = "BagbenH", pivot = Vector3.new(-0.2, 0.34, 0.3), b = "0#,1'.$" },
			{ name = "BagpoteH", parent = "BagskinnebenH", pivot = Vector3.new(-0.2, 0.12, 0.3), b = "/#,4$.$0$,1%.$" },
		} },
	Fox = { vox = 0.13, off = Vector3.new(-25.5, 0, -8), pal = { "#d2601a", "#9a3e0e", "#f4ecdc", "#e47a2e", "#2e211b", "#1e1410", "#5a1620", "#fff6e0", "#ffc21f", "#120a08", "#5a2208" }, joints = {
			{ name = "Krop", parent = nil, pivot = Vector3.new(0.455, 1.56, 0.0), b = "6.*I0,$7,*I0,&7-)J/-&7.(I0)$7.-I0.$7/)I1-$71*I2,'8,)I1-&80(I1.$81)92-'9+*H2,&9-(I1.$91)I2-$92*H3,%:**;2,&:+);2-$:,(<2.$:2)H3-%;+)G2-&;-'C1/$<,(F1.&<1(I2.$=**G3,&=+(B1.&=3*G4,%>,'B-/&>1'B2/$>2(C3.%B3)G4-%C-'F./&C.'H2/$C2(F3.$D+(F3.&D,'F./&D2'F3.$D2.E3/$D3(F4.%D4*F5,%E*)F3-&E2.F3/%F+(G2)$F+-G2.$F-'G2/$F2(G3.%G+)H3*$G+,H3-$G,(H3-$G,-H2.$G2-H3.%G3)H4-'H/'I0/$H2)I3*$H2*I3,'H2,I3-$I/)J0-&I0)J1*$I0*J1,&I0,J1-$I1*J2,$" },
			{ name = "Hals", parent = "Krop", pivot = Vector3.new(1.495, 1.755, 0.0), b = "D.)K/-&D/)J2*$D/*K0,$D/,J2-$D0*L2,'E-)I2-&E.(I2.$E2)M3-%F3*G4,%G2(M3-$G2-H3.%G3)L4-'H0'I1/$H2-M3.$H4*J5,'I.(J/.&I/(J4.$I4)L5*$I4,L5-$J/)K4-&J0(K4.$J4*K5-$K/*L4,&K0)M1-&K1(L4.$K4*M5,'L1)M4-$L4)M5*-L4,M5--M1*N3,&M2)N3-&M3*N4,$" },
			{ name = "Hoved", parent = "Hals", pivot = Vector3.new(1.885, 2.015, 0.0), b = "I1*O2,$I2)L5*$I2*P5,'I2,L5-$J0*O5,&J1(L5.$J5'L6*$J5*O6,'J5,L6/$J6(K8*$J6,K8.$J8(K;)(J8-K;.(K0)L6-&K6'L7*$K6*L7.'K6.L7/$K7(L8)%K7)L8*$K7,L8-$K7-L8.%K8(L9)(K8-L9.(L0)O4-&L1(M4.$L4)M6--L6(M7)%L6)O7-'L6-M7.%M1(P3.&M3(P4.$M4)N6-,N4)O5-,N5)O6-.O4(P5.$O5*P6,.P0*Q4+*P0+Q4,+P1)T2-&P2)Q5-$Q2)R3-$Q3*R4,'R0*T2+*R0+S2,+R2)T3*$R2*T3,'R2,T3-$S0+T2,*T0*U1,&T1*U2,$T2*U3,)" },
			{ name = "Kaebe", parent = "Hoved", pivot = Vector3.new(2.145, 1.794, 0.0), b = "L/*P0,&L0*O1,&L1*N2,&M0)N1-&O0*Q1+*O0+P1,*P0+Q1,+R0*T1+*R0+S1,+S0+T1,*" },
			{ name = "Hale1", parent = "Krop", pivot = Vector3.new(-0.65, 1.625, 0.0), b = "/+*40,$/,)4/-$0+)30-$0,(3/.$20*81,$3-(4/.$3/)90-$4,*71,$4-)70-$4.(5/.$60)81-$61*72,$7-*80,&7.)8/-&8.*9/,&80*91,'" },
			{ name = "Hale2", parent = "Hale1", pivot = Vector3.new(-1.43, 1.365, 0.0), b = "(**2.,$(+)3--$))*//,$)*)1.-$)+(1-.$*))./-$**(...$,/*40,$-.(3/.$-/)30-$.-(3/.$1,(3/.$3+*40,$3,)4/-$" },
			{ name = "Hale3", parent = "Hale2", pivot = Vector3.new(-2.21, 1.17, 0.0), b = "$+*.,,&%**.-,&%+).,-&&,)(--&&-*(.,&()*..,$(*).--$(+(.,.$),(.-.$)-)..-$).*./,$*))-/-$**(-..$.**/.,$.+)/--$" },
			{ name = "ForbenV", parent = "Krop", pivot = Vector3.new(1.365, 1.365, -0.338), b = "E*(I+)$E+(H,)&F((H))(F)(H-)$F))G+*$F*'G/($F+)G.*&F-(G.*&F.(H/)$G*'H,*$G,)H.*&G-'H/)$H+(I,)$" },
			{ name = "ForskinnebenV", parent = "ForbenV", pivot = Vector3.new(1.365, 0.715, -0.338), b = "F$(H))(F%'H))(F)(H*)$" },
			{ name = "ForpoteV", parent = "ForskinnebenV", pivot = Vector3.new(1.365, 0.182, -0.338), b = "F#'I$*(F$(H%)(" },
			{ name = "BagbenV", parent = "Krop", pivot = Vector3.new(-0.26, 1.495, -0.377), b = "8*(>+)$8+'=,)$8,(</)$8.'=/)$9(':))$9)(=,)$9*'=-($9*)=+*$9+&<,)$9+);,*$9,)<.*&9-'<0)$9.&</)$9.):0*$:(';))(:)';1)$:));,*$:*&;0)$:.);/*&:/)<0*$;('<))$;+)<.*&;.)<0*$<,(=.)&" },
			{ name = "BagskinnebenV", parent = "BagbenV", pivot = Vector3.new(-0.26, 0.715, -0.377), b = "9%(<()(9(':))$:#(;))(:$';))(:)';*)$;('<))$" },
			{ name = "BagpoteV", parent = "BagskinnebenV", pivot = Vector3.new(-0.26, 0.182, -0.377), b = ":#'=$)(:$';%)(" },
			{ name = "ForbenH", parent = "Krop", pivot = Vector3.new(1.365, 1.365, 0.338), b = "E*-I+.$E+-H,.&F(-H).(F),G+.$F*.G//$F+,G.-&F,-H-.$F--G..&F.-H//$G)-H/.$G*,H,/$G,,H.-&G-.H//$H+-I,.$" },
			{ name = "ForskinnebenH", parent = "ForbenH", pivot = Vector3.new(1.365, 0.715, 0.338), b = "F$-H).(F%.H)/(F)-H*.$" },
			{ name = "ForpoteH", parent = "ForskinnebenH", pivot = Vector3.new(1.365, 0.182, 0.338), b = "F#,I$/(F$-H%.(" },
			{ name = "BagbenH", parent = "Krop", pivot = Vector3.new(-0.26, 1.495, 0.377), b = "8*->+.$8+-=,/$8,-</.$8..=//$9(-:)/$9)-=,.$9*,=+/$9+,;,0$9,,<..&9,.=-/$9-.<0/$9.,:/0$9/,<0/$:(-;)/(:),;,/$:*/;00$:.,;//&:0-;1/$;(-<)/$;+,<,/&;+/<,0$;.,</0$<,-=..&<.-=//$" },
			{ name = "BagskinnebenH", parent = "BagbenH", pivot = Vector3.new(-0.26, 0.715, 0.377), b = "9%-<(.(9(-:)/$:#-;).(:$.;)/(:)-;*/$;(-<)/$" },
			{ name = "BagpoteH", parent = "BagskinnebenH", pivot = Vector3.new(-0.26, 0.182, 0.377), b = ":#-=$/(:$-;%/(" },
		} },
	Wolf = { vox = 0.17, off = Vector3.new(-27.5, 0, -9), pal = { "#7b7f88", "#4a4d55", "#d9d8d2", "#959aa3", "#3a3634", "#1a1616", "#5a1620", "#fff6e0", "#ffcf1f", "#120a08", "#2c2d33" }, joints = {
			{ name = "Krop", parent = nil, pivot = Vector3.new(0.255, 2.38, 0.0), b = "5/+J2-$6.)70/&60)I3*$60*K1.&60.I3/$61*J3.$63+J4-$7-*I3.&7.)H//$7/)80/&73*J4.'74+J5-%8/)I4/$80(I20$84*I5.%9,+I4-&9-)B4*$9-.B4/$9/(I20$92(:30$:,*H4.&:.(<20$:2(;30':3(I40$:4)I5/%:5+J6-%;2(J30$;5*J6.%<,)B4/&<-(=.0$<.(G20&</'B21$=++A5-&=-(B20&>2'@31$A4(I5/$A4/I50%A5)I6.$A5.I6/%A6*I7.%B-)G6/&B/'G01&B0'I31$B3'H41$B5(G6/%B5/C60%B6)H7/%B7*H8.%C++G7-&C,)F6/&C-(F50&C4'E50$C40H51%C5/G60$D+*F7.&D.'F01&D6(G70%D7)G8/%E4'G51%F,)G7*$F,.G7/$F-(G.0$G-)I.*$G-.I./$G.(H6/$G./H50$G/'H50$G/0H41$G5/H60%H.)J2/&I-+J4-&I0(J10&I1(J3)$I1/J30$I3)J5+$I3.J5/$I4-J5/$J.+K4-&J1*K3.&J3*K4+$J3-K4.$" },
			{ name = "Hals", parent = "Krop", pivot = Vector3.new(1.7, 2.72, 0.0), b = "C1*L4.$D/+K4-&D0)K1/&D1)K4/$D4)E5.%D4.E5/$D5+N6-%E/)J4/&E1(J40$E4)N5.$E4.M6/%E5)M6/%F.*I6.&F0(I40$F4(H50%F6*N7.%H3'I41$H4(M6/$H4/I60%H6)J7/%H7*J8.%I4/M50$I5/J60%I7)L8*$I7.J8/%J/*K7.&J1(K20&J2(K60$J6)L8/$J8+M9-'K0*L8.&K1)L7/&K3(L70$K8*L9.'L1*M7.&L2)M3/&L3)N6/$L5/M60$L6)M8*-L6.M8/-L7*N8.'M2*N7.&M6)N7/,N3*O6.&N6*O7+$N6+O7-'N6-O7.$" },
			{ name = "Hoved", parent = "Hals", pivot = Vector3.new(2.21, 3.06, 0.0), b = "I3+V4-$I4*U5+$I4+U5-%I4-U5.$I5*R6.%I6+R7-%J2+Q7-&J3)K6/$J4(Q60$J6(L8*$J6*R7.%J6.L80$J7*R8+$J7+Q8-%J7-R8.$J8)N9*$J8*M9+$J8+Q9-'J8-M9/$J9)M;*$J9.M;/$J;)L<*%J;.L</%K2*O8.&K3(N6)$K3)L9/&K3/N60$K8(M9+$K8/M:0$K9(M:*$K9*L;+$K9+L:-'K9-L;0$K:(L;+$K<)L=*%K<.L=/%L3)N60$L6)M8/-L9*M:+'L9-M:/'M2)N6*$M2.N6/$M6)Q7/,M7)N8/,M8(N9*.M8*Q9/'M8/N90.M9)N:*'M9.N:/'N3)R4/&N7)Q8/.N8)Q9/'O2*Q8+*O2-Q8.*O3(Q40&O6(Q70$P2)Q8*+P2.Q8/+P7(Q80.Q2+U5-*Q4)R8/$R2*S3++R2-S3.+R3*V4+&R3-V4.&R5*T6.'R6*S7.$T2*U3++T2-U3.+T5+U6-'U2*V3.&U4*V5.)" },
			{ name = "Kaebe", parent = "Hoved", pivot = Vector3.new(2.55, 2.652, 0.0), b = "L1+U2-&L2+Q3-&L3+O4-&M1*N3.&M3*N4+$M3-N4.$N2*O3.&O1*Q2.&Q2+T3-*" },
			{ name = "Hale1", parent = "Krop", pivot = Vector3.new(-1.36, 2.55, 0.0), b = "/-+41-$/.*40.$0,+32-$0-*31.$0.)30/$20)61/$21*82.$22+83-$3/)41/$4.+64-$4/*63.$41)62/$6/+74-&60*71.&62*83.$63*74.$64+75-%70+83-&73+84-'81+92-$82+93-'" },
			{ name = "Hale2", parent = "Hale1", pivot = Vector3.new(-2.21, 2.04, 0.0), b = "***/-.$*-+4.-$+)+./-$++)/-/$+-*3..$,)*-/.$,*)-./$--)2./$-.*4/.$-/+40-$..)3//$./*40.$/*+01-$/+*00.$/,)0//$0++12-$0,*21.$0/)30/$11+32-$2,+32-$20*31.$30+41-$" },
			{ name = "Hale3", parent = "Hale2", pivot = Vector3.new(-3.06, 1.53, 0.0), b = "')+**-%((+*,-%()***.%)***,.%),+.--%*)+..-$***/-.$++).-/$+-*/..$+.+./-$,-)-./$,.*-/.$" },
			{ name = "ForbenV", parent = "Krop", pivot = Vector3.new(1.53, 2.125, -0.527), b = "E+)I,*$E,(I-)$F)(I.)$F*)H-*$F**G,+$F,'H.)$F-)H1*&F.(H0*&F0(I1)$G))H.*$G*'H0)$G+*H,+$G,*H.+&G/*H0+&H,)I.*$H.(I1)$H.)I1*&" },
			{ name = "ForskinnebenV", parent = "ForbenV", pivot = Vector3.new(1.53, 1.105, -0.527), b = "F$(I**$G#(H+)$G)'H**$G*)H+*$" },
			{ name = "ForpoteV", parent = "ForskinnebenV", pivot = Vector3.new(1.53, 0.272, -0.527), b = "F$(J%*$G#'J$*$G%(H&*$J#(K$*(" },
			{ name = "BagbenV", parent = "Krop", pivot = Vector3.new(-0.765, 2.295, -0.578), b = "7+(=.)$7,)<.*$7.(<2)$8)(<2)$8+'<2)$8+)=,*$8,*:-+$8.);2*$80*<1+$82(:3)$9)';3($9));3*$9+*<,+$9-*;0+&9/&;2*$91*;2+$:,*;0+&:2(;3)';*)<.*$;.)<0*&;0)<2*$<,)=.*&<.(=/)&" },
			{ name = "BagskinnebenV", parent = "BagbenV", pivot = Vector3.new(-0.765, 1.105, -0.578), b = "9#(;+)$9$';**$9*);+*$;%(<&)$" },
			{ name = "BagpoteV", parent = "BagskinnebenV", pivot = Vector3.new(-0.765, 0.272, -0.578), b = "9#'=%*$9%(;&)$=#'>$*(" },
			{ name = "ForbenH", parent = "Krop", pivot = Vector3.new(1.53, 2.125, 0.527), b = "E+.I,/$E,/I-0$F)/I.0$F*-G,0$F,.I-0$F,0H.1$F-.H1/&F./H00&F0/I10$G).H.0$G*0H01$G+-H,1$G,-H.0&G/-H00&H-.I.0$H..I1/&H./I10$" },
			{ name = "ForskinnebenH", parent = "ForbenH", pivot = Vector3.new(1.53, 1.105, 0.527), b = "F$.I*0$G#/H+0$G)0H*1$G*.H+0$" },
			{ name = "ForpoteH", parent = "ForskinnebenH", pivot = Vector3.new(1.53, 0.272, 0.527), b = "F$.J%0$G#.J$1$G%.H&0$J#.K$0(" },
			{ name = "BagbenH", parent = "Krop", pivot = Vector3.new(-0.765, 2.295, 0.578), b = "7+/=.0$7,.<.0$7./<20$8)/<20$8+.=,0$8+0<21$8,-:-1$8..;21$80-<11$82/:30$9).;3/$9)0;31$9+-<,1$9--;00&9/1;22$91-;22$:,-;00&:2/;30';*.<.0$;..<0/&;1.<21$<,.=./&<./=/0&" },
			{ name = "BagskinnebenH", parent = "BagbenH", pivot = Vector3.new(-0.765, 1.105, 0.578), b = "9#/;+0$9$.;+0$9$0;*1$;%/<&0$" },
			{ name = "BagpoteH", parent = "BagskinnebenH", pivot = Vector3.new(-0.765, 0.272, 0.578), b = "9#.=%1$9%/;&0$=#.>$1(" },
		} },
	Bear = { vox = 0.22, off = Vector3.new(-25.0, 0, -11), pal = { "#6b4224", "#46290f", "#b78655", "#7f5130", "#d8d0c0", "#1a1210", "#5a1620", "#fff6e0", "#ffb81f", "#120a08", "#2a170a", "#9a6a44" }, joints = {
			{ name = "Krop", parent = nil, pivot = Vector3.new(-0.88, 3.3, 0.0), b = "*0-D1/%+--C//%+.,C/0%+/+C0-%+/-B21$+0+B21$+2-C3/$,,-B3/%,-+B21%,.*B/2%,/*B02$,0*C22%,2+C31$,3,-4-',3-C4/$,3/-40'-+-A4/%-,+A31%--*B22%-/)B13%-2*B32$-3+B41$-4-C5/'.++@41%.,*A32%.-)/13%.1)B33$.3*B42'.4+B51'/*,?40%/-)A33$/.(A14%/1(124$/5-C6/'0+*?42%0,)@33%0-(@14%02(A34$03)B43$04*B52'05,B60'1*+>51%1+)=43%11(B24%13(244'14)B5*$142B53$15+B61'2)-<6/%2**<52%2,(<24%2.'>/5%2/'904%2/4325$20'725$23(A44$25*A62'26-C7/'3),;60%3/4705%36,C70'4-':/5%42'A35$5)+961%56+871'7/4935$70'914%71'=35$85)B63$86*A72$87,A80$9/';34$9/4@05%904:35$94(A64$96)A73$97*@82$98,A90':04>15%:3'A45$:4'@55$:6(@74$:7)@83$:8+@91';/'@05%;0'>15%;8*@92';9,@:0'<5'>65$<9+>:1'=1'?54$=14@25%>0'?15$?*,@9-%?*/@90%?0'@25%@+,A80%@7*A82'@9-A:/'A,,B70%A.)B33%A2(B33$A23B34%A6*B7+$A6+B71'A61B72$A7,B80'B-,C40%B.+C31%B/*C32%B1)C33%B3*C50$B30C41%B31C52$B40C52$B5+C6-$B5/C61$C/-D4/%C0,D40%C1+D31%C4-D5/$" },
			{ name = "Hals", parent = "Krop", pivot = Vector3.new(1.32, 3.74, 0.0), b = ";3-J4/$<0-G2/%<1+H20%<10G51$<2+I5,$<2,J40$<4,I60'<5+I61'<6-I7/'=/,F60%=0+G61%=1*F21%=11D62$=2*H62$=6+H71'=7,I80'>/+E71%>0*E62%>1)?22%>12B23$>2)@63$>6*F72$>7+G81'?.,D80%?/*D62%?1)B23$?7*A82'?8,C90'@0)B13%@2)A43%@3(C44$@4)H52$@42D73$@5)G63$@6)F73$@8+C91'A2)C73$A4(C54$A5(B64$A7*F82$B1)D43%B2(C53$B23C34%C0)D43%C8+E9-$C8-D9/'C8/E91$D2)E43%D42E53%D8-E91$E11F72%E2)F73$E8+G91'F1*G62$F3)G63$F6*G82-G0,H8-%G0-H8/&G0/H80%G10H71%G42H53$G6*H72,G7+H81$G8,H90'H1+I7,$H1,I7-%H1-I7/&H1/I70%H10I71$H3*I62$H7+I8,.H70I81.I3+J61$I6,J70$" },
			{ name = "Hoved", parent = "Hals", pivot = Vector3.new(2.09, 3.85, 0.0), b = "A4-N5/'B2,M40%B3+M6,$B30M41%B4,N6-$B4/N60$B40M61$B5-N6/'B6,M70'C1,I7-%C1-G70%C2*I42%C4*M62$C6*F:,$C60M91$C61F:2$C7,L80'C8,M9-$C8-L9/'C8/M92$C9,K:1$D1*F:2%D2)E43%D4)L62$D42E53%D52L63$D6)F:3$D:*G;+$D:+K;1'D:1G;2$E0-F:/%E2)I63$E:)G;+$E:2G;3$E;)G<+'E;1G<3'F1*L2+$F1+H:-%F10H:1%F11L22$F6*G;+-F61G;2-F8)L93$F9(G;+$F93G;4$G1-O2/&G1/I:0%G6*L72,G7*H:2,G9)H;+/G92H;3/G:1H;3/H1+J:,$H10J:1$H7*L92.H9*K:2'I1,N20&I2*L72*I3)L73$J1+M21&J2)K33+J7)L93$K9*L:+$K9+L:1'K91L:2$L2*M3++L2+M61*L21M32+L3*M92$M2,N60*M3+N61&M6,N70$N2,O3-+N2-O3/*N2/O30+N3,O40&N4,O60)" },
			{ name = "Kaebe", parent = "Hoved", pivot = Vector3.new(2.53, 3.3, 0.0), b = "E1-J2/%E2-I3/%F0-G4/%F1,I20%F2,H30%G0,H3-%G0-N2/&G0/H30%G3,H4-$G3-H4/%G3/H40$H0,M10&H2,I30$H3-I4/$I1,N20&I2-J3/$" },
			{ name = "Hale1", parent = "Krop", pivot = Vector3.new(-3.63, 3.41, 0.0), b = ")1--4/$*1,+40$*4-,5/$+2,,40$" },
			{ name = "ForbenV", parent = "Krop", pivot = Vector3.new(0.88, 2.86, -1.012), b = "=*(C1*%=**B1+%>)(B1+%>*'B0+%>*+A1,%>0'?2)$>1)A2+%?0'B2)%?1+A2,%?2(A3)$?2)@3+$@2)A3+%A++B1,%A1)B2*$A1*B2+%B+*C1+%B1(C2)%" },
			{ name = "ForskinnebenV", parent = "ForbenV", pivot = Vector3.new(0.88, 1.43, -1.012), b = ">$(B++%>)+A*,%?#(A,+%?$'A++%?%+A+,%B%)C&*$" },
			{ name = "ForpoteV", parent = "ForskinnebenV", pivot = Vector3.new(0.88, 0.484, -1.012), b = ">$(B'*%>$*B&+%?#'C%(%?#(C$,%?$+C%,%?%'A&,%?&*A'+%B$(C%+$C#'D%,(D#(E$+(" },
			{ name = "BagbenV", parent = "Krop", pivot = Vector3.new(-2.75, 2.97, -1.056), b = "+,(4.*%,*(22*%,+*3/+%,,'3.+%,/*30+$,0'21+%,1*22+%-)(22+%-*'22+%-++2/,%-/+.2,$-0&21+%-2(23+$.((13*%.)'12+%.*+11,%.+&12+%.0,11-$.1+13,$.2'23+$.3(14*$.3*04+'/(*03+%//,00-%/1,02-$/2&03+%/3'04*$03*14+$1)+2*,%1/&22+%1/+20,%10+22,$2)*3/+%2*(30)%2*)3/+%2+'3/+%2/)32+$20'31+$21(32+$3+(4.)%" },
			{ name = "BagskinnebenV", parent = "BagbenV", pivot = Vector3.new(-2.75, 1.43, -1.056), b = "-$(1+*%-'*2*+%.#(1,*%.$'1++%/#*0,+%/%+0*,%0)+1*,%1$(2%)$1$)2+*%1%(2+*%1%*2&+%" },
			{ name = "BagpoteV", parent = "BagskinnebenV", pivot = Vector3.new(-2.75, 0.484, -1.056), b = "-$(2&*%.#'3$+%.$'1&+%.&(1'+%/$+3%,%/&'0'+%1$'2%*%1$*3%+$2$'3%(%2$(3%+$2%)3&*$3#'4%+(4#'5$((4#)5$+(" },
			{ name = "ForbenH", parent = "Krop", pivot = Vector3.new(0.88, 2.86, 1.012), b = "=*1B14%>)1B14%>*0A14%>*4B05%>04?15$>11A23$>13C24%>14B25%?04B25%?10A25%?21A32%?22@34$@22A33%@23A34$A+0B15%A11B22%A12B23$B*2C14%B+1C14%" },
			{ name = "ForskinnebenH", parent = "ForbenH", pivot = Vector3.new(0.88, 1.43, 1.012), b = ">$1B+4%>)0A*4%?#1A,4%?$4A+5%?%0A+5%B%2C&3$" },
			{ name = "ForpoteH", parent = "ForskinnebenH", pivot = Vector3.new(0.88, 0.484, 1.012), b = ">$1B&4%>&2B'4%?#0C%1%?#1C$5%?$4C%5%?%0A&5%?&1A'4%B$1C%4$C#0D%5(D#1E$4(" },
			{ name = "BagbenH", parent = "Krop", pivot = Vector3.new(-2.75, 2.97, 1.056), b = "+,24.4%,*2303%,*33/4%,+13/4%,,43.5%,/1202$,/3224%,01224%,04215%-)1302%-)2224%-*4225%-+02/5%-/0105%-00224$-05216%-21234$.(2134%.)4125%.*0115%.+5126%.0/115$.20135$.31042'.32144$/(1034%///006%/1/025$/25036%/34045$031144$1)02*4%1/0224$1/5226%124235$2+43/5%2/3324$201324$204315$3+34.4%" },
			{ name = "BagskinnebenH", parent = "BagbenH", pivot = Vector3.new(-2.75, 1.43, 1.056), b = "-$22+3%-$31+4%-'12*4%.#21,4%.$11+5%/#10,4%/%00*5%0)01*5%1$32%4$1%12&4%1&32+4%" },
			{ name = "BagpoteH", parent = "BagskinnebenH", pivot = Vector3.new(-2.75, 0.484, 1.056), b = "-$22&4%.#11'4%.#41&5%/$03%1%/&40'5%1#13$5%1$13%4$1$43%5%2%23&3$3#14%5(4#15$3(4#45$5(" },
		} },
}

local function variant(vox: number): string
	local name = string.format("Studs_%03d", math.floor(vox * 100 + 0.5))
	if not MaterialService:FindFirstChild(name) then
		local v = base:Clone()
		v.Name = name
		v.StudsPerTile = vox
		v.Parent = MaterialService
	end
	return name
end

local folder = ServerStorage:FindFirstChild("Animals") or Instance.new("Folder")
folder.Name = "Animals"
folder.Parent = ServerStorage
local made = {}
for name, info in ANIMALS do
	if folder:FindFirstChild(name) then
		table.insert(made, name .. " (findes)")
		continue
	end
	local mv = variant(info.vox)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local minY, maxY, count = math.huge, -math.huge, 0
	for _, j in info.joints do
		local jm = Instance.new("Model")
		jm.Name = j.name
		local anchor = Instance.new("Part")
		anchor.Name = "Joint"
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Transparency = 1
		anchor.CanCollide = false; anchor.CanQuery = false; anchor.CanTouch = false; anchor.Massless = true; anchor.Anchored = true
		anchor.CFrame = CFrame.new(j.pivot)
		anchor.Parent = jm
		local s = j.b
		local b = table.create(#s)
		for i = 1, #s do
			local v = string.byte(s, i) - 35
			local axis = (i - 1) % 7
			b[i] = if axis == 6 then v else (v + (if axis % 3 == 0 then info.off.X elseif axis % 3 == 1 then info.off.Y else info.off.Z)) * info.vox
		end
		for i = 1, #b, 7 do
			local p = Instance.new("Part")
			p.Name = "Block"
			p.Size = Vector3.new(b[i + 3] - b[i], b[i + 4] - b[i + 1], b[i + 5] - b[i + 2])
			p.CFrame = CFrame.new((b[i] + b[i + 3]) / 2, (b[i + 1] + b[i + 4]) / 2, (b[i + 2] + b[i + 5]) / 2)
			p.Color = Color3.fromHex(info.pal[b[i + 6]])
			p.Material = Enum.Material.Plastic
			p.MaterialVariant = mv
			p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
			p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = true; p.Massless = true
			p.Parent = jm
			minY = math.min(minY, b[i + 1]); maxY = math.max(maxY, b[i + 4]); count += 1
		end
		jm.PrimaryPart = anchor
		jm.WorldPivot = anchor.CFrame
		jm.Parent = model
	end
	local krop = (model:FindFirstChild("Krop") :: Model).PrimaryPart :: BasePart
	local root = Instance.new("Part")
	root.Name = "Root"; root.Size = Vector3.new(1, 1, 1); root.Transparency = 1
	root.CanCollide = false; root.CanQuery = false; root.CanTouch = false; root.Anchored = true
	root.CFrame = CFrame.lookAt(krop.Position, krop.Position + Vector3.xAxis)
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Species", name)
	model:SetAttribute("Body", "Quadruped")
	model:SetAttribute("BaseHeight", maxY - minY)
	model:SetAttribute("RootHeight", krop.Position.Y - minY)
	model:SetAttribute("Vox", info.vox)
	model.Parent = folder
	table.insert(made, name .. " (" .. count .. " Parts)")
	task.wait()
end
game:GetService("ChangeHistoryService"):SetWaypoint("Skovens dyr")
return "ok: " .. table.concat(made, ", ")
