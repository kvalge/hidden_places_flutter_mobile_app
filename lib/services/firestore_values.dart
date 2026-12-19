/// Copies a Firestore document into a map the models can read.
///
/// Firestore types each value as dynamic. The copy is `Map<String, Object?>`
/// so the models do not depend on dynamic.
Map<String, Object?> firestoreObjectMap(Map<String, dynamic> data) {
  final Map<String, Object?> copy = <String, Object?>{};
  for (final String key in data.keys) {
    // The cast leaves dynamic at this boundary. The model then sees Object?.
    copy[key] = data[key] as Object?;
  }
  return copy;
}
