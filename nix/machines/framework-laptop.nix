{ pkgs, pkgs-unstable, ... }:
{
  networking.hostName = "framework-laptop-nixos";

  environment.systemPackages = [ pkgs-unstable.spotify ];

  powerManagement.powerDownCommands = ''
  ${pkgs.kmod}/bin/modprobe -r mt7925e || true
'';

  services.browsersEnabled = true;

  # Keep GNOME's file indexer for local files, but stop it crawling the SMB
  # shares at ~/nas: Entries are directory names matched anywhere, not paths;
  # the first four are the schema defaults, which this list replaces rather than
  # extends.
  programs.dconf.profiles.user.databases = [{
    settings."org/freedesktop/tracker3/miner/files".ignored-directories =
      [ "po" "CVS" "core-dumps" "lost+found" "nas" ];
  }];

  powerManagement.resumeCommands = ''
  ${pkgs.kmod}/bin/modprobe mt7925e || true
'';
}
