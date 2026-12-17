FROM silentmecha/steamcmd:latest

LABEL maintainer="silent@silentmecha.co.za"

ENV STEAMAPP_ID=258550
ENV STEAMAPP=Rust
ENV STEAMAPPDIR="${HOME}/${STEAMAPP}-dedicated"

# Global save-data location is inherited from the steamcmd base image.
ENV STEAM_BACKUPDIR="${STEAM_SAVEDIR}/backup"

ENV AUTO_UPDATE=True
ENV STEAM_LOGIN=anonymous

USER root

# Install the pre-built RCON CLI used for Rust WebRCON shutdown.
ARG RCON_VERSION=0.10.3

# Install latest RCON CLI.
RUN set -eux; \
    RCON_URL="$(curl -fsSL \
        "https://api.github.com/repos/gorcon/rcon-cli/releases/latest" \
        | jq -er '[.assets[] | select((.name | ascii_downcase | contains("linux")) and ((.name | ascii_downcase | contains("amd64")) or (.name | ascii_downcase | contains("x86_64"))) and (.name | ascii_downcase | endswith(".tar.gz")) )][0].browser_download_url')" \
    && mkdir -p /tmp/rcon \
    && curl -fsSL "${RCON_URL}" -o /tmp/rcon.tar.gz \
    && tar -xzf /tmp/rcon.tar.gz -C /tmp/rcon \
    && RCON_BINARY="$(find /tmp/rcon -type f -name rcon -print -quit)" \
    && install -m 755 "${RCON_BINARY}" /usr/local/bin/rcon \
    && rm -rf /tmp/rcon /tmp/rcon.tar.gz

COPY ./src/entry.sh ${HOME}/entry.sh

RUN set -x \
    && mkdir -p \
        "${STEAMAPPDIR}" \
        "${STEAM_SAVEDIR}/server" \
        "${STEAM_SAVEDIR}/backup" \
    && ln -s "${STEAM_SAVEDIR}/server" "${STEAMAPPDIR}/server" \
    && chmod 755 "${HOME}/entry.sh" \
    && chown -R "${USER}:${USER}" \
        "${HOME}/entry.sh" \
        "${STEAMAPPDIR}" \
        "${STEAM_SAVEDIR}"

ENV SERVER_NAME="SilentMecha Rust Server" \
    SERVER_DESCRIPTION="" \
    SERVER_URL="" \
    SERVER_HEADERIMAGE="" \
    SERVER_PASSWORD="" \
    SERVER_IDENTITY="silentmecha" \
    SERVER_LEVEL="Procedural Map" \
    SERVER_SEED=123456 \
    SERVER_WORLDSIZE=3500 \
    MAX_PLAYERS=50 \
    SERVER_IP=0.0.0.0 \
    SERVER_PORT=28015 \
    QUERY_PORT=28017 \
    RCON_ENABLED=True \
    RCON_PORT=28016 \
    RUSTPLUS_PORT=28083 \
    RCON_PASSWORD="ChangeMe123" \
    SERVER_SAVE_INTERVAL=300 \
    ADDITIONAL_ARGS=

# Switch to user
USER ${USER}

WORKDIR ${HOME}

EXPOSE ${SERVER_PORT}/udp \
       ${QUERY_PORT}/udp \
       ${RCON_PORT}/tcp \
       ${RUSTPLUS_PORT}/tcp

CMD ["bash", "entry.sh"]
