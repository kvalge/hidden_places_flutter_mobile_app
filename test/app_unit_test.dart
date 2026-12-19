import 'package:flutter_test/flutter_test.dart';

import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/utils/validators.dart';

void main() {
  test(
    'email validator rejects empty text and a value that is not an email',
    () {
      // Empty text fails, "not-an-email" fails, and a normal address passes.
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('not-an-email'), isNotNull);
      expect(validateEmail('ada@example.com'), isNull);
    },
  );

  test('password validator rejects a short password and one with no digit', () {
    // Fewer than 8 characters fails, 8 letters with no digit fail, and a
    // password of 8 or more characters that includes a digit passes.
    expect(validatePassword('short1'), isNotNull);
    expect(validatePassword('password'), isNotNull);
    expect(validatePassword('password1'), isNull);
  });

  test('a place equals the original after toMap and fromMap', () {
    // Writing the place to a map and reading it back must keep every field,
    // including the photo links.
    final PlaceModel place = PlaceModel(
      id: 'place-1',
      name: 'Hidden cove',
      country: 'Estonia',
      area: 'Saaremaa',
      description: 'A quiet shore.',
      howToGetThere: 'Follow the path.',
      extraInfo: '',
      latitude: 58.2,
      longitude: 22.5,
      imageUrls: <String>[
        'https://example.com/a.jpg',
        'https://example.com/b.jpg',
      ],
      authorId: 'user-1',
      authorName: 'Ada',
      status: PlaceStatus.pending,
      createdAt: DateTime.utc(2026, 11, 29, 12),
      updatedAt: DateTime.utc(2026, 11, 29, 12),
    );
    final PlaceModel restored = PlaceModel.fromMap(place.id, place.toMap());
    expect(restored, place);
    expect(restored.imageUrls, place.imageUrls);
  });
}
