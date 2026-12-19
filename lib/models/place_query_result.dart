import 'package:hidden_places_travel_app/models/place_model.dart';

/// One emission from a places stream.
///
/// [isFromCache] is true when Firestore has not confirmed this snapshot with
/// the server. [PlacesProvider] uses that flag to decide that the phone is
/// offline. [errorMessage] can also be set when one document was skipped.
/// The places that could be read stay in [places]. A skipped document is not
/// an offline signal.
class PlaceQueryResult {
  /// A list from one snapshot. [errorMessage] is set when a document was skipped.
  const PlaceQueryResult({
    required this.places,
    required this.isFromCache,
    this.errorMessage,
  });

  /// A listen failure. [places] is empty because no snapshot could be used.
  const PlaceQueryResult.failure(this.errorMessage, {required this.isFromCache})
    : places = const <PlaceModel>[];

  /// Places in this snapshot that could be read. Not sorted.
  ///
  /// The provider sorts them in Dart. A document that could not be parsed is
  /// left out, and [errorMessage] explains that.
  final List<PlaceModel> places;

  /// True when this snapshot came from Firestore's cache rather than the server.
  final bool isFromCache;

  /// Plain English when a document was skipped or the listen failed.
  ///
  /// Null when every document in the snapshot was read.
  final String? errorMessage;

  /// True when [errorMessage] is set.
  bool get hasError => errorMessage != null;
}
