{pkgs, ...}: let
  bat = "/sys/class/power_supply/BAT1";
  hold = "/run/charge/hold";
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
      usage() {
        echo "usage: charge [care | full [--hold]]" >&2
        exit 1
      }
      case "''${1:-}" in
        care)
          rm -f ${hold}
          set_window ${toString care.start} ${toString care.end}
          ;;
        full)
          case "''${2:-}" in
            --hold) touch ${hold} ;;
            "") rm -f ${hold} ;;
            *) usage ;;
          esac
          set_window ${toString full.start} ${toString full.end}
          ;;
        # run by udev when AC goes away: a one-off full charge ends here
        unplugged)
          if [ ! -e ${hold} ]; then
            set_window ${toString care.start} ${toString care.end}
          fi
          exit 0
          ;;
        "") ;;
        *) usage ;;
      esac
      mode=care
      if [ "$(cat ${bat}/charge_control_end_threshold)" = ${toString full.end} ]; then
        mode="full until unplugged"
        if [ -e ${hold} ]; then
          mode="full, held"
        fi
      fi
      echo "$(cat ${bat}/capacity)% $(cat ${bat}/status), $mode ($(cat ${bat}/charge_control_start_threshold)-$(cat ${bat}/charge_control_end_threshold)%)"
    '';
  };
in {
  # the mainline driver steps aside when Framework's own EC charge limit exists;
  # that limit is unset (100%), so the standard thresholds are safe to use
  boot.extraModprobeConfig = "options cros_charge_control probe_with_fwk_charge_control=1";
  boot.kernelModules = ["cros_charge_control"];

  systemd.tmpfiles.rules = ["d /run/charge 0775 root wheel -"];

  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", KERNEL=="ACAD", ATTR{online}=="0", RUN+="${charge}/bin/charge unplugged"
  '';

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
