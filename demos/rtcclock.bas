100 rem rtcclock - large date and time display from the rtc chip
110 rem for the micro-pet, ultra-cpu and ulti-pet, 40 and 80 columns
120 rem
130 rem the rtc (mcp795xx, spi device 5) is accessed by a small machine
140 rem language routine in the first cassette buffer, that runs with
150 rem interrupts disabled. the usb keyboard driver uses the spi
160 rem interface in the interrupt as well, and deselects the chip.
170 goto 1000

200 rem **** read rtc registers r0-r1 into b()
210 poke pb+1,19:poke pb+2,r0:poke pb+3,r1-r0+1
220 sys ml
230 for k=r0 to r1:b(k)=peek(pb+4+k-r0):next
240 return

300 rem **** write b() into rtc registers r0-r1
310 poke pb+1,18:poke pb+2,r0:poke pb+3,r1-r0+1
320 for k=r0 to r1:poke pb+4+k-r0,b(k):next
330 sys ml
340 return

400 rem **** bcd to dec, dec to bcd
410 v=(v and 15)+10*int(v/16):return
420 v=v+6*int(v/10):return

500 rem **** get registers into hh,mi,se,dd,mm,yy
510 r0=1:r1=7:gosub 200
520 v=b(1) and 127:gosub 410:se=v
530 v=b(2) and 127:gosub 410:mi=v
540 if b(3) and 64 then 570
550 v=b(3) and 63:gosub 410:hh=v
560 goto 600
570 rem chip is in 12 hour mode, bit 5 is pm
580 v=b(3) and 31:gosub 410:if v=12 then v=0
590 hh=v:if b(3) and 32 then hh=v+12
600 v=b(5) and 63:gosub 410:dd=v
610 v=b(6) and 31:gosub 410:mm=v
620 v=b(7):gosub 410:yy=v
630 return

700 rem **** day of week, w=0 is sunday
710 a=int((14-mm)/12):y=2000+yy-a:m=mm+12*a-2
720 w=dd+y+int(y/4)-int(y/100)+int(y/400)+int(31*m/12)
730 w=w-7*int(w/7):return

800 rem **** days in month mm of year yy
810 ld=31:if mm=4 or mm=6 or mm=9 or mm=11 then ld=30
820 if mm=2 then ld=28:if (yy and 3)=0 then ld=29
830 return

1000 rem ******** init
1010 ml=634:pb=720
1020 rem spi device 5 + 8 for slow clock (the chip allows 5 mhz max).
1030 rem use dv=5 with fpga builds older than december 2026, as these
1040 rem have an unreliable slow clock
1050 dv=13
1060 dim b(8),f(15),c$(15),w$(15),b$(15),s$(15),x(13),n(13),o(13),v(3),wd$(6)
1070 rem run with full speed
1080 sp=peek(59395) and 131:poke 59395,3
1110 cm=peek(59468):print chr$(142);"{clr}";
1120 rem 40 or 80 columns?
1130 print "{down}*{home}";:w=1:if peek(32768+40)<>42 then w=2
1140 cw=w:print "{clr}setting up ...";
1150 gosub 8000

2000 rem ******** check rtc, and set it if wanted
2010 print "{clr}{down}  rtc clock"
2020 gosub 500
2030 a=0:for k=1 to 7:a=a+b(k):next
2040 if a=0 or a=1785 then print "{down}  no rtc chip found":goto 7100
2050 gosub 800
2060 ok=1:if mm<1 or mm>12 or dd<1 or dd>ld or yy>99 then ok=0
2070 if hh>23 or mi>59 or se>59 then ok=0
2080 if (b(1) and 128)=0 or (b(4) and 32)=0 then print "{down}  the clock is stopped"
2090 if ok=0 then print "{down}  date/time in the rtc is not valid"
2100 if ok=0 then 2200
2110 print "{down}  now: ";
2120 v=dd:gosub 7000:print ".";:v=mm:gosub 7000:print ".20";
2130 v=yy:gosub 7000:print "  ";:v=hh:gosub 7000:print ":";
2140 v=mi:gosub 7000:print ":";:v=se:gosub 7000:print
2200 print "{down}{down}  do you want to set the"
2210 print "{down}    {rvon}d{rvof}  date"
2220 print "    {rvon}t{rvof}  time"
2230 print "    {rvon}b{rvof}  both"
2240 print "    {rvon}n{rvof}  nothing, show the clock"
2250 print "{down}  ? ";
2260 get k$:if k$="" then 2260
2270 sm=0:if k$="d" then sm=1
2280 if k$="t" then sm=2
2290 if k$="b" then sm=3
2300 if k$="n" or k$=chr$(13) then sm=4
2310 if sm=0 then 2260
2320 if sm<4 then print k$
2330 if sm=4 then print "n"
2340 if sm and 1 then gosub 3000
2350 if sm and 2 then gosub 4000
2360 rem make sure clock and battery backup are on
2370 gosub 5000
2380 goto 6000

3000 rem ******** enter and set date
3010 print "{down}  date (dd.mm.yyyy): ";:gosub 5500
3020 if c=0 then print "  date unchanged":return
3030 if c<>3 then 3100
3040 dd=v(0):mm=v(1):yy=v(2):if yy>=2000 then yy=yy-2000
3050 if yy>99 or mm<1 or mm>12 then 3100
3060 gosub 800:if dd<1 or dd>ld then 3100
3070 gosub 700
3080 rem day of week (1=sunday), with battery backup enabled (bit 3)
3090 b(4)=w+1+8:v=dd:gosub 420:b(5)=v:v=mm:gosub 420:b(6)=v
3095 v=yy:gosub 420:b(7)=v:r0=4:r1=7:gosub 300:return
3100 print "  not a valid date (2000-2099)":goto 3000

4000 rem ******** enter and set time
4010 print "{down}  time (hh:mm:ss): ";:gosub 5500
4020 if c=0 then print "  time unchanged":return
4030 if c<2 or c>3 then 4200
4040 hh=v(0):mi=v(1):se=v(2)
4050 if hh>23 or mi>59 or se>59 then 4200
4060 rem stop the oscillator, and wait until it has stopped (bit 5)
4070 r0=1:r1=3:gosub 200:h=b(3) and 128:rem keep trim sign
4080 b(1)=b(1) and 127:r1=1:gosub 300
4090 r0=4:r1=4:for j=1 to 50:gosub 200:if b(4) and 32 then next
4100 rem set time in 24h mode, and start with the seconds
4110 v=mi:gosub 420:b(2)=v:v=hh:gosub 420:b(3)=v or h
4120 b(0)=0:v=se:gosub 420:b(1)=v:r0=0:r1=3:gosub 300
4130 b(1)=v or 128:r0=1:r1=1:gosub 300
4140 return
4200 print "  not a valid time":goto 4000

5000 rem ******** make sure that the clock is running
5005 rem st (reg 1 bit 7) only requests the oscillator to run,
5010 rem oscrun (reg 4 bit 5) shows that it really does
5015 r0=1:r1=4:gosub 200:tr=0
5020 rem enable battery backup
5025 if (b(4) and 8)=0 then b(4)=(b(4) and 7) or 8:r0=4:gosub 300
5030 if (b(1) and 128)=0 then 5050
5035 gosub 5200:if f=0 then 5050
5040 gosub 5300:if f then return
5045 if tr then 5100
5050 print "{down}  starting the clock ...":tr=1
5055 rem control register: crystal, no alarms, 1 hz output
5060 b(8)=64:r0=8:r1=8:gosub 300
5065 rem clear st, then set it again
5070 r0=1:r1=1:gosub 200:b(1)=b(1) and 127:gosub 300
5075 t=ti+10
5076 if ti<t then 5076
5080 b(1)=b(1) or 128:r0=1:r1=1:gosub 300
5085 gosub 5200:if f then 5040
5100 rem **** does not run
5110 print "{down}  the clock does not run!"
5120 print "  registers 0-8:":print "  ";
5130 r0=0:r1=7:gosub 200:r0=8:r1=8:gosub 200
5140 for k=0 to 8:print mid$(str$(b(k)),2);" ";:next:print
5150 print "{down}  press a key"
5160 get k$:if k$="" then 5160
5170 return
5200 rem **** wait up to 3s for oscrun, f=1 when running
5210 f=1:t=ti+180:r0=4:r1=4
5220 gosub 200:if b(4) and 32 then return
5230 if ti<t then 5220
5240 f=0:return
5300 rem **** wait up to 3s for the seconds to change, f=1 when ok
5310 f=1:t=ti+180:r0=1:r1=1:gosub 200:l=b(1)
5320 gosub 200:if b(1)<>l then return
5330 if ti<t then 5320
5340 f=0:return

5500 rem ******** enter up to 3 numbers, any separator
5510 rem out: c= number of values, v()= values
5520 e$="":print "{rvon} {rvof}{left}";
5530 get k$:if k$="" then 5530
5540 if k$=chr$(13) then print " ":goto 5600
5550 if k$<>chr$(20) then 5580
5560 if len(e$)=0 then 5530
5570 e$=left$(e$,len(e$)-1):print " {left}{left}{rvon} {rvof}{left}";:goto 5530
5580 if len(e$)>9 or k$<" " or k$>":" then 5530
5590 e$=e$+k$:print k$;"{rvon} {rvof}{left}";:goto 5530
5600 c=0:f=0:for k=0 to 3:v(k)=0:next
5610 if e$="" then return
5620 for k=1 to len(e$):v=asc(mid$(e$,k,1))-48
5630 if v>=0 and v<=9 then v(c)=v(c)*10+v:f=1:goto 5650
5640 if f then f=0:if c<3 then c=c+1
5650 next
5660 c=c+f:if c=0 then c=4
5670 return

6000 rem ******** show the clock
6010 print "{clr}";:for k=0 to 13:o(k)=-1:next:ls=-1
6020 y=4:x=12:p$=cl$:gosub 6900:x=26:gosub 6900
6030 y=14:x=10:p$=dt$:gosub 6900:x=20:gosub 6900
6040 y=22:x=20-7/cw:p$="{rvon}s{rvof} set   {rvon}q{rvof} quit":gosub 6900
6100 rem **** main loop: wait for the next second
6110 r0=1:r1=1:gosub 200:if b(1)<>ls then 6200
6120 get k$:if k$="" then 6110
6130 if k$="s" then 2000
6140 if k$="q" then print "{clr}";:goto 7100
6150 goto 6110
6200 rem **** new second, get and show all digits
6210 gosub 500:ls=b(1)
6220 v=hh:k=0:gosub 6800:v=mi:k=2:gosub 6800:v=se:k=4:gosub 6800
6230 v=dd:k=6:gosub 6800:v=mm:k=8:gosub 6800
6240 n(10)=2:n(11)=0:v=yy:k=12:gosub 6800
6250 y=4:for j=0 to 5
6260 if n(j)<>o(j) then o(j)=n(j):x=x(j):p$=b$(n(j)):gosub 6900
6270 next
6280 if n(6)=o(6) and n(7)=o(7) and n(9)=o(9) and n(13)=o(13) then 6120
6290 y=14:for j=6 to 13
6300 if n(j)<>o(j) then o(j)=n(j):x=x(j):p$=s$(n(j)):gosub 6900
6310 next
6320 gosub 700:y=12:x=20-5/cw:p$=wd$(w):gosub 6900
6330 goto 6120

6800 rem **** split v into digits n(k), n(k+1)
6810 if v>99 then v=v-100
6815 h=int(v/10):n(k)=h:n(k+1)=v-10*h:return

6900 rem **** print p$ at column x (0-39, scaled to screen width), row y
6910 print "{home}";left$(dn$,y);left$(rt$,x*cw+cw-1);p$;:return

7000 rem **** print v with two digits
7010 print right$("0"+mid$(str$(v),2),2);:return

7100 rem ******** end, restore speed and character set
7105 poke 59395,sp
7110 if cm and 2 then print chr$(14);
7120 end

8000 rem ******** init tables (reads all data in line order)
8005 rem c$(m): block character with 2x2 pixels, m= bit mask
8010 rem 8= upper left, 4= upper right, 2= lower left, 1= lower right
8015 rem f(m) is set when the character needs to be reversed
8020 rem w$(m) is the same, but as printable string with rvs on/off,
8025 rem and with 80 columns doubled in width
8030 ro$="{rvon}":rf$="{rvof}"
8035 for k=0 to 15:read a:c$(k)=chr$(a and 255):f(k)=a>255:next
8040 data 32,172,187,162,188,417,447,446,190,191,161,444,418,443,428,416
8045 for k=0 to 15:p$="":l=k:r=k:if cw=2 then l=(k and 10)*1.5:r=(k and 5)*3
8050 if f(l) then p$=ro$
8051 p$=p$+c$(l):if cw=1 then 8054
8052 if f(l)<>f(r) then if f(r) then p$=p$+ro$
8053 if f(l)<>f(r) then if f(l) then p$=p$+rf$
8054 if cw=2 then p$=p$+c$(r)
8055 if f(r) then p$=p$+rf$
8056 w$(k)=p$:next
8060 rem columns of the digits
8070 for k=0 to 13:read x(k):next
8080 data 0,6,14,20,28,34, 2,6,12,16,22,26,30,34
8090 for k=0 to 6:read wd$(k):next
8100 data "  sunday  ","  monday  "," tuesday  ","wednesday "
8110 data " thursday ","  friday  "," saturday "
8120 rem machine language
8130 s=0:a=ml
8140 read v:if v>=0 then poke a,v:a=a+1:s=s+v:goto 8140
8150 read v:if v<>s then print "error in data lines":end
8160 poke pb,dv
8170 rem strings for cursor movement and the large characters
8180 dn$="":rt$="":for k=1 to 24:dn$=dn$+"{down}":next
8190 for k=1 to 79:rt$=rt$+"{rght}":next
8200 for d=0 to 9:read e$:nc=5:nr=7:gosub 8300:b$(d)=p$
8210 read e$:nc=3:nr=5:gosub 8300:s$(d)=p$:print ".";:next
8220 e$="aapapaa":nc=1:nr=7:gosub 8300:cl$=p$
8230 e$="aaaap":nr=5:gosub 8300:dt$=p$
8240 return

8300 rem **** build p$ from e$, with nc columns and nr rows
8310 rem one letter per character: a= mask 0 to p= mask 15
8320 p$="":lf$="{down}":for k=1 to nc*cw:lf$=lf$+"{left}":next
8330 k=1:for r=1 to nr:for c=1 to nc
8340 p$=p$+w$(asc(mid$(e$,k,1))-65):k=k+1:next
8350 if r<nr then p$=p$+lf$
8360 next:return

9000 rem ******** machine language: transfer cnt bytes from/to buf
9002 rem 720 spi device, 721 command (19 read, 18 write)
9004 rem 722 first register, 723 cnt, 724 buf
9005 rem      php:sei:lda#$0f:sta$e808:lda#$ff:jsr xf  (flush spi)
9006 rem      lda#7:sta$e808:lda dev:sta$e808          (select)
9007 rem      lda cmd:jsr xf:lda reg:jsr xf:ldx#0
9008 rem lp   lda buf,x:jsr xf:sta buf,x:inx:cpx cnt:bne lp
9009 rem      lda#7:sta$e808:plp:rts                   (deselect)
9010 rem xf   sta$e809:ldy#8:dl dey:bne dl
9011 rem wl   bit$e808:bmi wl:lda$e80a:rts
9020 data 8,120,169,15,141,8,232,169,255,32,181,2
9030 data 169,7,141,8,232,173,208,2,141,8,232,173
9040 data 209,2,32,181,2,173,210,2,32,181,2,162
9050 data 0,189,212,2,32,181,2,157,212,2,232,236
9060 data 211,2,208,241,169,7,141,8,232,40,96,141
9070 data 9,232,160,8,136,208,253,44,8,232,48,251
9080 data 173,10,232,96
9090 data -1,9067
9200 rem digits 0-9: large (5x7), small (3x5)
9210 data "hppplpomnppkafppkafppkafppldhpnpppo","hplpappappapnpo"
9220 data "abhkaappkaaapkaaapkaaapkaaapkafpppk","dhaapaapaapafpp"
9230 data "hppplmmmnpaaafphpppopkaaapldddnpppo","hplaaphpopaanpo"
9240 data "hppplmmmnpaaafppppppaaafpdddhpnpppo","hplaappppaapnpo"
9250 data "pkafppkafppkafpnppppaaafpaaafpaaafp","pappapnppaapaap"
9260 data "hppplpommmpkaaanppplaaafpdddhpnpppo","hplpaanplaapnpo"
9270 data "hppplpommmpkaaapppplpkafppldhpnpppo","hplpaapplpapnpo"
9280 data "pppplmmmnpaaafpaaafpaaafpaaafpaaafp","pplaapaapaapaap"
9290 data "hppplpomnppkafpppppppkafppldhpnpppo","hplpapppppapnpo"
9300 data "hppplpomnppkafpnppppaaafpdddhpnpppo","hplpapnppaapnpo"
