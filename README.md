<div align="center">

<img src="docs/logo.svg" width="76" alt="">

# sneaky

**Read your Instagram DMs without sending "Seen".**

A small text-only web app for your phone, on a server you own.<br>A read receipt goes out only when you say so.

![Docker Compose](https://img.shields.io/badge/Docker_Compose-2496ED?style=flat-square&logo=docker&logoColor=white)
![Matrix Synapse](https://img.shields.io/badge/Matrix_Synapse-000000?style=flat-square&logo=matrix&logoColor=white)
![mautrix-instagram](https://img.shields.io/badge/mautrix--instagram-E4405F?style=flat-square&logo=instagram&logoColor=white)
![Tailscale: private only](https://img.shields.io/badge/Tailscale%3A_private_only-242424?style=flat-square&logo=tailscale&logoColor=white)
![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat-square)

[What it does](#what-it-does) · [Run it on your computer](#run-it-on-your-own-computer) · [Server setup](#set-it-up-on-a-server) · [Use it from your phone](#use-it-from-your-phone) · [How it works](#how-it-works) · [Warnings](#warnings)

<img src="docs/demo.webp" width="880" alt="Demo video of sneaky">

<p><a href="docs/demo.mp4?raw=true">Download the 28-second demo as MP4</a></p>

<sub>Made-up chats. Uses Instagram's unofficial API: read <a href="#warnings">the warnings</a> first.</sub>

</div>

## What it does

Sneaky shows your Instagram DMs in a web app you add to your phone's Home Screen. With incognito on, you can read without the other person seeing it.

<p align="center"><img src="docs/sneaky-list.png" width="270" alt="The chat list with incognito on"> <img src="docs/sneaky-chat.png" width="270" alt="A chat read without sending Seen"></p>

<table>
<tr>
<td width="50%" valign="top">

**Incognito, on by default**

No "Seen" and no typing indicator. A receipt goes out only when you press **Mark as read**. Turn incognito off and it behaves like a normal DM app.

</td>
<td width="50%" valign="top">

**The usual DM things**

Photos, video, files, replies, reactions, edit, unsend, new chats, search and drafts.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**Reminders, pins and mutes**

Open **⋯** in a chat. These apply to this app only and are not sent to Instagram.

</td>
<td width="50%" valign="top">

**Alerts**

An optional script can alert your phone when Instagram disconnects or a reminder is due.

</td>
</tr>
</table>

> **Sending marks the chat as seen.** Replying, reacting, editing or unsending counts as reading it, even with incognito on.

Not supported: voice recording, calls, stories, message requests and message notifications.

## Run it on your own computer

The easy way: no server, no Tailscale and no commands. It runs only while you want it to.

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and open it once.
2. On this page, press **Code → Download ZIP** and unzip it.
3. Double-click **`start.bat`** (Windows) or **`start.command`** (Mac). The first start takes a few minutes.
4. Your browser opens at `http://localhost:8096`. Log in as `me` with the password shown in the window.
5. Press **Bridge bot**, send `login instagram-password`, and reply with your Instagram username, password and verification code.
6. When you are done, double-click **`stop.bat`** or **`stop.command`**.

Windows may warn about a downloaded file: choose **More info → Run anyway**. On a Mac, right-click the file and choose **Open** the first time.

This works on that computer only, not your phone, and nothing arrives while it is stopped. For phone access, set it up on a server:

## Set it up on a server

You need a Linux machine that stays on, with Docker (and Compose) and `openssl`. To use it from your phone you also need [Tailscale](https://tailscale.com) on both.

**1. Install.** Pick the username you will log in with:

```sh
git clone https://github.com/aaravhmodi/sneaky-selfhost && cd sneaky-selfhost
SNEAKY_USER=yourname sh setup.sh
```

The script creates `.env` with a random password, configures everything and starts it.

**2. Log in.** Open port 8096 on the machine's Tailscale address (`127.0.0.1:8096` without Tailscale). Use your username and the `PASSWORD` in `.env`.

**3. Connect Instagram.** Press **Bridge bot**, send `login instagram-password`, and reply with your Instagram username, password and any verification code it asks for. They go to your own server, which uses them to sign in to Instagram.

If that fails, send `login instagram` to sign in with browser cookies instead; the bot explains how.

### Day to day

| To | Do this |
| --- | --- |
| React | Double-tap a message for ❤️, tap once for more |
| Let someone know you read it | Press **Mark as read** |
| Hide the screen fast | Press **hide** |
| Sign out | Press **log out** (otherwise you stay signed in) |

### Alerts on your phone (optional)

`watch.py` calls a script of yours with priority, tags, title, message and URL. Without `NOTIFY_CMD` it only prints. Run it from cron:

```sh
*/5 * * * * NOTIFY_CMD=/path/to/notify.sh /usr/bin/python3 /path/to/sneaky-selfhost/watch.py
```

## Use it from your phone

Serve it over HTTPS. Plain `http://100.x.y.z` can fail on some networks: with **Limit IP Address Tracking** on, an iPhone may send unencrypted requests through Apple's relay, which cannot reach a Tailscale address.

1. In the Tailscale admin console, turn on MagicDNS and HTTPS certificates.
2. On the server, run:

```sh
. ./.env && tailscale serve --bg --https=8446 http://$TAILSCALE_IP:${PORT:-8096}
tailscale serve status   # shows https://<machine>.<tailnet>.ts.net:8446
```

3. On the phone, keep Tailscale connected (**VPN On Demand** reconnects it on mobile data), open that address and choose **Add to Home Screen**.

Use `serve`, never `tailscale funnel`: funnel puts your DMs on the public internet. HTTPS certificates are listed in public logs, so your machine and tailnet names become visible.

## How it works

```mermaid
flowchart LR
  IG[Instagram] <--> B[mautrix-instagram<br/>bridge]
  B <--> S[Synapse<br/>Matrix server]
  S <--> W[nginx<br/>index.html]
  W <--> P([Your phone<br/>over Tailscale])
```

The bridge only forwards a public `m.read` receipt to Instagram, so incognito mode simply does not send one. `node test.mjs` checks that rule.

| Part | File | What it does |
| --- | --- | --- |
| Web app | `index.html` | The whole interface, talking to Synapse directly |
| Services | `compose.yaml` | Synapse, the bridge and nginx |
| Setup | `setup.sh`, `configure.py` | Generates the passwords and configuration; safe to run again |
| Alerts | `watch.py` | Disconnection and reminder alerts |

<!-- architecture-diagram -->
### Architecture diagram

```mermaid
flowchart TD

subgraph group_web_app["Web app"]
  node_dm_web_interface["DM web interface<br/>[index.html]"]
end

subgraph group_messaging_services["Messaging services"]
  node_synapse_matrix_server[("Synapse Matrix server")]
  node_mautrix_instagram_bridge{{"mautrix-instagram bridge"}}
end

subgraph group_setup_and_operations["Setup and operations"]
  node_config_patcher["Config patcher<br/>[configure.py]"]
  node_setup_script["Setup script<br/>[setup.sh]"]
  node_start_script["Start script<br/>[start.ps1]"]
  node_stop_script["Stop script<br/>[stop.bat]"]
end

subgraph group_alerts["Alerts"]
  node_disconnection_and_reminder_watcher["Disconnection and reminder watcher<br/>[watch.py]"]
end

node_phone_browser(("Phone browser"))
node_instagram{{"Instagram"}}
node_push_notification_service{{"Push notification service"}}

node_phone_browser -->|"opens web app"| node_dm_web_interface
node_dm_web_interface -->|"reads and sends DMs"| node_synapse_matrix_server
node_synapse_matrix_server -->|"relays messages"| node_mautrix_instagram_bridge
node_mautrix_instagram_bridge -->|"syncs Instagram DMs"| node_instagram
node_instagram -->|"delivers incoming messages"| node_mautrix_instagram_bridge
node_start_script -->|"runs configuration"| node_config_patcher
node_start_script -->|"runs setup"| node_setup_script
node_start_script -->|"stops services"| node_stop_script
node_setup_script -->|"invokes config patcher"| node_config_patcher
node_disconnection_and_reminder_watcher -->|"checks connection and reminders"| node_synapse_matrix_server
node_disconnection_and_reminder_watcher -->|"pushes alerts"| node_push_notification_service

click node_dm_web_interface "https://github.com/aaravhmodi/sneaky-selfhost/blob/main/index.html"
click node_config_patcher "https://github.com/aaravhmodi/sneaky-selfhost/blob/main/configure.py"
click node_setup_script "https://github.com/aaravhmodi/sneaky-selfhost/blob/main/setup.sh"
click node_start_script "https://github.com/aaravhmodi/sneaky-selfhost/blob/main/start.ps1"
click node_stop_script "https://github.com/aaravhmodi/sneaky-selfhost/blob/main/stop.bat"
click node_disconnection_and_reminder_watcher "https://github.com/aaravhmodi/sneaky-selfhost/blob/main/watch.py"

classDef toneNeutral fill:#f8fafc,stroke:#334155,stroke-width:1.5px,color:#0f172a
classDef toneBlue fill:#dbeafe,stroke:#2563eb,stroke-width:1.5px,color:#172554
classDef toneAmber fill:#fef3c7,stroke:#d97706,stroke-width:1.5px,color:#78350f
classDef toneMint fill:#dcfce7,stroke:#16a34a,stroke-width:1.5px,color:#14532d
classDef toneRose fill:#ffe4e6,stroke:#e11d48,stroke-width:1.5px,color:#881337
classDef toneIndigo fill:#e0e7ff,stroke:#4f46e5,stroke-width:1.5px,color:#312e81
classDef toneTeal fill:#ccfbf1,stroke:#0f766e,stroke-width:1.5px,color:#134e4a
class node_dm_web_interface,node_phone_browser toneBlue
class node_synapse_matrix_server,node_mautrix_instagram_bridge toneAmber
class node_config_patcher,node_setup_script,node_start_script,node_stop_script toneMint
class node_disconnection_and_reminder_watcher toneRose
class node_instagram,node_push_notification_service toneIndigo
```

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
