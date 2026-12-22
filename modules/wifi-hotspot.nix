# Wi-Fi hotspot that shares the laptop's own Wi-Fi connection.
#
# For devices that cannot join the upstream network themselves.
# The laptop stays connected to the upstream network and opens a second
# network on the same Wi-Fi card.
# Devices that join it get an address from NetworkManager and reach the
# internet through the laptop (NAT).
#
# Setup, once per machine: store the hotspot password (8 to 63 characters) in
# a file that only root can read. It is not part of this repo or the Nix store.
#
#   sudo install -D -m 600 /dev/stdin /etc/wifi-hotspot/psk <<< 'the-password'
#
# Usage: the service never starts on its own.
#
#   sudo systemctl start wifi-hotspot
#   sudo systemctl stop wifi-hotspot
#
# Start adds the virtual interface and a NetworkManager profile that only
# lives in memory. Stop removes both, so nothing is left behind.
#
# Limits:
# - The start fails if the password file is missing.
# - The profile is lost when NetworkManager restarts. Restart the service then.
{
  flake.modules.systemManager.wifi-hotspot =
    { pkgs, ... }:
    let
      # The Wi-Fi interface that stays connected to the upstream network.
      uplink = "wlp2s0";
      # Virtual access point interface on the same radio.
      ap = "ap0";
      connection = "wifi-hotspot";
      ssid = "4zgfcvr7";
      # Created by hand, see the setup note at the top of this file.
      passwordFile = "/etc/wifi-hotspot/psk";

      # Ubuntu runs its own NetworkManager, so use the nmcli that matches it.
      nmcli = "/usr/bin/nmcli";

      start = pkgs.writeShellApplication {
        name = "wifi-hotspot-start";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.iw
        ];
        text = ''
          # systemd copies the password file here (LoadCredential).
          password=$(< "$CREDENTIALS_DIRECTORY/psk")

          if ! iw dev ${ap} info > /dev/null 2>&1; then
            iw dev ${uplink} interface add ${ap} type __ap
          fi

          # NetworkManager needs a moment to pick up the new interface.
          for _ in $(seq 20); do
            state=$(${nmcli} -g GENERAL.STATE device show ${ap} 2> /dev/null || true)
            case "$state" in
              30* | 100*) break ;;
            esac
            sleep 0.5
          done

          # The profile only lives in memory (save no), but a failed stop can leave one behind.
          ${nmcli} connection delete id ${connection} > /dev/null 2>&1 || true

          # 2.4 GHz, because the card's regulatory domain forbids starting an
          # access point on 5 GHz (all channels are "no IR").
          ${nmcli} connection add save no type wifi ifname ${ap} \
            con-name ${connection} autoconnect no ssid ${ssid} \
            802-11-wireless.mode ap \
            802-11-wireless.band bg \
            802-11-wireless.channel 6 \
            wifi-sec.key-mgmt wpa-psk \
            wifi-sec.psk "$password" \
            ipv4.method shared \
            ipv6.method disabled

          ${nmcli} connection up id ${connection}
        '';
      };

      stop = pkgs.writeShellApplication {
        name = "wifi-hotspot-stop";
        runtimeInputs = [ pkgs.iw ];
        text = ''
          ${nmcli} connection down id ${connection} || true
          ${nmcli} connection delete id ${connection} || true
          iw dev ${ap} del || true
        '';
      };
    in
    {
      systemd.services.wifi-hotspot = {
        description = "Wi-Fi hotspot sharing the ${uplink} connection";
        after = [ "NetworkManager.service" ];
        requires = [ "NetworkManager.service" ];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          LoadCredential = "psk:${passwordFile}";
          ExecStart = "${start}/bin/wifi-hotspot-start";
          ExecStop = "${stop}/bin/wifi-hotspot-stop";
        };
      };
    };
}
