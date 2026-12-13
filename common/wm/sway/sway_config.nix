{ lib }:

{
  enable = true;
  systemd.enable = true;
  systemd.xdgAutostart = true;
  config = rec {
    modifier = "Mod4";
    terminal = "~/.config/openTerminal.sh";
    bars = [];
    menu = "dms ipc call spotlight toggle";
    focus.newWindow = "focus";
    gaps.inner = 10;
    colors.focused = {
      border = "#a855f7";
      childBorder = "#a855f7";
      background = "#581c87";
      text = "#ffffff";
      indicator = "#c084fc";
    };
    fonts = {
      names = [ "DroidSansM Nerd Font" ];
      size = 11.0;
    };
    keybindings = lib.mkOptionDefault ({
      "${modifier}+minus" = "[app_id=\"(?!NeoOrg)\"] scratchpad show";
      "${modifier}+space" = "[app_id=\"NeoOrg\"] scratchpad show";
      "${modifier}+comma" = "exec dms ipc call settings focusOrToggle";
      "${modifier}+Ctrl+n" = "exec dms ipc call notifications toggle";
      "${modifier}+Alt+l" = "exec dms ipc call lock lock";
    } // lib.listToAttrs (lib.concatMap (workspace:
      let
        key = if workspace == 10 then "0" else toString workspace;
        command = "exec ~/.config/switchWorkspace.sh ${toString workspace}";
      in [
        (lib.nameValuePair "${modifier}+${key}" command)
        (lib.nameValuePair "${modifier}+Shift+${key}" "${command} move")
      ]
    ) (lib.range 1 10)));
    input = {
      "type:touchpad" = {
        dwt = "enabled";
        tap = "enabled";
        middle_emulation = "enabled";
      };
    };
    window.titlebar = false;
    window.commands = [
      {
        command = "focus";
        criteria = {
          urgent = "latest";
        };
      }
      {
        command = "floating enable";
        criteria = {
          app_id = "soffice";
          title = "Text Import.*";
        };
      }
      {
        command = "floating enable";
        criteria = {
          app_id = "org.gnome.Calculator";
        };
      }
      {
        command = "floating enable; resize set 800 600";
        criteria = {
          app_id = "wdisplays";
        };
      }
      {
        command = "move scratchpad";
        criteria = {
          app_id = "NeoOrg";
        };
      }
      {
        command = "floating enable";
        criteria = {
          app_id = "Float";
        };
      }
      {
        command = "kill";
        criteria = {
          title = "Firefox — Sharing Indicator";
        };
      }
      {
        command = "floating enable; sticky toggle";
        criteria = {
          title = "Picture-in-Picture";
        };
      }
    ];
  };
  extraConfig = ''
          input "type:keyboard" {
            xkb_layout us,ro
            xkb_options grp:alt_shift_toggle
          }
          mode passthrough {
    	      bindsym Mod4+XF86Messenger mode default
          }
          bindsym Mod4+XF86Messenger mode passthrough
          bindsym --locked XF86MonBrightnessDown exec dms ipc call brightness decrement 5
          bindsym --locked XF86MonBrightnessUp exec dms ipc call brightness increment 5
          bindsym --locked XF86AudioRaiseVolume exec dms ipc call audio increment 5
          bindsym --locked XF86AudioLowerVolume exec dms ipc call audio decrement 5
          bindsym --locked XF86AudioMute exec dms ipc call audio mute

          # Screenshot
          bindsym Print       exec dms screenshot all --no-file
          bindsym Shift+Print exec dms screenshot --no-clipboard
          bindsym Mod4+Print  exec dms screenshot --no-file

          bindsym Mod4+Tab workspace back_and_forth
          bindsym Mod4+Shift+Tab focus next
          bindsym Mod4+grave workspace 9
          bindsym Mod4+Shift+grave move workspace 9
          exec_always ~/.config/organizeOutputs.sh

          bindsym --no-warn Mod4+n focus output left
          bindsym --no-warn Mod4+m focus output right

          bindsym --no-warn Mod4+Shift+n move workspace to output left
          bindsym --no-warn Mod4+Shift+m move workspace to output right
          # neovim orgmode
          exec foot --title NeoOrg --app-id NeoOrg --working-directory ~/Dropbox/NeoOrg -e nvim .
          exec maestral start
  '';
}
