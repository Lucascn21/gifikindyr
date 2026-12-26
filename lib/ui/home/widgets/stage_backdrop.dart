import 'dart:io';

import 'package:flutter/material.dart';

/// Builds a RepaintBoundary-isolated video thumbnail/frame backdrop if available.
Widget? buildStageBackdrop({String? localFramePath, String? thumbnailUrl}) {
  if (localFramePath != null) {
    return RepaintBoundary(
      child: Image.file(
        File(localFramePath),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
  if (thumbnailUrl != null) {
    return RepaintBoundary(
      child: Image.network(
        thumbnailUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
  return null;
}
