import 'package:flutter/material.dart';

/// Maps a scene (child) point to viewport coordinates using the current transform.
Offset sceneToViewport(TransformationController controller, Offset scene) {
  return MatrixUtils.transformPoint(controller.value, scene);
}

/// Maps viewport coordinates to scene (child) coordinates.
Offset viewportToScene(TransformationController controller, Offset viewport) {
  return controller.toScene(viewport);
}

/// Converts between scene/widget coordinates and SVG path space for the map.
class MapCoordinateMapper {
  MapCoordinateMapper({required this.bounds});

  final Rect bounds;

  /// Scene/widget local point → SVG path space.
  Offset toSvgCoord(Offset scene, Size size) {
    final scaleX = size.width / bounds.width;
    final scaleY = size.height / bounds.height;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final dx = (size.width - bounds.width * scale) / 2;
    final dy = (size.height - bounds.height * scale) / 2;
    return Offset(
      (scene.dx - dx) / scale + bounds.left,
      (scene.dy - dy) / scale + bounds.top,
    );
  }

  /// SVG path space → scene/widget local point.
  Offset fromSvgCoord(Offset svg, Size size) {
    final scaleX = size.width / bounds.width;
    final scaleY = size.height / bounds.height;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final dx = (size.width - bounds.width * scale) / 2;
    final dy = (size.height - bounds.height * scale) / 2;
    return Offset(
      (svg.dx - bounds.left) * scale + dx,
      (svg.dy - bounds.top) * scale + dy,
    );
  }
}
