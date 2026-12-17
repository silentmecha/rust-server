[![Docker Pulls](https://img.shields.io/docker/pulls/silentmecha/rust-server.svg)](https://hub.docker.com/r/silentmecha/rust-server)
[![Image Size](https://img.shields.io/docker/image-size/silentmecha/rust-server/latest.svg)](https://hub.docker.com/r/silentmecha/rust-server)

# silentmecha/rust-server

This repository contains the files needed to build and run a vanilla Rust dedicated server in Docker. It follows the SilentMecha game-server layout and uses `silentmecha/steamcmd` as its base image.

This image runs the unmodified Rust dedicated server without Oxide/uMod or server-side plugin support.

## Available tags

- `base`: Runtime environment, RCON client and entrypoint, without Rust game files.
- `latest`: Vanilla Rust dedicated server.

## Simplest method

```console
git clone https://github.com/silentmecha/rust-server.git rust-server
cd rust-server
cp .env.example .env
nano .env
docker compose pull
docker compose up -d
```

The Compose file builds the image locally. To use a previously published image instead, remove the `build` section from the server service.

## Building locally

Build the base image and then the vanilla Rust image:

```console
git clone https://github.com/silentmecha/rust-server.git rust-server
cd rust-server
cp .env.example .env
nano .env

docker build -f base.Dockerfile \
  -t silentmecha/rust-server:base \
  -t silentmecha/rust-server:latest .

docker build -f Dockerfile \
  -t silentmecha/rust-server:latest .

docker compose up -d
```

## Updating

Rust game files are installed during the image build, not every time the container starts. The Dockerfile uses two SteamCMD sessions: one to refresh application information and another to install and validate the Rust server.

Update the image with:

```console
docker compose build
docker compose up -d
```

This updates the image without removing the persistent server data.

## Environment variables

| Variable | Default | Description |
|---|---|---|
| `SERVER_NAME` | SilentMecha Rust Server | Server browser name |
| `SERVER_DESCRIPTION` | | Server description |
| `SERVER_URL` | | Server website |
| `SERVER_HEADERIMAGE` | | Server browser header image |
| `SERVER_IDENTITY` | silentmecha | Server identity and save directory |
| `SERVER_LEVEL` | Procedural Map | Map type |
| `SERVER_SEED` | 123456 | Procedural map seed |
| `SERVER_WORLDSIZE` | 3500 | Procedural map size |
| `MAX_PLAYERS` | 50 | Maximum players |
| `SERVER_PASSWORD` | empty | Optional player password |
| `SERVER_IP` | 0.0.0.0 | Server bind address |
| `SERVER_PORT` | 28015 | Game port (UDP) |
| `QUERY_PORT` | 28017 | Server browser query port (UDP) |
| `RCON_ENABLED` | True | Enable WebRCON |
| `RCON_PORT` | 28016 | WebRCON port (TCP) |
| `RCON_PASSWORD` | ChangeMe | WebRCON password |
| `SERVER_SAVE_INTERVAL` | 300 | Automatic save interval |
| `ADDITIONAL_ARGS` | empty | Additional RustDedicated arguments |
| `SFT_USER` | rust | SFTP username |
| `SFT_PASS` | ChangeThisSFTPPassword | SFTP password |
| `SFT_PORT` | 2522 | Host port for SFTP |

Change both RCON and SFTP passwords in `.env` before deployment.

## Ports

| Port | Protocol | Purpose |
|---:|---|---|
| 28015 | UDP | Player connections |
| 28017 | UDP | Server browser query |
| 28016 | TCP | WebRCON |
| 2522 | TCP | SFTP |

The RCON port mapping is commented out in `docker-compose.yaml` by default. RCON remains available inside the container for graceful shutdown. Uncomment the mapping only if remote RCON access is required, and restrict it with firewall rules.

The game and query ports must be reachable by players for normal server discovery and connections.

## Persistent data

The `saved` Docker volume is mounted at `/home/steam/save-data`.

The Rust installation contains the following symbolic link:

```text
${STEAMAPPDIR}/server -> ${STEAM_SAVEDIR}/server
```

The persistent data layout is:

```text
save-data/
├── server/
│   └── <SERVER_IDENTITY>/
│       ├── cfg/
│       │   └── server.cfg
│       ├── *.sav
│       ├── *.db
│       └── proceduralmap.*
└── backup/
```

World files, identity data and server configuration therefore remain outside the replaceable game installation.

The `cfg` directory is created automatically when the container starts. Rust does not require a pre-generated `server.cfg`; create one manually inside the persistent identity directory if you need additional server configuration.

## RCON and graceful shutdown

The base image installs the pre-built `gorcon/rcon-cli` binary at `/usr/local/bin/rcon`.

RCON is enabled by default and uses Rust WebRCON. On Docker shutdown, `entry.sh`:

1. Announces the shutdown countdown through RCON.
2. Requests a server save.
3. Sends the Rust `quit` command.
4. Waits for the server to stop.
5. Sends SIGINT if the server is still running.

The RCON port does not need to be published to the host for this internal shutdown process.

## SFTP

SFTP is included to access the persistent save-data volume. It is exposed on `${SFT_PORT}` and maps the volume into the SFTP user's `save` directory.

Do not expose SFTP publicly unless required. Use a strong password and firewall restrictions.

## License

MIT License. See `LICENSE`.