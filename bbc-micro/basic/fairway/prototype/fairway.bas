   10 REM Fairway, prototype: one route, two players, one ball
   20 MODE 1
   30 VDU 19,0,6,0,0,0
   40 VDU 19,1,7,0,0,0
   50 VDU 19,2,4,0,0,0
   60 VDU 19,3,0,0,0,0
   70 one%=0:two%=0:first%=RND(2)
   80 REPEAT
   90 PROCbidding
  100 PROCroute
  110 IF won% THEN winner%=bidder% ELSE winner%=3-bidder%
  120 IF winner%=1 THEN one%=one%+1 ELSE two%=two%+1
  130 PROCresult
  140 first%=3-first%
  150 UNTIL FALSE
  160 DEF PROCbidding
  170 LOCAL s%,b%,who%
  180 VDU 23,1,1;0;0;0;
  190 CLS:k=1/3:oy=560
  200 FOR s%=0 TO 2:ox=s%*1280/3:PROCland(s%):NEXT
  210 GCOL 0,3
  220 MOVE 33,540:DRAW 33,700
  230 MOVE 33,520:DRAW 273,520:MOVE 33,512:DRAW 33,528:MOVE 273,512:DRAW 273,528
  240 PRINT TAB(10,1);"ONE BALL, ONE MILL"
  250 PRINT TAB(0,3);"Player 1: ";one%;TAB(28,3);"Player 2: ";two%
  260 PRINT TAB(9,15);"Full strength: about 200 yards"
  270 PRINT TAB(0,18);"Three strokes for the lowest bidder,"
  280 PRINT "then one for the other player."
  290 who%=first%:bid%=0
  300 REPEAT
  310 PRINT TAB(0,22+who%);"Player ";who%;SPC(30)
  320 IF bid%=0 THEN PRINT TAB(0,21);"How many strokes to reach the mill?" ELSE PRINT TAB(0,21);"Fewer than ";bid%;"? RETURN lets them play. "
  330 PRINT TAB(9,22+who%);
  340 INPUT b%
  350 IF bid%=0 AND (b%<1 OR b%>20) THEN b%=-1
  360 IF bid%>0 AND (b%<0 OR b%>=bid%) THEN b%=-1
  370 IF b%>0 THEN bid%=b%:bidder%=who%
  380 IF b%>=0 THEN who%=3-who%
  390 UNTIL b%=0 OR bid%=1
  400 VDU 23,1,0;0;0;0;
  410 PROCwipe(26,"Player "+STR$(bidder%)+" must do it in "+STR$(bid%)+".")
  420 PROCwipe(28,"Press SPACE")
  430 PROCspace
  440 ENDPROC
  450 DEF PROCroute
  460 LOCAL n%
  470 k=1:ox=0:oy=0
  480 x=100:y=300:pit%=FALSE:won%=FALSE:n%=0
  490 REPEAT
  500 n%=n%+1
  510 PROCstroke(bidder%,1,bid%-n%+1,n%)
  520 IF NOT won% AND n% MOD 3=0 AND n%<bid% THEN PROCstroke(3-bidder%,-1,bid%-n%,n%)
  530 UNTIL won% OR n%=bid%
  540 ENDPROC
  550 DEF PROCstroke(who%,way%,left%,n%)
  560 LOCAL g%,p%,angle%,reach
  570 wind%=RND(9)-5
  580 s%=x DIV 1280
  590 PROCview
  600 PROCball
  610 PRINT TAB(0,0);"Player ";who%;"'s stroke";TAB(24,0);"Strokes left:";left%
  620 PRINT TAB(0,1);"To the mill: ";INT((3640-x)/4);" yards";TAB(24,1);"Wind: ";FNwind
  630 IF way%=1 THEN PRINT TAB(0,2);FNsoon(n%,left%) ELSE PRINT TAB(0,2);"Spoil it for player ";bidder%;"!"
  640 IF pit% THEN PRINT TAB(0,3);"In a pit: half strength"
  650 COLOUR 129
  660 REPEAT
  670 PROCaim(way%)
  680 PROCwipe(26,"1 to 8: hit it at 10 to 80 degrees")
  690 PROCwipe(27,"SPACE: turn round")
  700 g%=GET-48
  710 IF g%=-16 THEN way%=-way%
  720 UNTIL g%>0 AND g%<9
  730 angle%=g%*10
  740 PROCwipe(26,STR$(angle%)+" degrees. Any key to hit it.")
  750 PROCwipe(27,"")
  760 p%=FNbar
  770 reach=18+p%*18
  780 IF pit% THEN reach=reach/2
  790 SOUND 0,-12,4,2
  800 PROCaim(0)
  810 IF pit% THEN GCOL 0,3 ELSE GCOL 0,0
  820 MOVE x-s%*1280-8,y:MOVE x-s%*1280+8,y
  830 PLOT 85,x-s%*1280-8,y+16:PLOT 85,x-s%*1280+8,y+16
  840 IF pit% THEN y=304
  850 PROCfly(way%*SQR(reach/2)*COS(RAD(angle%)),SQR(reach/2)*SIN(RAD(angle%)))
  860 COLOUR 128
  870 ENDPROC
  880 DEF PROCfly(u,v)
  890 LOCAL c%
  900 y=y+8
  910 REPEAT
  920 x=x+u:y=y+v
  930 u=u+wind%*.02:v=v-.5
  940 PROCedge
  950 c%=0
  960 IF y<850 THEN c%=POINT(x-s%*1280,y)
  970 IF c%=0 AND y<980 THEN GCOL 0,3:PLOT 69,x-s%*1280,y
  980 UNTIL c%>0
  990 PROCsettle
 1000 IF c%=1 THEN SOUND 0,-8,5,1
 1010 IF c%=2 THEN SOUND 1,-12,180,2
 1020 REPEAT
 1030 IF c%=1 THEN u=u*.75 ELSE u=u*.96
 1040 IF c%<3 THEN x=x+u:PROCedge:PROCsettle:GCOL 0,3:PLOT 69,x-s%*1280,y+4
 1050 UNTIL c%=3 OR ABS(u)<1
 1060 won%=c%=3 AND ABS(x-3640)<60
 1070 pit%=c%=3 AND NOT won%
 1080 IF pit% THEN y=236:SOUND 1,-14,10,8
 1090 IF won% THEN SOUND 1,-14,120,6:SOUND 1,-14,148,12
 1100 PROCball
 1110 IF pit% THEN PROCwipe(26,"Into the pit!")
 1120 PROCpause(120)
 1130 ENDPROC
 1140 DEF PROCsettle
 1150 LOCAL d%
 1160 REPEAT
 1170 d%=POINT(x-s%*1280,y)
 1180 IF d%>0 THEN c%=d%:y=y+4
 1190 UNTIL d%<1 OR c%=3
 1200 REPEAT
 1210 d%=POINT(x-s%*1280,y-4)
 1220 IF d%=0 THEN y=y-4 ELSE c%=d%
 1230 UNTIL d%<>0
 1240 ENDPROC
 1250 DEF PROCedge
 1260 IF x<20 THEN x=20:u=0
 1270 IF x>3820 THEN x=3820:u=0
 1280 IF x DIV 1280<>s% THEN s%=x DIV 1280:PROCview
 1290 ENDPROC
 1300 DEF PROCview
 1310 COLOUR 128:CLS
 1320 PROCland(s%)
 1330 ENDPROC
 1340 DEF PROCball
 1350 LOCAL b%
 1360 b%=x-s%*1280
 1370 IF POINT(b%,y-8)=3 THEN GCOL 0,1 ELSE GCOL 0,3
 1380 MOVE b%-8,y:MOVE b%+8,y:PLOT 85,b%-8,y+16:PLOT 85,b%+8,y+16
 1390 ENDPROC
 1400 DEF PROCaim(way%)
 1410 LOCAL b%,a%,h%
 1420 b%=x-s%*1280:h%=y+96
 1430 IF pit% THEN h%=396
 1440 FOR a%=-1 TO 1 STEP 2
 1450 IF a%=way% THEN GCOL 0,3 ELSE GCOL 0,0
 1460 MOVE b%+a%*24,h%:DRAW b%+a%*88,h%
 1470 DRAW b%+a%*68,h%+12:MOVE b%+a%*88,h%:DRAW b%+a%*68,h%-12
 1480 NEXT
 1490 ENDPROC
 1500 DEF PROCland(s%)
 1510 PROCbox(1,0,0,1280,300)
 1520 IF s%=0 THEN PROChill(300,260,80):PROCice(600,320):PROCpit(1060,120)
 1530 IF s%=1 THEN PROCpit(260,160):PROChill(480,360,130):PROCice(940,240)
 1540 IF s%=2 THEN PROCpit(60,140):PROCice(330,260):PROCpit(720,120):PROCmill(1080)
 1550 ENDPROC
 1560 DEF PROCbox(c%,x%,y%,w%,h%)
 1570 GCOL 0,c%
 1580 MOVE FNx(x%),FNy(y%):MOVE FNx(x%+w%),FNy(y%)
 1590 PLOT 85,FNx(x%),FNy(y%+h%):PLOT 85,FNx(x%+w%),FNy(y%+h%)
 1600 ENDPROC
 1610 DEF PROChill(x%,w%,h%)
 1620 GCOL 0,1
 1630 MOVE FNx(x%),FNy(300):MOVE FNx(x%+w%),FNy(300)
 1640 PLOT 85,FNx(x%+w%/2),FNy(300+h%)
 1650 ENDPROC
 1660 DEF PROCice(x%,w%)
 1670 PROCbox(2,x%,276,w%,24)
 1680 ENDPROC
 1690 DEF PROCpit(x%,w%)
 1700 PROCbox(3,x%,230,w%,70)
 1710 ENDPROC
 1720 DEF PROCmill(x%)
 1730 PROCbox(3,x%-36,300,72,170)
 1740 MOVE FNx(x%-50),FNy(470):MOVE FNx(x%+50),FNy(470):PLOT 85,FNx(x%),FNy(520)
 1750 MOVE FNx(x%-90),FNy(400):DRAW FNx(x%+90),FNy(580)
 1760 MOVE FNx(x%-90),FNy(580):DRAW FNx(x%+90),FNy(400)
 1770 ENDPROC
 1780 DEF FNx(x%)=ox+x%*k
 1790 DEF FNy(y%)=oy+y%*k
 1800 DEF FNwind
 1810 IF wind%=0 THEN ="none"
 1820 IF wind%>0 THEN =STRING$(wind%,">")
 1830 =STRING$(-wind%,"<")
 1840 DEF FNsoon(n%,left%)
 1850 IF left%=1 THEN ="The last stroke!"
 1860 IF n% MOD 3=0 THEN ="Player "+STR$(3-bidder%)+" hits it next: take care"
 1870 ="Player "+STR$(3-bidder%)+" hits it after "+STR$(4-n% MOD 3-1)+" more"
 1880 DEF FNbar
 1890 LOCAL p%,step%,key%
 1900 step%=1
 1910 PRINT TAB(0,30);"0";TAB(33,30);"full";
 1920 *FX 15,1
 1930 REPEAT
 1940 IF step%=1 THEN COLOUR 131 ELSE COLOUR 129
 1950 PRINT TAB(p%,29);" ";
 1960 p%=p%+step%
 1970 IF p%=0 OR p%=38 THEN step%=-step%
 1980 key%=INKEY(3)
 1990 UNTIL key%<>-1
 2000 COLOUR 129
 2010 =p%
 2020 DEF PROCwipe(r%,m$)
 2030 PRINT TAB(0,r%);m$;SPC(39-LEN(m$));
 2040 ENDPROC
 2050 DEF PROCspace
 2060 *FX 15,1
 2070 REPEAT UNTIL GET=32
 2080 ENDPROC
 2090 DEF PROCpause(t%)
 2100 t%=TIME+t%
 2110 REPEAT UNTIL TIME>=t%
 2120 ENDPROC
 2130 DEF PROCresult
 2140 COLOUR 129
 2150 IF won% THEN PROCwipe(26,"Player "+STR$(bidder%)+" kept the bid!") ELSE PROCwipe(26,"Out of strokes: player "+STR$(3-bidder%)+" wins.")
 2160 PROCwipe(27,""):PROCwipe(29,""):PROCwipe(30,"")
 2170 PROCwipe(28,"Press SPACE for another")
 2180 PROCspace
 2190 COLOUR 128
 2200 ENDPROC
