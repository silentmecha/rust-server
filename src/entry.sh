
#!/bin/bash

cd "${STEAMAPPDIR}"

# Gracefully shut down the server.
function clean_up() {
    if [ -n "${serverPID}" ] && kill -0 "${serverPID}" 2>/dev/null; then

        if [ "${RCON_ENABLED,,}" = "true" ]; then

            for seconds in 5 4 3 2 1; do
                rcon \
                    -a "127.0.0.1:${RCON_PORT}" \
                    -p "${RCON_PASSWORD}" \
                    -t web \
                    -T 5s \
                    "say Server shutting down in ${seconds} second(s)!" \
                    >/dev/null 2>&1

                sleep 1
            done

            # Save the world.
            rcon \
                -a "127.0.0.1:${RCON_PORT}" \
                -p "${RCON_PASSWORD}" \
                -t web \
                -T 5s \
                "server.save" \
                >/dev/null 2>&1

            # Shut down the server.
            rcon \
                -a "127.0.0.1:${RCON_PORT}" \
                -p "${RCON_PASSWORD}" \
                -t web \
                -T 5s \
                "quit" \
                >/dev/null 2>&1

            sleep 10
        fi

        # Force shutdown if the server is still running.
        if kill -0 "${serverPID}" 2>/dev/null; then
            kill -SIGINT "${serverPID}"
        fi

        wait "${serverPID}"
    fi
}

# Setup shutdown trap.
trap "clean_up" SIGINT SIGTERM

# Create server configuration directory.
mkdir -p "${STEAMAPPDIR}/server/${SERVER_IDENTITY}/cfg"

# Build launch arguments.
launch_args=(
    "-batchmode"
    "-nographics"
    "-logfile" "/dev/stdout"
    "+server.ip" "${SERVER_IP}"
    "+server.port" "${SERVER_PORT}"
    "+server.queryport" "${QUERY_PORT}"
    "+server.identity" "${SERVER_IDENTITY}"
    "+server.level" "${SERVER_LEVEL}"
    "+server.seed" "${SERVER_SEED}"
    "+server.worldsize" "${SERVER_WORLDSIZE}"
    "+server.maxplayers" "${MAX_PLAYERS}"
    "+server.hostname" "${SERVER_NAME}"
    "+server.description" "${SERVER_DESCRIPTION}"
    "+server.saveinterval" "${SERVER_SAVE_INTERVAL}"
    "+app.port" "${RUSTPLUS_PORT}"
)

# Optional server settings.
if [ -n "${SERVER_URL}" ]; then
    launch_args+=("+server.url" "${SERVER_URL}")
fi

if [ -n "${SERVER_HEADERIMAGE}" ]; then
    launch_args+=("+server.headerimage" "${SERVER_HEADERIMAGE}")
fi

if [ -n "${SERVER_PASSWORD}" ]; then
    launch_args+=("+server.password" "${SERVER_PASSWORD}")
fi

# Configure WebRCON.
if [ "${RCON_ENABLED,,}" = "true" ]; then
    launch_args+=(
        "+rcon.ip" "0.0.0.0"
        "+rcon.port" "${RCON_PORT}"
        "+rcon.password" "${RCON_PASSWORD}"
        "+rcon.web" "1"
    )
fi

# Additional startup arguments.
if [ -n "${ADDITIONAL_ARGS}" ]; then
    read -r -a additional_args <<< "${ADDITIONAL_ARGS}"
    launch_args+=("${additional_args[@]}")
fi

# Configure Linux shared library locations.
export LD_LIBRARY_PATH="${STEAMAPPDIR}:${STEAMAPPDIR}/RustDedicated_Data/Plugins:${STEAMAPPDIR}/RustDedicated_Data/Plugins/x86_64:${LD_LIBRARY_PATH:-}"

# Launch Rust Dedicated Server.
./RustDedicated "${launch_args[@]}" &
serverPID=$!

wait "${serverPID}"

exit 0
