/// Tooltips, accessibility labels and status messages. Override any of them to
/// change the wording or translate the controls.
class SmartVideoLabels {
  const SmartVideoLabels({
    this.play = 'Play',
    this.pause = 'Pause',
    this.replay = 'Replay',
    this.back = 'Back 10 seconds',
    this.forward = 'Forward 10 seconds',
    this.mute = 'Mute',
    this.unmute = 'Unmute',
    this.speed = 'Playback speed',
    this.quality = 'Video quality',
    this.qualityError = 'This quality could not be played.',
    this.enter = 'Fullscreen',
    this.exit = 'Exit fullscreen',
    this.seek = 'Seek',
    this.loading = 'Loading video',
    this.buffering = 'Buffering',
    this.error = 'Could not play this video.',
    this.retry = 'Retry',
    this.controls = 'Show video controls',
  });

  final String play, pause, replay, back, forward, mute, unmute, speed;
  final String quality, qualityError;
  final String enter, exit, seek, loading, buffering, error, retry, controls;
}
