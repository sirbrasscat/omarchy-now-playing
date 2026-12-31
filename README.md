# Now Playing

A Pixel-style "Now Playing" widget for the [Omarchy](https://omarchy.org) bar: it
identifies the music playing in your room through the microphone, on demand or
ambiently.

<img src="docs/card.png" alt="The Now Playing card, shown with sample data" width="360">

## Install

    omarchy plugin add https://github.com/sirbrasscat/omarchy-now-playing.git --enable

Then click the icon. If anything is missing (usually
[SongRec](https://github.com/marin-m/SongRec)), the card has an **Install missing
packages** button that opens a terminal and asks for your password. From a
terminal, the same thing is:

    ~/.config/omarchy/plugins/sirbrasscat.now-playing/deps.sh

Update later with `omarchy plugin update sirbrasscat.now-playing`.

## Use

| On the icon | Does |
|---|---|
| Left click | Open the card: current song, history, ambient switch |
| Right click | Identify now |
| Middle click | Ambient listening on or off |

Keybinding / CLI: `omarchy-shell sirbrasscat.now-playing identify` (also `toggleAmbient`, `status`).

## Settings

    omarchy bar set sirbrasscat.now-playing interval 90 --json    # seconds between ambient checks (30-3600)
    omarchy bar set sirbrasscat.now-playing quietDb -47 --json    # clips quieter than this are not sent
    omarchy bar set sirbrasscat.now-playing showLabel false --json

## Privacy

- Ambient listening is off until you turn it on.
- A check records about 10 s to RAM (`$XDG_RUNTIME_DIR`) and deletes it. Audio is not uploaded;
  the fingerprint SongRec computes from it goes to Shazam (Apple).
- Nothing is recorded when the mic is muted or the screen is locked, and ambient checks
  pause while this computer is playing media. Quiet clips are not sent.
- Cover art loads from Apple's CDN when the card is open.
- History (50 songs) is in `~/.local/state/omarchy/sirbrasscat.now-playing/`.

Tests: `node --test tests/*.test.js`

## Credits

Recognition is done by [SongRec](https://github.com/marin-m/SongRec), an unofficial
open-source Shazam client. This project is not affiliated with Shazam, Apple or Google.

## License

[MIT](LICENSE)
