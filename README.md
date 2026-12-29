# Source of the Compliance Everywhere chat

The Compliance Everywhere website chat runs
[Libredesk](https://github.com/abhinavxd/libredesk), version 2.7.0, with two
changes made by Agentic Security, Inc. (Compliance Everywhere).

Libredesk is licensed under the GNU Affero General Public License, version 3.
Our changes are published under the same license. This repository, together with
the upstream tag `v2.7.0`, is the complete source of the version we run.

## What we changed

| Patch | What it does |
|---|---|
| `patches/0001-widget-per-message-avatars.patch` | Shows the photo of the person who wrote each message, next to their name. |
| `patches/0002-widget-team-stack-header.patch` | Shows our team's photos in the chat header and on the chat home screen. |

We changed nothing else in the Libredesk source.

## How to build it

You need Docker.

1. Save your own Libredesk settings as `config.toml` in this folder. The
   upstream file `config.sample.toml` is the starting point.
2. Run `docker build -t libredesk-patched .`

The build downloads the upstream tag, applies the two patches and compiles the
app. To apply the patches by hand:

```sh
git clone --depth 1 --branch v2.7.0 https://github.com/abhinavxd/libredesk.git
cd libredesk
git apply ../patches/*.patch
```

## License

GNU Affero General Public License v3.0. See `LICENSE`.
