# A login before 08:00 leaves cleanup to today's timer.
hour=$(date +%H)
if (( 10#$hour < 8 )); then
  exit 0
fi

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/docker-compose-morning-stop"
mkdir -p "$state_dir"
exec 9>"$state_dir/lock"
flock 9

today=$(date +%F)
stamp="$state_dir/last-run"
if [[ -f "$stamp" && $(cat "$stamp") == "$today" ]]; then
  exit 0
fi

# Don't start Docker just to clean it up, and never use a remote Docker context.
if systemctl --system is-active --quiet docker.service; then
  ids=$(docker --host unix:///var/run/docker.sock ps --quiet \
    --filter label=com.docker.compose.project)
  if [[ -n "$ids" ]]; then
    mapfile -t containers <<< "$ids"
    printf 'Stopping %s local Docker Compose containers.\n' "${#containers[@]}"
    docker --host unix:///var/run/docker.sock stop "${containers[@]}"
  else
    printf 'No running local Docker Compose containers.\n'
  fi
else
  printf 'Docker is inactive; nothing to stop.\n'
fi

# Only record success. Later logins must not stop stacks started today.
temporary=$(mktemp "$state_dir/.last-run.XXXXXX")
printf '%s\n' "$today" > "$temporary"
mv -f "$temporary" "$stamp"
