import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/album/map_coordinate_utils.dart';

void main() {
  group('sceneToViewport / viewportToScene', () {
    test('identity matrix is a no-op', () {
      final ctrl = TransformationController();
      const point = Offset(100, 50);

      expect(sceneToViewport(ctrl, point), point);
      expect(viewportToScene(ctrl, point), point);
    });

    test('scale 2x maps scene to doubled viewport', () {
      final ctrl = TransformationController(Matrix4.diagonal3Values(2, 2, 1));
      const scene = Offset(50, 25);

      expect(sceneToViewport(ctrl, scene), const Offset(100, 50));
      expect(viewportToScene(ctrl, const Offset(100, 50)), scene);
    });

    test('translation is inverted correctly', () {
      final ctrl = TransformationController(
        Matrix4.translationValues(30, 20, 0),
      );
      const scene = Offset(10, 15);

      expect(viewportToScene(ctrl, const Offset(40, 35)), scene);
      expect(sceneToViewport(ctrl, scene), const Offset(40, 35));
    });
  });

  group('MapCoordinateMapper', () {
    const bounds = Rect.fromLTWH(0, 0, 400, 300);
    final mapper = MapCoordinateMapper(bounds: bounds);
    const size = Size(400, 400);

    test('fromSvgCoord and toSvgCoord round-trip', () {
      const svg = Offset(200, 150);
      final scene = mapper.fromSvgCoord(svg, size);
      final back = mapper.toSvgCoord(scene, size);

      expect(back.dx, closeTo(svg.dx, 0.01));
      expect(back.dy, closeTo(svg.dy, 0.01));
    });

    test('scene center maps near SVG bounds center when aspect fits width', () {
      final sceneCenter = mapper.fromSvgCoord(const Offset(200, 150), size);
      expect(sceneCenter.dx, closeTo(200, 1));
      expect(sceneCenter.dy, greaterThan(150));
    });
  });
}
