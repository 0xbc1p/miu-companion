import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miu_companion/cat_character.dart';

void main() {
  testWidgets('vẽ được mọi loài × mọi cảm xúc (kể cả talking)', (tester) async {
    for (final species in Species.values) {
      for (final mood in CatMood.values) {
        for (final talking in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Center(
                child: SizedBox(
                  width: 320,
                  height: 300,
                  child: CatCharacter(
                    mood: mood,
                    talking: talking,
                    species: species,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull,
              reason: 'species=$species mood=$mood talking=$talking');
        }
      }
    }
  });
}
