# Release guide for the owner

Everything here needs your account, your money or your decision, so nobody has done it for you. The game is private until you change that in step 6. Roblox's rules below were read in its documentation in December 2026; if a page looks different, trust the page.

## 1. Try V0.5 privately

Studio, File, Publish to Roblox. The game stays private. Play it on your phone: the Destroyer appears at stage 9, the Automaton at stage 14, and the headquarters has a new Boost Lab and Robux shop. The shop says "Not on sale yet" until step 2 is done.

## 2. Create the six products

Creator Hub, your game, Monetization, Developer Products, Create developer product. The prices are proposals; you decide.

| Key | Name | Contents | Proposed price | Icon | Description |
|---|---|---|---|---|---|
| `coins1` | Coin Stack | 1,000 coins | 49 Robux | `product-coins1.png` | 1,000 coins for weapons, the support tank and your army. |
| `coins2` | Coin Sack | 3,500 coins | 129 Robux | `product-coins2.png` | 3,500 coins for weapons, the support tank and your army. |
| `coins3` | Coin Chest | 9,000 coins | 299 Robux | `product-coins3.png` | 9,000 coins for weapons, the support tank and your army. |
| `gems1` | Gem Pouch | 80 gems | 49 Robux | `product-gems1.png` | 80 gems for permanent boosts in the Boost Lab. |
| `gems2` | Gem Case | 240 gems | 129 Robux | `product-gems2.png` | 240 gems for permanent boosts in the Boost Lab. |
| `gems3` | Gem Vault | 600 gems | 299 Robux | `product-gems3.png` | 600 gems for permanent boosts in the Boost Lab. |

What they are worth: a won stage pays about 135 coins at stage 1, 256 at stage 10 and 391 at stage 20. All weapons and the tank cost 8,000 coins together, all boosts 1,260 gems. Everything can be earned by playing (10 gems for each new elite stage).

Then open the menu of each product (the three dots), choose Copy Asset ID, and put the six numbers behind `id =` in `src/ReplicatedStorage/Shared/Products.luau`, or simply send them to your developer. The shop shows whatever price you set on Roblox. After the numbers are in: sync, save, publish again. **Do this before the public release**, otherwise new players see a shop that is not open.

## 3. Buy the smallest pack once

In the published private game, buy one Coin Stack with your own Robux. Check that the coins arrive, leave, join again, and check that they are still there. This is the only proof that real purchases work; until then it has only been tested with simulated receipts.

## 4. Fill in the store page

- **Name:** Squad Rush Endless
- **Description** (copy it):

> Lead your toy army down an endless road! Steer your squad, pick the best gates and beat giant toy bosses. How far can you get?
>
> - Grow your squad with gates and crates
> - Race through a bedroom, a study desk and a toy railway
> - Dodge three bosses: the Brute, the Destroyer tank and the wind-up Automaton
> - Unlock five toy blasters and your own support tank
> - Upgrade your army and climb the Top 100
> - Meet other players in the Toy Army headquarters
>
> Every stage is different, and there is always a next one. You can earn everything by playing. Optional coin and gem packs are available.
>
> Plays on phone, tablet and computer.

- **Genre:** Shooter, PvE Shooter. It can only be changed every 30 days.
- **Icon:** `icon.png` (Configure, Places, the start place, Icon).
- **Thumbnails** (same place, Thumbnails), in this order: `thumbnail-1.jpg` Automaton, `thumbnail-2.jpg` Destroyer, `thumbnail-3.jpg` gates. They are unedited pictures of the real game. Your avatar is in them, seen from behind.
- **Devices:** phone, tablet, computer. Switch **VR off**: it is on now and the game was never tested in VR. Console is off; leave it.
- **Voice chat:** on at the moment. The game does not need it; I suggest switching it off, which also suits younger players.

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
| Digital purchases | Yes, once the products are on sale. No cash, no NFT |
| Players can communicate | Yes, through Roblox's own chat, which can be blocked, reported and is moderated |
| Location sharing, media sharing, AI chat, user-made content, social hangout | No |

Two honest details, if asked: your side are plastic toy soldiers with toy blasters, and the player's own avatar runs with them but is never hurt. The likely result is Minimal or Mild, which children's accounts may play. Do not choose anything "restricted" (18+). Do it again if an update changes an answer.

## 6. Release

You need an account in good standing that is at least two days old, and the age check of the creator (face scan or ID).

1. Studio, File, Publish to Roblox. When asked whether the content is age-restricted, answer **No**.
2. Creator Dashboard, your game, Publish settings, Manage Audience, Manage access: switch from Private to Public, Save Changes.

A new game is first shown only to **age-checked players of 16 and over and to Trusted Friends**. This is Roblox's trial phase for every new game, not a restriction of ours.

## 7. Open it to younger players

The game is made for it: toys, no blood, no gambling, nothing scary. Roblox opens it to children's accounts (Kids, 5 to 8, and Select, 9 to 15) when all of this is done:

1. Your account is verified: an ID if you are 18 or older, a face scan if you are younger.
2. 2-Step Verification is on.
3. **Either** Roblox Plus or Premium has been active for two months in a row, **or** you pay the refundable publishing fee of 1,000 Robux for this game (Audience, Reach). Roblox returns it when the game keeps enough engaged players without moderation problems. Which one is your decision.
4. The questionnaire of step 5 is complete, with the result Minimal, Mild or Moderate. Accounts from 5 to 8 only see Minimal and Mild.
5. In the trial phase 100 different age-checked players of 16 and over, whom Roblox counts as highly engaged, have played within 60 days, and Roblox's safety review is passed.

Manage Audience shows the progress. There is a paid faster review for 50,000 Robux; I advise against it.

## After the release

- Do not change what an existing stage looks like without a new `Stage.VERSION` (see `AGENTS.md`).
- If something goes wrong: Creator Dashboard, Places, Version history, and go back to the last good version. Version 80 is V0.4, but once players have V0.5 prefer a repaired V0.5.
