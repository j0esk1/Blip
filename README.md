<h1 align="center">Blip!</h1>

<p align="center">
  <b>A tiny pixel creature that lives on your Mac's desktop.</b><br>
  It eats the files you feed it, grows up based on what you do all day, climbs your windows, and can never die.
</p>

<p align="center">
  <a href="https://github.com/alsojosephcarter-netizen/Blip/releases/latest/download/Blip-macOS.zip"><b>⬇️ Download for macOS</b></a>
  ·
  <a href="#-lives-in-brimlys-notch">🏠 Works with Brimly</a>
  ·
  <a href="#-installing">How to open it</a>
</p>

<p align="center">
  <img src="docs/looks.png" width="100%" alt="Blip in every outfit, all five evolved forms, sitting on a window, flying, posing for a screenshot, covering its ears, dressed for rain, snow, sun and cold, and doing tricks">
</p>

<br>

## 🐣 Meet Blip

Blip starts as a little yellow baby with a sprout on its head and grows up as you use your Mac. **Whatever you spend your day doing shapes who it becomes:**

| You spend time in… | Blip becomes | And looks like |
|---|---|---|
| Code editors, Terminal | 🤓 Nerdy | blue, with chunky glasses |
| Games | 😈 Chaotic | red, with little horns |
| Design and music apps | 🎨 Artsy | purple, with a beret |
| Discord, Messages | 💬 Social | pink, with a heart antenna |
| YouTube, music, browsing | 🎧 Chill | green, with headphones |

At level 10 it **evolves** into its final form: a Wizard, a Dragon, a Painter, a Pop Star or a DJ.

**It can't die.** Ignore it and it just gets a bit droopy until you come back.

<br>

## 🎮 Things it does

- **Notices what you're doing.** Headphones and a wiggle when music plays, a controller while you game, a tiny laptop while you code, popcorn while you watch videos.
- **Climbs your windows.** It walks over to the side of a window, climbs up the outside and hangs on, then jumps off with a "wheee!".
- **Gets thrown around.** Fling it across the screen and it bounces off the edges. Throw it too hard and it gets dizzy.
- **Plays in a playpen.** Hold it down for 3 seconds and a wooden playpen appears, with a ball, a bed and a scratching post. Drag the pen around like a window.
- **Sleeps** when you step away, with a nightcap after 11pm.
- **Learns tricks** as it levels up: wave, spin, jump, backflip, moonwalk, breakdance.

<br>

## 🍕 Feeding

<img src="docs/snacks.png" width="45%" align="right" alt="The snack picker: a grid of 16 foods, with pizza highlighted as Blip's favourite">

- **Snacks:** double-tap Blip, tap **FEED**, and pick from 16 foods. Pizza is its favourite. Broccoli… not so much. Chili makes it go red, coffee makes it hyper.
- **Emoji:** drag any emoji or text onto Blip.
- **Files:** drag a file onto Blip and it eats it. The file goes to your Trash, so you can always get it back.

When it's full, it'll tell you.

<br clear="right">

## 🧸 Its own menu

<p align="center">
  <img src="docs/menu.png" width="100%" alt="Blip's pixel-art menu with five tabs: Home, Fits, Trick, Badge and Sense">
</p>

**Double-tap Blip** to open its pixel menu: stats, outfits (unlocked by levelling up), tricks, 17 badges to collect, and its senses.

Blip earns **coins** from eating and hanging out with you. Spend them on furniture for **its room**, a little pixel bedroom with a TV, a fish tank, an arcade machine and a disco ball.

<p align="center">
  <img src="docs/room.png" width="60%" alt="Blip's room full of furniture, and the playpen with its ball, bed and scratching post">
</p>

<br>

## 🏠 Lives in Brimly's notch

<p align="center">
  <img src="docs/notch.png" width="100%" alt="The NOTCH button in Blip's menu, and Blip living in a MacBook notch: normal, dancing with headphones, in a wizard hat and asleep">
</p>

Blip works with **[Brimly](https://github.com/alsojosephcarter-netizen/Brimly)**, the app that turns your MacBook's notch into live activities and tools.

Don't want Blip running around your screen? **Send it up to the notch.** Tap **NOTCH** in Blip's menu and it jumps up and moves in, living right next to your music as a live activity. It still dances, sleeps and wears its outfits up there, and anything it says pops out of the notch.

To bring it back, hover the notch and tap the 🐾 button. Blip drops out of the notch onto your desktop.

<sub>You need both apps running. They talk to each other only on your Mac, never over the internet.</sub>

<br>

## 👀 Senses <sup>all off until you turn them on</sup>

| Sense | What Blip does |
|---|---|
| 🎤 Mic | covers its ears when it's loud, dances harder to loud music (nothing is recorded) |
| 📸 Screenshots | strikes a ✌️ pose when you take one |
| 🔔 Notifications | jumps and points at banners <sup>beta</sup> |
| 🌦 Weather | dresses for your city's weather (uses the free [Open-Meteo](https://open-meteo.com) service) |
| 👋 Friends | finds Blips on the same Wi-Fi so yours can visit theirs for a minute |

<br>

## 📦 Installing

1. [Download `Blip-macOS.zip`](https://github.com/alsojosephcarter-netizen/Blip/releases/latest/download/Blip-macOS.zip) and unzip it.
2. Drag **Blip** into **Applications** and open it.
3. macOS will block it the first time, because Blip isn't signed with an Apple developer account yet. Open **System Settings → Privacy & Security**, scroll down, click **Open Anyway** next to Blip, then confirm.

Lost Blip? Open the app again and it comes right back, with its menu open.

<sub>Needs a Mac with Apple silicon. Built and tested on macOS 27; it targets macOS 14, but older versions haven't been tested.</sub>

<details>
<summary><b>🔧 Building it yourself</b></summary>

<br>

You'll need the Xcode Command Line Tools (`xcode-select --install`).

```bash
./build.sh
open build/Blip.app
```

</details>

<br>

## 📄 License

Free and open source under the [GPL-3.0](LICENSE), same as Brimly.
