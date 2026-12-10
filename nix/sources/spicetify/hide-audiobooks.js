// NAME: Hide audiobooks
// DESCRIPTION: Turns on the "Hide audiobooks" option of the hidePodcasts extension.
//
// hidePodcasts keeps this option in localStorage and reads it when it
// starts. If hidePodcasts starts first, the option applies from the next
// start of the client.
localStorage.setItem("HidePodcastsHideAudioBooks", "true");
