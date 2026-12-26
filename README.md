# sneaky

Read your Instagram DMs without sending "Seen".

![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat-square) ![Self-hosted](https://img.shields.io/badge/self--hosted-Docker-2496ED?style=flat-square)

<p><img src="docs/sneaky-list.png" width="270" alt="The chat list with incognito on"> <img src="docs/sneaky-chat.png" width="270" alt="A chat read without sending Seen"></p>

<sub>Made-up chats. Uses Instagram's unofficial API: read <a href="#warnings">the warnings</a> first.</sub>

```
Instagram <-> mautrix-instagram bridge <-> Synapse <-> index.html (served by nginx)
```

The bridge only forwards a public `m.read` receipt to Instagram. This app behaves in two ways:

- **Incognito on (default):** no receipt and no typing indicator. A receipt goes out
  only when you press **Mark as read**.
- **Incognito off:** a normal DM app. Opening a chat marks it seen.

In both modes, **replying, reacting, editing or unsending marks the chat as seen**: the
bridge treats anything you send as having read the chat.

It also does photos, video and files, replies, reactions, edit, unsend and new chats.
Not supported: voice recording, calls, stories, message requests and notifications.

The look is text only. Double-tap a message to ❤️ it, or tap once for more reactions.
On a phone, install Tailscale, open the address and choose *Add to Home Screen*. The app
stays logged in until you press **log out**.

**⋯** in a chat pins or mutes it (in this app only) or sets a reminder for tonight or tomorrow.
Search covers chat names and message text. Unsent text is kept as a draft on that device.

`watch.py` can alert your phone if Instagram disconnects or a reminder is due. Point
`NOTIFY_CMD` at a script that takes priority, tags, title, message and URL (without one it
only prints), and run it from cron:
`*/5 * * * * NOTIFY_CMD=/path/to/notify.sh /usr/bin/python3 /path/to/sneaky/watch.py`

Check the incognito rule with `node test.mjs`.

## Run it

You need a Linux machine that stays on, with Docker (and Compose), `openssl` and, to use it
from your phone, [Tailscale](https://tailscale.com).

```sh
git clone https://github.com/aaravhmodi/sneaky-selfhost && cd sneaky-selfhost
SNEAKY_USER=yourname sh setup.sh
```

The UI is then on port 8096 of that machine's Tailscale address (or `127.0.0.1` without
Tailscale). It is not exposed anywhere else. Log in with your username and the password in `.env`.

Press **Bridge bot**, send `login instagram`, and paste the cookies it asks for.

## Use it from your phone

Serve it over HTTPS. Plain `http://100.x.y.z` can fail on some networks: with **Limit IP
Address Tracking** on, an iPhone may send unencrypted requests through Apple's relay, which
cannot reach a Tailscale address. In the Tailscale admin console turn on MagicDNS and HTTPS
certificates, then on the host run:

```sh
. ./.env && tailscale serve --bg --https=8446 http://$TAILSCALE_IP:${PORT:-8096}
tailscale serve status   # shows your https://<machine>.<tailnet>.ts.net:8446 address
```

On the phone, keep Tailscale connected (turn on **VPN On Demand** so it reconnects on
mobile data), open the `https://` address and add it to the Home Screen.

Use `serve`, never `tailscale funnel`: funnel puts your DMs on the public internet. HTTPS
certificates are listed in public logs, so your machine and tailnet names become visible.

## Warnings

- The bridge uses Instagram's unofficial API. That is against Instagram's terms and
  the account can be challenged or banned.
- `data/` holds your messages and Instagram session unencrypted. Never commit it.
- Opening a chat in the official Instagram app still marks it seen.

## Data

By default everything is SQLite and files under `data/`. Pins, mutes, reminders and focus sessions are
Matrix account data, so they live in the same database.

To use a Postgres you already run in Docker, create databases `synapse` and `mautrix_instagram` owned by
roles `synapse` and `mautrix` (create the `synapse` database with `C` collation), make it reachable as
`postgres` on a Docker network, and add `SYNAPSE_DB_PASSWORD`, `BRIDGE_DB_PASSWORD` and
`POSTGRES_NETWORK` to `.env` before running `setup.sh`. This does not migrate existing SQLite data.
