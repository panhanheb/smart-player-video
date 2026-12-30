import 'package:flutter/foundation.dart';

import 'source.dart';

/// One entry in the quality menu, such as HD, 2K or 4K.
///
/// Each quality is a separate encoding of the same video. The player cannot
/// add detail to a low resolution file.
@immutable
class SmartVideoQuality {
  const SmartVideoQuality(this.label, this.source);

  /// Short text for the toolbar and menu, for example `4K`.
  final String label;
  final SmartVideoSource source;

  @override
  bool operator ==(Object other) =>
      other is SmartVideoQuality &&
      label == other.label &&
      source == other.source;

  @override
  int get hashCode => Object.hash(label, source);
}
