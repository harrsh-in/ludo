# Game rules · owner confirmed

One rule set for online, offline and bot games. The rules follow the common game described in [Ludo on Wikipedia](https://en.wikipedia.org/wiki/Ludo), Rules section, accessed 14 December 2026. The only regional addition is the Indian star safe square from the same article. No other variations. Turn windows are in [turn timing](turns.md).

## Seats

- Every game has four seats and four colours. Turns go clockwise.
- Online: 2–4 humans. Bots fill the empty seats before the start.
- Offline: one human and three bots, or pass-and-play with 2–4 humans sharing one phone and bots in the empty seats. Two humans sit opposite, red and yellow; three are red, green and yellow. Red plays first.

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

- Dice are random and drawn the same way for every seat. A bot never sees future dice. It decides from the current die and the board everyone can see.
- A bot plays to win and should feel like a careful person, not a machine. It weighs each legal move by the points below, usually plays the best one and sometimes another reasonable one.
- One level in v1.x.
- A bot rolls and moves after a thinking pause that varies like a person's: short for an obvious move, longer when the choice is close, always well inside the window. Pause lengths are provisional: 0.7–1.5 s before a roll; before a move 0.5–0.9 s when only one move exists, 0.9–1.6 s when one move is clearly best, and 1.6–3.0 s when another move is within 8 points of the best. Tokens on the same place count as one move.

| ID | Bot choice |
|---|---|
| B1 | Never move onto an opponent block off a safe square, which sends its own token back to the yard, unless no other move exists. |
| B2 | Strongly prefer a capture. |
| B3 | Prefer taking a token home. |
| B4 | Prefer bringing a token out of the yard on a six. |
| B5 | Avoid leaving its tokens where an opponent 1–6 squares behind can hit them, more so the further a token has come. Landing on a safe square or in the home column is a small plus. |
| B6 | Otherwise advance the token furthest along. |
| B7 | Usually play the best move. Sometimes play another move that is nearly as good, but never one that skips a capture or breaks B1. Pick at random between equally good moves. |

Variations documented in the same article, such as a bonus roll for captures or for reaching home, are excluded.
