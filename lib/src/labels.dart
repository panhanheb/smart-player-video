/// Tooltips, accessibility labels and status messages. Override individual
/// messages or supply [SmartVideoLabels.khmer] for Khmer controls.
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

  static const khmer = SmartVideoLabels(
    play: 'ចាក់វីដេអូ',
    pause: 'ផ្អាក',
    replay: 'ចាក់ម្ដងទៀត',
    back: 'ថយក្រោយ ១០ វិនាទី',
    forward: 'ទៅមុខ ១០ វិនាទី',
    mute: 'បិទសំឡេង',
    unmute: 'បើកសំឡេង',
    speed: 'ល្បឿនចាក់វីដេអូ',
    quality: 'គុណភាពវីដេអូ',
    qualityError: 'មិនអាចចាក់គុណភាពនេះបានទេ។',
    enter: 'ពេញអេក្រង់',
    exit: 'ចាកចេញពីអេក្រង់ពេញ',
    seek: 'កំណត់ពេលចាក់',
    loading: 'កំពុងផ្ទុកវីដេអូ',
    buffering: 'កំពុងទាញយកទិន្នន័យ',
    error: 'មិនអាចចាក់វីដេអូនេះបានទេ។',
    retry: 'ព្យាយាមម្ដងទៀត',
    controls: 'បង្ហាញប៊ូតុងបញ្ជាវីដេអូ',
  );

  final String play, pause, replay, back, forward, mute, unmute, speed;
  final String quality, qualityError;
  final String enter, exit, seek, loading, buffering, error, retry, controls;
}
