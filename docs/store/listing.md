# Play Store page

Paste into Play Console after a last read. The release notes are in `release-notes/`, one file for each version.

## Text

**App name** (30 characters or less)

```
Ludo - Classic Board Game
```

**Short description** (80 characters or less)

```
Classic Ludo for 1 to 4 players, with friends online, on one phone or with bots
```

**Full description** (4000 characters or less)

```
Ludo, the board game we all grew up with, now on your phone. Roll the die, cut tokens and race all four of yours home.

PLAY YOUR WAY
• Play online with your friends
• Play alone against 3 bots
• Play with 2, 3 or 4 people, passing one phone around
• Bots take the empty seats
• Pick your own color

PLAY ONLINE WITH FRIENDS
• Make a game and share the link or the 6 digit code
• Only people with your code can join, so there are no strangers
• No chat
• Other players see your player name
• Sign in with Google Play Games to keep your name on a new phone, or play as a guest

CLASSIC RULES
• Roll a 6 to bring a token out
• Cut another player's token to send it back, and roll again
• Stay safe on the star squares and the start squares
• Roll the exact number to reach home, and roll again
• Three 6s in a row and the turn is lost
• Bring all four tokens home first to win
• The others play on for 2nd and 3rd place

FAIR FOR EVERYONE
• Every number on the die has the same chance
• Bots roll the same die as you, and pick their moves at random

EASY TO PLAY
• A clear board and big tokens
• A 3D die that rolls with a real dice sound
• Simple words
• Light and dark theme
• Sound and vibration you can turn off
• Leave any time and continue your game later

Pick your color, roll the die and start playing.
```

## Setup in Play Console

| Field               | Value                                    |
| ------------------- | ---------------------------------------- |
| App or game         | Game                                     |
| Category            | Board                                    |
| Free or paid        | Free                                     |
| Contact email       | dev@harrsh.com                           |
| Website             | <https://ludo.harrsh.com>                |
| Privacy policy      | <https://ludo.harrsh.com/privacy>        |
| Delete account page | <https://ludo.harrsh.com/delete-profile> |

## App content forms

All under **Monitor and improve > Policy and programs > App content**. Change them before an update adds ads or uses more data.

### Data safety

The labels in Play Console may differ a little.

- Collects or shares data: yes. Encrypted in transit: yes. Users can ask to delete data: yes.
- Account creation: an account of our own with no password (a guest profile), and sign in through Google Play Games ("Other", not a user name and password).
- Delete account address: <https://ludo.harrsh.com/delete-profile>
- Deleting some data with the account kept: no, as that page deletes the whole profile.

| Data type                                             | What it is                                       | Collected | Shared | Required | Why                                   |
| ----------------------------------------------------- | ------------------------------------------------ | --------- | ------ | -------- | ------------------------------------- |
| Personal info > Name                                  | The player name, which may be the Play Games one | Yes       | No     | Optional | App functionality, account management |
| Personal info > User IDs                              | Play Games player ID, our profile ID             | Yes       | No     | Required | App functionality, account management |
| App activity > Other actions                          | Online games: rolls, moves, the board            | Yes       | No     | Optional | App functionality                     |
| App info and performance > Diagnostics                | By the Play Games library and Play Integrity     | Yes       | No     | Required | Analytics, fraud prevention           |
| App info and performance > Other app performance data | By the Play Games library                        | Yes       | No     | Required | Analytics                             |
| Device or other IDs                                   | Play Integrity: proof that the phone is real     | Yes       | No     | Optional | Fraud prevention, security            |
| App activity > Installed apps                         | Play Integrity: apps that see or cover the app   | Yes       | No     | Optional | Fraud prevention, security            |

Why these answers:

- "Required" is for what Google Play Games gathers once the game starts, with no switch in the game. Google's list: [Play Games data](https://developer.android.com/games/pgs/data-collection). Google names the data but not the form's types, so the types above are our reading of it.
- Not shared: players see each other's names because they asked to play together, and our providers work for us. Both are outside "sharing" ([Data safety](https://support.google.com/googleplay/android-developer/answer/10787469)).
- Play Integrity is optional, as it is asked only for online play and profile delete. [Google's list](https://developer.android.com/google/play/integrity/terms) names the data but not the form's types, so these types are our reading of it.
- No location: the IP address is kept in records and is not used to find where a person is.

### The other forms

- **Ads:** no. The strip at the bottom only says "Ad Space", with no ad SDK.
- **App access:** all of it is open. No login or test account is needed: online play works as a guest.
- **Target audience:** 13-15, 16-17, and 18 and over (user choice). No group under 13. Google may still treat 13 to 17 as children in some countries.
- **Content rating:** a board game: no violence, no gambling, nothing bought. Players can interact: yes, in private games. They see each other's player names, and there is no chat.
- **Trader status:** every developer account must declare it by 1 February 2027, under **Manage account > Account details > About you** ([Google](https://support.google.com/googleplay/android-developer/answer/17594752)). A trader's address and phone number are shown to the public.

## Images

The icon and the images are written by `flutter test tool/store_images_test.dart` in `mobile/`.

| Play Console field | Files                        |
| ------------------ | ---------------------------- |
| App icon           | `icon-512.png`               |
| Feature graphic    | `images/feature-graphic.jpg` |
| Phone screenshots  | `images/phone/`              |

A preview video is optional and not made.

## Sources

- [Account deletion rule](https://support.google.com/googleplay/android-developer/answer/13327111)
- [Target audience](https://support.google.com/googleplay/android-developer/answer/9867159)
- [Content rating](https://support.google.com/googleplay/android-developer/answer/9859655)
