10 poke 53280,0:poke 53281,0
20 print chr$(27);"8";
30 print "{clr}";chr$(14)
40 print "{yel}                            C H U C K - A - L U C K"
50 print
60 print "{grn}    Three dice tumble in a wire cage. Bet on what they will show, then roll."
70 print "    You start with 100 chips. The game ends when you are broke or you quit."
80 print
90 print "{cyn}    Key     Bet            Wins when                          Pays"
100 print "{lgrn}    1-6     A number       It shows on one, two or three dice 1:1, 2:1, 10:1"
110 print "    H       High           Total 11 or more, but not a triple 1:1"
120 print "    L       Low            Total 10 or less, but not a triple 1:1"
130 print "    F       Field          Total under 8 or over 12           1:1"
140 print "    T       Any triple     All three dice the same            30:1"
150 print
160 print "{grn}    Each press of a bet's key puts a chip on it. C picks the chip size (1, 5,"
170 print "    10 or 25), X takes the chips back, A bets the last roll's bets again and"
180 print "    Return rolls. A winning bet gets its chips back with what it won."
190 print "    M turns the music on or off, and Q quits."
200 print
210 print "    Chuck-a-luck is written using the {pur}Pascal65{grn} compiler. For more"
220 print "    information about Pascal65 or to see the Pascal source for"
230 print "    Chuck-a-luck, please see https://github.com/kenschenke/pascal65"
300 print "{wht}"
310 print "                            Press a key to continue"
320 getkey a$
330 print "{wht}";chr$(142)
340 dload"chuckaluck"
