{ config, lib, pkgs, inputs, envVars, ... }:

# narthex: this laptop boots into a gate, not the desktop. Hashcards and
# today's personal-logbook entry come first; niri starts once both are done.
# The source is projects/narthex in the polyrepo flake input. To ship a
# change, push the polyrepo, then run `nix flake update polyrepo`.

let
  # The same input and scale as sources/niri.kdl.
  narthex = pkgs.callPackage "${inputs.polyrepo}/projects/narthex/package.nix" {
    xkbOptions = "ctrl:nocaps";
    keyboardRepeatRate = 40;
    keyboardRepeatDelay = 240;
    outputScale = 2;
    touchpadNaturalScroll = true;
  };
  hashcards = pkgs.callPackage ../packages/hashcards { };

  prosopikos = "/home/adam/nas/prosopikos";

  narthexConfig = pkgs.writeText "narthex.edn" ''
    {:afrey.narthex/gate
     {:pass-file      #env/string NARTHEX_PASS_FILE
      :day-start-hour 4
      :network        {:tailscale-bin "${lib.getExe config.services.tailscale.package}"
                       :wait-seconds  30
                       :nas-dir       "${prosopikos}"}
      :hashcards      {:hashcards-bin  "${lib.getExe hashcards}"
                       :collection-dir "${prosopikos}/hashcards/decks"
                       :passing-review-minimum 40
                       :launcher-url   "http://matte-black-cadillac:8082/"}
      :journal        {:logbook-dir  "${prosopikos}/personal-logbook"
                       :word-minimum 150}
      :add-cards      {:dir "${prosopikos}/hashcards"}
      :emacs          {:bin "${pkgs.emacs-pgtk}/bin/emacs"
                       :env {"EMACS_FONT_SIZE" "${toString envVars.EMACS_FONT_SIZE}"}}
      :override       {:delay-seconds 90
                       :log-file      "/home/adam/.local/state/narthex/overrides.log"}}

     :afrey.narthex/http-server
     {:gate #ig/ref :afrey.narthex/gate}}
  '';

  session = pkgs.writeShellScript "narthex-greetd-session" ''
    exec ${lib.getExe narthex} ${narthexConfig} ${config.programs.niri.package}/bin/niri-session
  '';

  # tuigreet offers every session in these directories. Empty ones leave
  # nothing to pick, so the only way in is narthex.
  noSessions = pkgs.runCommand "no-sessions" { } "mkdir $out";
in
{
  services.displayManager.gdm.enable = lib.mkForce false;

  services.greetd = {
    enable = true;
    settings.default_session.command = lib.concatStringsSep " " [
      (lib.getExe pkgs.tuigreet)
      "--time"
      "--remember"
      "--asterisks"
      "--sessions ${noSessions}"
      "--xsessions ${noSessions}"
      "--cmd ${session}"
    ];
  };
}
