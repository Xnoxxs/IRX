import 'package:flutter_test/flutter_test.dart';
import 'package:irx/core/widgets/part_illustration.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('every illustration kind paints without errors', (tester) async {
    for (final kind in ['bearing', 'belt', 'pulley', 'motor', 'pump', 'valve', 'hydraulic', 'cylinder', 'sensor',
        'electrical', 'fastener', 'gear', 'chain', 'coupling', 'shaft', 'unknown']) {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SizedBox(width: 160, height: 100, child: PartIllustration(kind: kind))),
      ));
      expect(tester.takeException(), isNull, reason: kind);
    }
  });
}
