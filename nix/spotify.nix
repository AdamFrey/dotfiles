# Spotify desktop, patched with Spicetify.
#
# The client keeps video off and hides podcasts, audiobooks and the AI DJ.
# The extensions are in sources/spicetify. To allow video again, edit this
# file and rebuild.
{ inputs, pkgs-unstable, ... }:

let
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs-unstable.stdenv.hostPlatform.system};

  localExtension = name: {
    src = ./sources/spicetify;
    inherit name;
  };

  aiDjPlaylistPath = "/playlist/37i9dQZF1EYkqdzj48dyYq";
in
{
  imports = [ inputs.spicetify-nix.nixosModules.spicetify ];

  # Keep Spotify's own colors
  stylix.targets.spicetify.enable = false;

  programs.spicetify = {
    enable = true;
    spotifyPackage = pkgs-unstable.spotify;
    # Spicetify must support the Spotify version. The stable spicetify-cli is
    # too old for unstable Spotify, so the extensions do not start.
    spicetifyPackage = pkgs-unstable.spicetify-cli;

    # Spicetify loads the extensions in this order. hide-audiobooks.js comes
    # before hidePodcasts, because hidePodcasts reads the option when it starts.
    enabledExtensions = [
      (localExtension "hide-audiobooks.js")
      spicePkgs.extensions.hidePodcasts
      (localExtension "lock-video-settings.js")
      (localExtension "stop-ai-dj.js")
    ];

    # Hides the AI DJ card and any list row that links to the DJ playlist.
    enabledSnippets = [
      ''
        [role="listitem"]:has(a[href="${aiDjPlaylistPath}"]),
        [role="row"]:has(a[href="${aiDjPlaylistPath}"]) {
          display: none !important;
        }
      ''
    ];
  };

  # Spotify sends Canvas loops and music videos from these hosts. Audio comes
  # from other hosts, such as audio-fa-tls13.spotifycdn.com. This block stops
  # video in every client on this machine, including the web player.
  #
  # /etc/hosts has no wildcards. If a video host with a new name appears,
  # add it here. Look for video/webm or video/mp4 responses from /segments/.
  networking.extraHosts = ''
    0.0.0.0 video-cf.spotifycdn.com
    :: video-cf.spotifycdn.com
  '';
}
