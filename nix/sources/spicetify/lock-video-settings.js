// NAME: Lock video settings
// DESCRIPTION: Keeps Music videos, Canvas and Other videos off, and shows their switches as locked.
//
// Spotify keeps each video switch as a product-state value. The client
// shows a switch as locked when its lock-* value is "1". This extension
// writes local overrides of these values, so the real account values do
// not apply in this client. It writes them again when any of them change.
// To allow video again, remove this extension from spotify.nix.
(function lockVideoSettings() {
  const lockedValues = {
    "music-video-disabled": "1",
    "canvas-disabled": "1",
    "other-video-disabled": "1",
    "lock-music-video-disabled": "1",
    "lock-canvas-disabled": "1",
    "lock-other-video-disabled": "1",
  };
  const keys = Object.keys(lockedValues);

  const productState = Spicetify.Platform?.ProductStateAPI?.productStateApi;
  if (!productState) {
    setTimeout(lockVideoSettings, 100);
    return;
  }

  const writeOverrides = () => productState.putOverridesValues({ pairs: lockedValues });
  writeOverrides();
  productState.subValues({ keys }, ({ pairs }) => {
    if (keys.some((key) => pairs[key] !== lockedValues[key])) {
      writeOverrides();
    }
  });
})();
