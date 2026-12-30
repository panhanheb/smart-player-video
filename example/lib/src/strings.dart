/// Text of the example screen. The player has its own `SmartVideoLabels`.
class Strings {
  const Strings._({
    required this.openUrl,
    required this.playerThemes,
    required this.viewAll,
    required this.settings,
    required this.alignment,
    required this.glass,
    required this.glassHint,
    required this.center,
    required this.top,
    required this.bottom,
    required this.left,
    required this.right,
    required this.loop,
    required this.localAsset,
    required this.networkVideo,
    required this.backToSample,
    required this.openVideo,
    required this.urlHint,
    required this.videoUrl,
    required this.optional,
    required this.invalidUrl,
    required this.cancel,
    required this.open,
    required this.done,
  });

  static const english = Strings._(
    openUrl: 'Open URL',
    playerThemes: 'Player themes',
    viewAll: 'View all {n}',
    settings: 'Settings',
    alignment: 'Video alignment',
    glass: 'Glass controls',
    glassHint: 'Blur the video behind the controls',
    center: 'Center',
    top: 'Top',
    bottom: 'Bottom',
    left: 'Left',
    right: 'Right',
    loop: 'Loop',
    localAsset: 'Local asset',
    networkVideo: 'Network',
    backToSample: 'Back to sample',
    openVideo: 'Open video',
    urlHint: 'Paste a direct HTTPS media link, such as an MP4 file.',
    videoUrl: 'Video URL',
    optional: 'optional',
    invalidUrl: 'Enter a valid HTTPS video URL.',
    cancel: 'Cancel',
    open: 'Open',
    done: 'Done',
  );

  final String openUrl, playerThemes, viewAll, settings, alignment, glass;
  final String glassHint, center, top, bottom, left, right, loop;
  final String localAsset, networkVideo, backToSample, openVideo, urlHint;
  final String videoUrl, optional, invalidUrl, cancel, open, done;
}
