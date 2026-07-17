import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Desktop enhancement that becomes a plain child on future mobile targets.
class LocalCsvDropTarget extends StatelessWidget {
  const LocalCsvDropTarget({
    required this.child,
    required this.enabled,
    required this.onEntered,
    required this.onExited,
    required this.onFiles,
    super.key,
  });

  final Widget child;
  final bool enabled;
  final VoidCallback onEntered;
  final VoidCallback onExited;
  final Future<void> Function(List<XFile> files) onFiles;

  bool get _supportsDrop {
    if (kIsWeb) return true;
    return switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportsDrop) return child;
    return DropTarget(
      enable: enabled,
      onDragEntered: (_) => onEntered(),
      onDragExited: (_) => onExited(),
      onDragDone: (details) => onFiles(details.files),
      child: child,
    );
  }
}
