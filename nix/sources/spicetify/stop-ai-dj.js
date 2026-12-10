// NAME: Stop AI DJ
// DESCRIPTION: Pauses playback when the AI DJ starts.
//
// The AI DJ plays as the context of one Spotify playlist. This extension
// pauses playback when a track starts, or play resumes, in that context.
// spotify.nix also hides the DJ card with a CSS snippet.
(function stopAiDj() {
  const aiDjContextUri = "spotify:playlist:37i9dQZF1EYkqdzj48dyYq";

  if (!Spicetify.Player?.addEventListener) {
    setTimeout(stopAiDj, 100);
    return;
  }

  const pauseIfAiDj = () => {
    const data = Spicetify.Player.data;
    if (data?.context?.uri === aiDjContextUri && !data.isPaused) {
      Spicetify.Player.pause();
    }
  };

  Spicetify.Player.addEventListener("songchange", pauseIfAiDj);
  Spicetify.Player.addEventListener("onplaypause", pauseIfAiDj);
  pauseIfAiDj();
})();
