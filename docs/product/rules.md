# Game rules · owner confirmed

One rule set for online, offline and bot games. The rules follow the common game described in [Ludo on Wikipedia](https://en.wikipedia.org/wiki/Ludo), Rules section, accessed 14 December 2026. The only regional addition is the Indian star safe square from the same article. No other variations. Turn windows are in [turn timing](turns.md).

## Seats

- Every game has four seats and four colours. Turns go clockwise.
- Online: 2–4 humans. Bots fill the empty seats before the start.
- Offline: one human and three bots.

## Play

| ID | Rule |
|---|---|
| R1 | A token leaves the yard only on a six. It enters on its colour's start square. |
| R2 | A six gives another roll, also when no token can move with it and when its move takes a token home. On a third six in a row the player cannot move and the turn passes. |
| R3 | Landing on a single opponent token captures it. It goes back to its yard and needs a six to re-enter. A capture gives no extra roll. |
| R4 | Start squares, star squares and home columns are safe. Each star square is eight squares past a start square. No capture there and nothing is sent back there, even by a block. Different colours may share a safe square. |
| R5 | Two or more tokens of one colour on a square form a block. An opponent that lands on a block off a safe square is sent back to its yard. Tokens may pass over a block. |
| R6 | Tokens move clockwise and turn into their own home column. Reaching home needs the exact number. Reaching home gives no extra roll of its own. |
| R7 | With no legal move after a roll of 1–5, the turn passes. After a six with no legal move the player rolls again (R2). A single legal move still needs a tap. No automatic moves. |
| R8 | A missed move window ends the turn. A pending extra roll from a six is lost. |
| R9 | The first player with all four tokens home wins. Play continues until every place is settled. |

## Leaving and quitting

| ID | Rule |
|---|---|
| Q1 | Each missed roll or move window is one missed chance. Any accepted roll or move resets the count. |
| Q2 | Five missed chances in a row make the player a quitter. |
| Q3 | Leave asks for confirmation. Once confirmed the player is a quitter at once. |
| Q4 | A quitter's tokens leave the board. Their turns are skipped. Quitters take the last places, the earliest quitter last. Quitting is permanent for that game. |
| Q5 | A disconnect alone never makes a quitter and never hands the seat to a bot. Only Q2 or Q3 do. |
| Q6 | When every human has finished or quit, the game ends. Seats still playing then take the places after the finishers, ranked by the total progress of their tokens, higher first. Equal progress goes to the lower seat number. Quitters stay last (Q4). |

Offline games follow the same rules. Backgrounding or a phone call does not pause the clock.

## Bots

- Dice are random and drawn the same way for every seat. A bot never sees future dice.
- A bot plays to win, like a careful human: capture, reach safety, enter home, advance the leading token. It picks randomly between equally good moves.
- One level in v1.x. A bot acts after a short visible pause, well inside each window. The pause length is provisional.

Variations documented in the same article, such as a bonus roll for captures or for reaching home, are excluded.
