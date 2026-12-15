{ pkgs, ... }:

let
  odak = pkgs.callPackage ../packages/odak.nix { };
  cli = pkgs.writeShellScriptBin "odak" ''
    # Personal tasks remain available when Codex has no network access.
    personal="$HOME/Dropbox/Personal"
    if [[ "$PWD/" == "$personal/"* && -z "$ODAK_ENDPOINT$ODAK_LOCAL_FILE" ]]; then
      export ODAK_LOCAL_FILE="$personal/todos.md"
    fi
    exec ${odak}/bin/odak "$@"
  '';
  start = pkgs.writeShellScript "odak-server" ''
    set -eu
    cd "$HOME/.config/odak"
    # Generate private credentials locally, outside Dropbox and the Nix store.
    if [ ! -e client ]; then
      token=$(${pkgs.openssl}/bin/openssl rand -hex 32)
      printf 'endpoint=http://127.0.0.1:8761\ntoken=%s\n' "$token" > client
    fi
    if [ ! -e password ]; then
      ${pkgs.openssl}/bin/openssl rand -hex 16 > password
    fi
    ODAK_API_KEY=$(${pkgs.gnused}/bin/sed -n 's/^token=//p' client)
    ODAK_PASSWORD=$(<password)
    export ODAK_API_KEY ODAK_PASSWORD ODAK_USER="$USER"
    exec ${odak}/bin/odak --server --ui --port 8761 --file "$HOME/Dropbox/Personal/todos.md"
  '';
in
{
  home.packages = [ cli ];
  systemd.user.services.odak = {
    Unit = {
      Description = "Odak personal task server";
      ConditionPathExists = "%h/Dropbox/Personal/todos.md";
    };
    Service = {
      ConfigurationDirectory = "odak";
      ConfigurationDirectoryMode = "0700";
      UMask = "0077";
      ExecStart = start;
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
