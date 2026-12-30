# Release guide for the owner

Everything here needs your account, your money or your decision, so nobody has done it for you. The game is private until you change that in step 6. Roblox's rules below were read in its documentation in December 2026; if a page looks different, trust the page.

## 1. Try V0.5 privately

Studio, File, Publish to Roblox. The game stays private. Play it on your phone: the Destroyer appears at stage 9, the Automaton at stage 14, and the headquarters has a new Boost Lab and Robux shop.

## 2. The six products (done on 2026-12-30)

| Pack | Contents | Price | Id |
|---|---|---|---|
| Coin Stack | 1,000 coins | 49 Robux | 3755932253 |
| Coin Sack | 3,500 coins | 129 Robux | 3755932997 |
| Coin Chest | 9,000 coins | 299 Robux | 3755933266 |
| Gem Pouch | 80 gems | 49 Robux | 3755933721 |
| Gem Case | 240 gems | 129 Robux | 3755933972 |
| Gem Vault | 600 gems | 299 Robux | 3755934306 |

You may see 39, 95 and 219 instead. That is Roblox's Managed Pricing, which is on by default: it lowers prices by region (never below 30% of yours) and may later test other prices. The shop always shows what the player really pays. To have fixed prices, switch it off per product in Monetization.

## 3. Real purchases are untested

No purchase with real Robux has been made, and that does not block the release. Everything up to Roblox's window and everything after its receipt was tested without spending anything. After the release:

- When the first sale appears in Monetization, look for messages from that player.
- If someone paid and got nothing: Roblox keeps repeating an open receipt when the player rejoins, so ask them to rejoin first.
- To stop sales at once, take the products off sale in Creator Hub. The shop then says "Unavailable"; no new version is needed.

A free test you can do yourself: in Studio press Play, open the shop, press a pack and then Buy. The window must say "This is a test purchase. Your account will not be charged."

## 4. Fill in the store page

- **Name:** Squad Rush Endless
- **Description** (copy it):

> Lead your toy army down an endless road! Steer your squad, pick the best gates and beat giant toy bosses. How far can you get?
>
> - Grow your squad with gates and crates
> - Race through a bedroom, a study desk and a toy railway
> - Dodge three bosses: the Brute, the Destroyer tank and the wind-up Automaton
> - Collect five toy blasters and your own support tank
> - Upgrade your army and climb the Top 100
> - Meet other players in the Toy Army headquarters
>
> Every stage is different, and there is always a next one. You can earn everything by playing. Optional coin and gem packs are available.
>
> Plays on phone, tablet and computer.

- **Genre:** Shooter, PvE Shooter. It can only be changed every 30 days.
- **Icon:** `icon.png` (Configure, Places, the start place, Icon).
- **Thumbnails** (same place, Thumbnails), in this order: `thumbnail-1.jpg` Automaton, `thumbnail-2.jpg` Destroyer, `thumbnail-3.jpg` gates. They are unedited pictures of the real game. Your avatar is in them, seen from behind.
- **Devices:** phone, tablet and computer. VR (never tested) and console are off. Done on 2026-12-30.
- **Voice chat:** off, the game does not need it. Done on 2026-12-30. To change it: Studio, File, Experience Settings, Communication.

## 5. Content questionnaire

Publish settings, Content ratings, Get a rating. Answer what is true in the game:

| Question | Answer |
|---|---|
| Kind of app | Game |
| Violence | Yes: directly, against non-humans (toy robots, toy mice, a toy tank). Fantastical world, animated style, unrealistic reactions (toys tumble and fall apart). Often from far away, rarely close up |
| Blood, gore | No |
| Fear | No. The bosses are cartoon toys |
| Sexuality, bad language, drugs, alcohol, crude humor | No |
| Gambling, random items for money | No |
| Digital purchases | Yes. No cash, no NFT |
| Players can communicate | Yes, through Roblox's own chat, which can be blocked, reported and is moderated |
| Location sharing, media sharing, AI chat, user-made content, social hangout | No |

Two honest details, if asked: your side are plastic toy soldiers with toy blasters, and the player's own avatar runs with them but is never hurt. The likely result is Minimal or Mild, which children's accounts may play. Do not choose anything "restricted" (18+). Do it again if an update changes an answer.

## 6. Release

You need an account in good standing that is at least two days old, and the age check of the creator (face scan or ID).

First set the server size to 12 players (it is Roblox's default of 50; only two at once were ever tested, and every player brings up to nine soldiers into the headquarters).

1. Studio, File, Publish to Roblox. When asked whether the content is age-restricted, answer **No**.
2. Creator Dashboard, your game, Publish settings, Manage Audience, Manage access: switch from Private to Public, Save Changes.

A new game is first shown only to **age-checked players of 16 and over and to Trusted Friends**. This is Roblox's trial phase for every new game, not a restriction of ours.

## 7. Open it to younger players

The game is made for it: toys, no blood, no gambling, nothing scary. Roblox opens it to children's accounts (Kids, 5 to 8, and Select, 9 to 15) when all of this is done:

1. Your account is verified: an ID if you are 18 or older, a face scan if you are younger.
2. 2-Step Verification is on.
3. This one costs money or Robux. **Either** Roblox Plus or Premium has been active for two months in a row, **or** you pay the refundable publishing fee of 1,000 Robux for this game (Audience, Reach). Roblox returns it when the game keeps enough engaged players without moderation problems. Which one is your decision.
4. The questionnaire of step 5 is complete, with the result Minimal, Mild or Moderate. Accounts from 5 to 8 only see Minimal and Mild.
5. In the trial phase 100 different age-checked players of 16 and over, whom Roblox counts as highly engaged, have played within 60 days, and Roblox's safety review is passed.

Manage Audience shows the progress. There is a paid faster review for 50,000 Robux; I advise against it.

## After the release

- Do not change what an existing stage looks like without a new `Stage.VERSION` (see `AGENTS.md`).
- If something goes wrong: Creator Dashboard, Places, Version history, and go back to the last good version. Version 80 is V0.4, but once players have V0.5 prefer a repaired V0.5.
