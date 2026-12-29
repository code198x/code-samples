   10REM Fairway, prototype: version 2: one route, one ball, a rival
   20MODE 1
   30VDU 19,0,6,0,0,0
   40VDU 19,1,7,0,0,0
   50VDU 19,2,4,0,0,0
   60VDU 19,3,0,0,0,0
   70DIM o%(3),q%(4)
   80o%(1)=510:o%(2)=2850:o%(3)=1840
   90q%(1)=1050:q%(2)=1540:q%(3)=2410:q%(4)=3380
  100PRINT TAB(9,10);"ONE BALL, ONE MILL"
  110PRINT TAB(9,14);"1  Play the Micro"
  120PRINT TAB(9,16);"2  Two players"
  130REPEAT solo%=GET-48:UNTIL solo%=1 OR solo%=2
  140solo%=solo%=1
  150n%=RND(-TIME)
  160m$=STRING$(40," ")
  170one%=0:two%=0:first%=RND(2)
  180REPEAT
  190PROCbidding
  200PROCroute
  210IF won% THEN winner%=bidder% ELSE winner%=3-bidder%
  220IF winner%=1 THEN one%=one%+1 ELSE two%=two%+1
  230PROCresult
  240first%=3-first%
  250UNTIL FALSE
  260DEF PROCbidding
  270LOCAL s%,b%,who%
  280VDU 23,1,1;0;0;0;
  290CLS:k=1/3:oy=560
  300FOR s%=0 TO 2:ox=s%*1280/3:PROCland(s%):NEXT
  310GCOL 0,3
  320MOVE 33,540:DRAW 33,700
  330MOVE 33,520:DRAW 273,520:MOVE 33,512:DRAW 33,528:MOVE 273,512:DRAW 273,528
  340PRINT TAB(10,1);"ONE BALL, ONE MILL"
  350need%=6+RND(3)
  360PRINT TAB(0,3);FNname(1);": ";one%;TAB(28,3);FNname(2);": ";two%
  370PRINT TAB(9,15);"Full strength: about 200 yards"
  380PRINT TAB(0,18);"Three strokes for the lowest bidder,"
  390PRINT "then one for the other player."
  400who%=first%:bid%=0
  410REPEAT
  420PRINT TAB(0,22+who%);FNname(who%);SPC(30)
  430IF bid%=0 THEN PRINT TAB(0,21);"How many strokes to reach the mill?" ELSE PRINT TAB(0,21);"Fewer than ";bid%;"? RETURN lets them play. "
  440PRINT TAB(9,22+who%);
  450IF FNcomp(who%) THEN PROCbid ELSE INPUT b%
  460IF bid%=0 AND (b%<1 OR b%>20) THEN b%=-1
  470IF bid%>0 AND (b%<0 OR b%>=bid%) THEN b%=-1
  480IF b%>0 THEN bid%=b%:bidder%=who%
  490IF b%>=0 THEN who%=3-who%
  500UNTIL b%=0 OR bid%=1
  510VDU 23,1,0;0;0;0;
  520PROCwipe(26,FNname(bidder%)+" must do it in "+STR$(bid%)+".")
  530PROCwipe(28,"Press SPACE")
  540PROCspace
  550ENDPROC
  560DEF PROCroute
  570LOCAL n%
  580k=1:ox=0:oy=0
  590x=100:y=300:pit%=FALSE:won%=FALSE:n%=0
  600REPEAT
  610n%=n%+1
  620PROCstroke(bidder%,1,bid%-n%+1,n%)
  630IF NOT won% AND n% MOD 3=0 AND n%<bid% THEN PROCstroke(3-bidder%,-1,bid%-n%,n%)
  640UNTIL won% OR n%=bid%
  650ENDPROC
  660DEF PROCstroke(who%,way%,left%,n%)
  670LOCAL g%,p%,angle%,reach
  680wind%=RND(9)-5
  690s%=x DIV 1280
  700PROCview
  710PROCball
  720PRINT TAB(0,0);FNof(who%);" stroke";TAB(24,0);"Strokes left:";left%
  730PRINT TAB(0,1);"To the mill: ";INT((3640-x)/4);" yards";TAB(24,1);"Wind: ";FNwind
  740IF way%=1 THEN PRINT TAB(0,2);FNsoon(n%,left%) ELSE PRINT TAB(0,2);"Leave it somewhere awkward!"
  750IF pit% THEN PRINT TAB(0,3);"In a pit: only 5 to 8 get out"
  760COLOUR 129
  770PROCaim(way%)
  780IF FNcomp(who%) THEN PROCwipe(26,"The Micro is thinking"):PROCthink(way%) ELSE PROCchoose
  790angle%=g%*10
  800PROCwipe(26,STR$(angle%)+" degrees.")
  810IF NOT FNcomp(who%) THEN PRINT TAB(12,26);"Any key to hit it."
  820PROCwipe(27,"")
  830p%=FNbar
  840reach=18+p%*18
  850IF pit% THEN reach=reach*.75
  860SOUND 0,-12,4,2
  870PROCaim(way%)
  880IF pit% THEN GCOL 0,3 ELSE GCOL 0,0
  890MOVE x-s%*1280-8,y:MOVE x-s%*1280+8,y
  900PLOT 85,x-s%*1280-8,y+16:PLOT 85,x-s%*1280+8,y+16
  910IF pit% THEN y=304
  920PROCfly(way%*SQR(reach/2)*COS(RAD(angle%)),SQR(reach/2)*SIN(RAD(angle%)))
  930COLOUR 128
  940ENDPROC
  950DEF PROCfly(u,v)
  960LOCAL c%
  970y=y+8
  980REPEAT
  990x=x+u:y=y+v
 1000u=u+wind%*.02:v=v-.5
 1010PROCedge
 1020c%=0
 1030IF y<850 THEN c%=POINT(x-s%*1280,y)
 1040IF c%=2 AND y>304 THEN c%=0
 1050IF c%=3 THEN IF y>=304 OR POINT(x-s%*1280,y+24)=3 THEN PROCbump:c%=0
 1060IF c%=0 AND y<880 THEN GCOL 0,2:PLOT 69,x-s%*1280,y
 1070UNTIL c%>0 OR won%
 1080IF NOT won% THEN PROCroll
 1090IF won% THEN SOUND 1,-14,120,6:SOUND 1,-14,148,12
 1100PROCball
 1110IF pit% THEN PROCwipe(26,"Into the pit!")
 1120PROCpause(120)
 1130ENDPROC
 1140DEF PROCroll
 1150PROCsettle
 1160IF c%=1 THEN SOUND 0,-8,5,1
 1170IF c%=2 THEN SOUND 1,-12,180,2
 1180REPEAT
 1190IF c%=1 THEN u=u*.75 ELSE u=u*.96
 1200IF c%<3 THEN x=x+u:PROCedge:IF POINT(x-s%*1280,y+24)=3 THEN PROCbump:u=0
 1210IF c%<3 AND NOT won% THEN PROCsettle:GCOL 0,2:PLOT 69,x-s%*1280,y+4
 1220UNTIL c%=3 OR won% OR ABS(u)<1
 1230pit%=c%=3 AND NOT won%
 1240IF pit% THEN y=236:SOUND 1,-14,10,8
 1250ENDPROC
 1260DEF PROCbump
 1270LOCAL d%
 1280IF ABS(x-3640)<100 THEN won%=TRUE:ENDPROC
 1290SOUND 0,-12,6,3
 1300d%=SGN(u):IF d%=0 THEN d%=1
 1310IF y<308 THEN y=308
 1320REPEAT x=x-d%*8:UNTIL POINT(x-s%*1280,y)<>3
 1330x=x-d%*12:u=-u*.2:v=0
 1340ENDPROC
 1350DEF PROCsettle
 1360LOCAL d%
 1370REPEAT
 1380d%=POINT(x-s%*1280,y)
 1390IF d%>0 THEN c%=d%:y=y+4
 1400UNTIL d%<1 OR c%=3
 1410REPEAT
 1420d%=POINT(x-s%*1280,y-4)
 1430IF d%=0 THEN y=y-4 ELSE c%=d%
 1440UNTIL d%<>0
 1450ENDPROC
 1460DEF PROCedge
 1470IF x<20 THEN x=20:u=0
 1480IF x>3820 THEN x=3820:u=0
 1490IF x DIV 1280<>s% THEN s%=x DIV 1280:PROCview
 1500ENDPROC
 1510DEF PROCview
 1520COLOUR 128:CLS
 1530PROCland(s%)
 1540ENDPROC
 1550DEF PROCball
 1560LOCAL b%
 1570b%=x-s%*1280
 1580IF POINT(b%,y-8)=3 THEN GCOL 0,1 ELSE GCOL 0,3
 1590MOVE b%-8,y:MOVE b%+8,y:PLOT 85,b%-8,y+16:PLOT 85,b%+8,y+16
 1600ENDPROC
 1610DEF PROCaim(a%)
 1620LOCAL b%,h%
 1630b%=x-s%*1280:h%=y+96
 1640IF pit% THEN h%=396
 1650GCOL 3,3
 1660MOVE b%+a%*24,h%:DRAW b%+a%*88,h%
 1670MOVE b%+a%*64,h%+16:DRAW b%+a%*64,h%-16
 1680DRAW b%+a%*88,h%:DRAW b%+a%*64,h%+16
 1690ENDPROC
 1700DEF PROCchoose
 1710LOCAL m$
 1720m$="1 to 8":IF pit% THEN m$="5 to 8"
 1730PROCwipe(26,m$+": hit it at that many tens")
 1740PROCwipe(27,"of degrees. SPACE: turn round")
 1750REPEAT
 1760g%=GET-48
 1770IF g%=-16 THEN PROCaim(way%):way%=-way%:PROCaim(way%)
 1780UNTIL g%<9 AND (g%>4 OR g%>0 AND NOT pit%)
 1790t%=-1
 1800ENDPROC
 1810DEF PROCbid
 1820IF bid%=0 THEN b%=need%+2 ELSE b%=bid%-1
 1830IF b%<need% THEN b%=0
 1840PRINT "?";b%;
 1850PROCpause(100)
 1860ENDPROC
 1870DEF PROCthink(goal%)
 1880LOCAL a%,w%,n%,f%,best,sc,U,V,C,L,D
 1890f%=2:IF pit% THEN f%=6
 1900best=-1E9
 1910FOR w%=goal% TO 1 STEP 2
 1920FOR a%=f% TO 8 STEP 2
 1930cs=COS(RAD(a%*10)):sn=SIN(RAD(a%*10))
 1940FOR n%=37 TO 1 STEP -9+3*goal%
 1950V=SQR(9+n%*9):IF pit% THEN V=V*.87
 1960U=V*cs:V=V*sn
 1970C=4*w%*U*V+wind%*.16*V*V
 1980L=x+C+w%*3*U
 1990IF FNice(x+C) THEN L=L+w%*12*U
 2000sc=FNworth
 2010IF sc>best THEN best=sc:g%=a%:t%=n%:way2%=w%
 2020NEXT,,
 2030IF way2%<>way% THEN PROCaim(way%):way%=way2%:PROCaim(way%)
 2040t%=t%+RND(5)-3
 2050IF t%>38 THEN t%=38
 2060IF t%<1 THEN t%=1
 2070ENDPROC
 2080DEF FNworth
 2090LOCAL i%,bad%
 2100FOR i%=1 TO 3
 2110D=(o%(i%)-x)*w%
 2120IF D>0 AND D<ABS(L-x)+30 THEN D=D/U:D=V*D-D*D/4:IF (i%<3 AND D<145) OR (i%=3 AND D>55) THEN L=o%(i%)-w%*50
 2130IF L<o%(i%) AND L>o%(i%)-130 AND i%<3 THEN bad%=300
 2140NEXT
 2150FOR i%=1 TO 4
 2160IF ABS(L-q%(i%))<65 OR ABS(x+C-q%(i%))<55 THEN bad%=450:L=q%(i%)
 2170NEXT
 2180IF goal%=1 THEN =-ABS(3640-L)-bad%
 2190=bad%-L
 2200DEF FNice(z)=(z>640 AND z<900) OR (z>1980 AND z<2220) OR (z>2980 AND z<3180)
 2210DEF FNcomp(n%)=solo% AND n%=2
 2220DEF FNname(n%)
 2230IF NOT solo% THEN ="Player "+STR$(n%)
 2240IF n%=1 THEN ="You"
 2250="Micro"
 2260DEF FNof(n%)
 2270IF FNname(n%)="You" THEN ="Your"
 2280=FNname(n%)+"'s"
 2290DEF PROCland(s%)
 2300PROCbox(1,0,0,1280,300)
 2310IF s%=0 THEN PROCwood(480):PROCice(640,260):PROCpit(1000,100)
 2320IF s%=1 THEN PROCpit(200,120):PROCbox(3,520,372,80,330):PROCice(700,240):PROCpit(1080,100)
 2330IF s%=2 THEN PROCwood(260):PROCice(420,200):PROCpit(760,120):PROCmill(1080)
 2340ENDPROC
 2350DEF PROCbox(c%,x%,y%,w%,h%)
 2360GCOL 0,c%
 2370MOVE FNx(x%),FNy(y%):MOVE FNx(x%+w%),FNy(y%)
 2380PLOT 85,FNx(x%),FNy(y%+h%):PLOT 85,FNx(x%+w%),FNy(y%+h%)
 2390ENDPROC
 2400DEF PROCwood(x%)
 2410PROCbox(3,x%,300,60,90)
 2420MOVE FNx(x%-12),FNy(380):MOVE FNx(x%+72),FNy(380):PLOT 85,FNx(x%+30),FNy(430)
 2430ENDPROC
 2440DEF PROCice(x%,w%)
 2450PROCbox(2,x%,276,w%,24)
 2460ENDPROC
 2470DEF PROCpit(x%,w%)
 2480PROCbox(3,x%,230,w%,70)
 2490ENDPROC
 2500DEF PROCmill(x%)
 2510PROCbox(3,x%-36,300,72,170)
 2520MOVE FNx(x%-50),FNy(470):MOVE FNx(x%+50),FNy(470):PLOT 85,FNx(x%),FNy(520)
 2530MOVE FNx(x%-90),FNy(400):DRAW FNx(x%+90),FNy(580)
 2540MOVE FNx(x%-90),FNy(580):DRAW FNx(x%+90),FNy(400)
 2550ENDPROC
 2560DEF FNx(x%)=ox+x%*k
 2570DEF FNy(y%)=oy+y%*k
 2580DEF FNwind
 2590IF wind%=0 THEN ="none"
 2600IF wind%>0 THEN =STRING$(wind%,">")
 2610=STRING$(-wind%,"<")
 2620DEF FNsoon(n%,left%)
 2630IF left%=1 THEN ="The last stroke!"
 2640IF n% MOD 3=0 THEN =FNof(3-bidder%)+" go is next"
 2650=FNof(3-bidder%)+" go in "+STR$(4-n% MOD 3)+" strokes"
 2660DEF FNbar
 2670LOCAL p%,step%,key%
 2680step%=1
 2690PRINT TAB(0,30);"0";TAB(33,30);"full";
 2700*FX 15,1
 2710REPEAT
 2720IF step%=1 THEN COLOUR 131 ELSE COLOUR 129
 2730PRINT TAB(p%,29);" ";
 2740p%=p%+step%
 2750IF p%=0 OR p%=38 THEN step%=-step%
 2760key%=INKEY(3)
 2770UNTIL p%=t% OR (t%<0 AND key%<>-1)
 2780COLOUR 129
 2790=p%
 2800DEF PROCwipe(r%,m$)
 2810PRINT TAB(0,r%);m$;SPC(39-LEN(m$));
 2820ENDPROC
 2830DEF PROCspace
 2840*FX 15,1
 2850REPEAT UNTIL GET=32
 2860ENDPROC
 2870DEF PROCpause(t%)
 2880t%=TIME+t%
 2890REPEAT UNTIL TIME>=t%
 2900ENDPROC
 2910DEF PROCresult
 2920COLOUR 129
 2930IF won% THEN PROCwipe(26,FNname(bidder%)+" kept the bid!") ELSE PROCwipe(26,"Out of strokes. Route to "+FNname(3-bidder%)+".")
 2940PROCwipe(27,""):PROCwipe(29,""):PROCwipe(30,"")
 2950PROCwipe(28,"Press SPACE for another")
 2960PROCspace
 2970COLOUR 128
 2980ENDPROC
