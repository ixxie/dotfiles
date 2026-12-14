{pkgs, ...}: let
  bat = "/sys/class/power_supply/BAT1";
  # mostly plugged in: hold the cell around 70%, top up only below 65%
  care = {
    start = 65;
    end = 70;
  };
  full = {
    start = 95;
    end = 100;
  };
  charge = pkgs.writeShellApplication {
    name = "charge";
    text = ''
      set_window() {
        # start first when shrinking, end first when growing, so start < end holds throughout
        if [ "$2" -lt "$(cat ${bat}/charge_control_end_threshold)" ]; then
          echo "$1" > ${bat}/charge_control_start_threshold
          echo "$2" > ${bat}/charge_control_end_threshold
        else
          echo "$2" > ${bat}/charge_control_end_threshold
          echo "$1" > ${bat}/charge_control_start_threshold
        fi
      }
      case "''${1:-}" in
        care) set_window ${toString care.start} ${toString care.end} ;;
        full) set_window ${toString full.start} ${toString full.end} ;;
        "") ;;
        *)
          echo "usage: charge [care|full]" >&2
          exit 1
          ;;
      esac
      echo "$(cat ${bat}/capacity)% $(cat ${bat}/status), window $(cat ${bat}/charge_control_start_threshold)-$(cat ${bat}/charge_control_end_threshold)%"
    '';
  };
in {
  # the mainline driver steps aside when Framework's own EC charge limit exists;
  # that limit is unset (100%), so the standard thresholds are safe to use
  boot.extraModprobeConfig = "options cros_charge_control probe_with_fwk_charge_control=1";
  boot.kernelModules = ["cros_charge_control"];

  systemd.services.charge-care = {
    description = "Apply battery charge window";
    wantedBy = ["multi-user.target"];
    after = ["systemd-modules-load.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for _ in $(seq 50); do
        [ -e ${bat}/charge_control_end_threshold ] && break
        sleep 0.1
      done
      for f in charge_control_start_threshold charge_control_end_threshold charge_behaviour; do
        chgrp wheel ${bat}/$f
        chmod g+w ${bat}/$f
      done
      ${charge}/bin/charge care
    '';
  };

  environment.systemPackages = [charge];
}
