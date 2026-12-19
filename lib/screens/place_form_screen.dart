import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:hidden_places_travel_app/app/app_colors.dart';
import 'package:hidden_places_travel_app/app/app_spacing.dart';
import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/countries.dart';
import 'package:hidden_places_travel_app/app/routes.dart';
import 'package:hidden_places_travel_app/models/place_model.dart';
import 'package:hidden_places_travel_app/models/user_model.dart';
import 'package:hidden_places_travel_app/providers/auth_provider.dart';
import 'package:hidden_places_travel_app/providers/places_provider.dart';
import 'package:hidden_places_travel_app/services/image_upload_service.dart';
import 'package:hidden_places_travel_app/services/location_service.dart';
import 'package:hidden_places_travel_app/services/place_repository.dart';
import 'package:hidden_places_travel_app/utils/validators.dart';
import 'package:hidden_places_travel_app/widgets/error_view.dart';
import 'package:hidden_places_travel_app/widgets/loading_view.dart';
import 'package:hidden_places_travel_app/widgets/screen_scaffold.dart';

/// Form for a new place, or the same form filled with an existing place.
///
/// [placeId] is null when adding. A saved place is pending, so it does not
/// appear on Home until an admin approves it. The back arrow returns to the
/// screen that opened this one.
class PlaceFormScreen extends StatelessWidget {
  /// Creates the add form, or the edit form when [placeId] is set.
  const PlaceFormScreen({this.placeId, super.key});

  /// Place being edited, or null when this screen adds a new place.
  final String? placeId;

  @override
  Widget build(BuildContext context) {
    final String? id = placeId;
    if (id == null) {
      return const _AddPlaceForm();
    }
    return _EditPlaceGate(placeId: id);
  }
}

/// Loads [placeId] and opens the shared form only for its author.
class _EditPlaceGate extends StatefulWidget {
  /// Creates the gate for [placeId].
  const _EditPlaceGate({required this.placeId});

  /// Firestore document id from the path.
  final String placeId;

  @override
  State<_EditPlaceGate> createState() => _EditPlaceGateState();
}

class _EditPlaceGateState extends State<_EditPlaceGate> {
  bool _loading = true;
  String? _error;
  PlaceModel? _place;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Reads the place, then refuses the screen when this person is not the author.
  Future<void> _load() async {
    final String id = widget.placeId;
    final BuildContext screen = context;
    final PlacesProvider places = context.read<PlacesProvider>();
    final AuthProvider auth = context.read<AuthProvider>();
    try {
      final PlaceModel place = await places.loadPlace(id);
      if (!screen.mounted || widget.placeId != id) {
        return;
      }
      final String? uid = auth.user?.uid;
      if (uid == null || uid != place.authorId) {
        _showMessage(screen, AppStrings.editNotAuthor);
        _leave(screen);
        return;
      }
      setState(() {
        _place = place;
        _loading = false;
        _error = null;
      });
    } on PlaceFailure catch (error) {
      if (!screen.mounted || widget.placeId != id) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!screen.mounted || widget.placeId != id) {
        return;
      }
      setState(() {
        _loading = false;
        _error = AppStrings.placesLoadFailed;
      });
    }
  }

  /// Shows [message] and leaves this screen.
  void _showMessage(BuildContext screen, String message) {
    ScaffoldMessenger.of(screen).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Returns to the previous screen, or home when this screen was opened directly.
  void _leave(BuildContext screen) {
    if (screen.canPop()) {
      screen.pop();
      return;
    }
    screen.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final PlaceModel? place = _place;
    if (_loading || place == null) {
      return ScreenScaffold(
        title: AppStrings.editPlace,
        scroll: false,
        child: _loading
            ? const LoadingView()
            : ErrorView(
                message: _error ?? AppStrings.placesLoadFailed,
                onRetry: _load,
              ),
      );
    }
    return _AddPlaceForm(existing: place);
  }
}

/// Fields for a new place, and the same fields when editing [existing].
///
/// A [State] object stays alive while this screen is shown, so the typed
/// text is not lost on each rebuild. [dispose] releases the controllers.
class _AddPlaceForm extends StatefulWidget {
  /// Creates the form. [existing] is null when adding.
  const _AddPlaceForm({this.existing});

  /// Place being edited. Null means this form creates a place.
  final PlaceModel? existing;

  @override
  State<_AddPlaceForm> createState() => _AddPlaceFormState();
}

class _AddPlaceFormState extends State<_AddPlaceForm> {
  /// A place can have at most this many photos. Zero is allowed.
  static const int _maxPhotos = 5;

  /// Longest side of a picked photo, in pixels. Matches the Cloudinary limit.
  static const double _photoMaxWidth = 1600;

  /// JPEG quality from 0 to 100. Lower makes the upload smaller.
  static const int _photoQuality = 80;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _directionsController = TextEditingController();
  final TextEditingController _extraController = TextEditingController();
  final TextEditingController _latitudeController = TextEditingController();
  final TextEditingController _longitudeController = TextEditingController();

  /// Country chosen in the dropdown. Null until the person picks one.
  String? _country;

  /// Photos on this form, saved links first and newly picked photos after.
  final List<_ChosenPhoto> _photos = <_ChosenPhoto>[];

  /// True while photos upload or the place is saved, so Save cannot run twice.
  bool _saving = false;

  /// True while GPS is being read, so the location button cannot be tapped twice.
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final PlaceModel? existing = widget.existing;
    if (existing == null) {
      return;
    }
    _nameController.text = existing.name;
    _areaController.text = existing.area;
    _descriptionController.text = existing.description;
    _directionsController.text = existing.howToGetThere;
    _extraController.text = existing.extraInfo;
    _latitudeController.text = existing.latitude.toString();
    _longitudeController.text = existing.longitude.toString();
    _country = existing.country;
    for (final String url in existing.imageUrls) {
      _photos.add(_ChosenPhoto.saved(url));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _descriptionController.dispose();
    _directionsController.dispose();
    _extraController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  /// Checks the fields, then asks [PlacesProvider] to save the place.
  Future<void> _submit() async {
    if (_saving || context.read<PlacesProvider>().isOffline) {
      return;
    }
    // validate() shows each field's error under the field.
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      return;
    }
    final UserModel? user = context.read<AuthProvider>().user;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(AppStrings.notSignedIn)));
      return;
    }
    // The validators already accepted these. parseDecimal turns a comma
    // into a dot, which double.tryParse cannot do on its own.
    final double? latitude = parseDecimal(_latitudeController.text);
    final double? longitude = parseDecimal(_longitudeController.text);
    final String? country = _country?.trim();
    if (latitude == null ||
        longitude == null ||
        country == null ||
        country.isEmpty) {
      return;
    }
    setState(() => _saving = true);
    // Keep this context. After each await, context.mounted says whether
    // the screen is still here. A later context lookup is not that check.
    final BuildContext screen = context;
    final PlacesProvider places = context.read<PlacesProvider>();
    // Copy the list so a later edit cannot change the batch being uploaded.
    final List<String> kept = <String>[
      for (final _ChosenPhoto photo in _photos)
        if (photo.url != null) photo.url!,
    ];
    final List<PendingPlaceImage> fresh = <PendingPlaceImage>[
      for (final _ChosenPhoto photo in _photos)
        if (photo.image != null) photo.image!,
    ];
    final List<String> uploaded;
    try {
      // Upload only new photos. A saved link is kept. A throw means the
      // place is not saved.
      uploaded = await places.uploadPlaceImages(fresh);
    } on ImageUploadFailure catch (error) {
      if (!screen.mounted) {
        return;
      }
      setState(() => _saving = false);
      _showMessage(screen, error.message);
      return;
    } catch (_) {
      if (!screen.mounted) {
        return;
      }
      setState(() => _saving = false);
      _showMessage(screen, AppStrings.photosUploadFailed);
      return;
    }
    if (!screen.mounted) {
      return;
    }

    final DateTime now = DateTime.now().toUtc();
    final PlaceModel? existing = widget.existing;
    final PlaceModel place = PlaceModel(
      id: existing?.id ?? '',
      name: _nameController.text.trim(),
      country: country,
      area: _areaController.text.trim(),
      description: _descriptionController.text.trim(),
      howToGetThere: _directionsController.text.trim(),
      extraInfo: _extraController.text.trim(),
      latitude: latitude,
      longitude: longitude,
      imageUrls: <String>[...kept, ...uploaded],
      authorId: existing?.authorId ?? user.uid,
      authorName: existing?.authorName ?? user.displayName.trim(),
      status: PlaceStatus.pending,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      if (existing == null) {
        await places.addPlace(place);
      } else {
        await places.updatePlace(place);
      }
    } on PlaceFailure catch (error) {
      if (!screen.mounted) {
        return;
      }
      setState(() => _saving = false);
      ScaffoldMessenger.of(screen)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return;
    } catch (_) {
      if (!screen.mounted) {
        return;
      }
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        screen,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.placeSaveFailed)));
      return;
    }
    if (!screen.mounted) {
      return;
    }
    ScaffoldMessenger.of(screen).showSnackBar(
      SnackBar(
        content: Text(
          existing == null
              ? AppStrings.placeSubmitted
              : AppStrings.placeUpdated,
        ),
      ),
    );
    screen.pop();
  }

  /// Opens the camera for one photo. Canceling adds nothing.
  Future<void> _pickCamera() async {
    if (_saving || _photos.length >= _maxPhotos) {
      return;
    }
    final BuildContext screen = context;
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: _photoMaxWidth,
        imageQuality: _photoQuality,
      );
    } catch (_) {
      if (!screen.mounted) {
        return;
      }
      _showMessage(screen, AppStrings.cameraUnavailable);
      return;
    }
    if (!screen.mounted || file == null) {
      return;
    }
    await _addFiles(screen, <XFile>[file], pickedTooMany: false);
  }

  /// Opens the gallery. Only the slots still left, out of 5, are kept.
  Future<void> _pickGallery() async {
    if (_saving || _photos.length >= _maxPhotos) {
      return;
    }
    final int remaining = _maxPhotos - _photos.length;
    final BuildContext screen = context;
    final List<XFile> files;
    try {
      files = await _picker.pickMultiImage(
        maxWidth: _photoMaxWidth,
        imageQuality: _photoQuality,
        // Some phones ignore this, so the list is trimmed again below.
        limit: remaining,
      );
    } catch (_) {
      if (!screen.mounted) {
        return;
      }
      _showMessage(screen, AppStrings.galleryUnavailable);
      return;
    }
    if (!screen.mounted || files.isEmpty) {
      return;
    }
    await _addFiles(
      screen,
      files.take(remaining).toList(),
      pickedTooMany: files.length > remaining,
    );
  }

  /// Reads [files] and appends the ones that fit. A bad file is skipped.
  Future<void> _addFiles(
    BuildContext screen,
    List<XFile> files, {
    required bool pickedTooMany,
  }) async {
    final List<_ChosenPhoto> added = <_ChosenPhoto>[];
    for (final XFile file in files) {
      if (_photos.length + added.length >= _maxPhotos) {
        break;
      }
      try {
        final Uint8List bytes = await file.readAsBytes();
        if (!screen.mounted) {
          return;
        }
        if (bytes.isEmpty) {
          _showMessage(screen, AppStrings.photoUnreadable);
          continue;
        }
        final String name = file.name.trim();
        added.add(
          _ChosenPhoto.picked(
            PendingPlaceImage(
              bytes: bytes,
              fileName: name.isEmpty ? 'photo.jpg' : name,
            ),
          ),
        );
      } catch (_) {
        if (!screen.mounted) {
          return;
        }
        _showMessage(screen, AppStrings.photoUnreadable);
      }
    }
    if (!screen.mounted) {
      return;
    }
    if (added.isNotEmpty) {
      setState(() => _photos.addAll(added));
    }
    if (pickedTooMany) {
      _showMessage(screen, AppStrings.tooManyPhotos);
    }
  }

  /// Fills latitude and longitude from GPS, replacing anything already typed.
  ///
  /// This stays available while offline. A position does not need the network.
  /// The written text is what Save later parses, including a comma if the
  /// person edits it afterwards.
  Future<void> _useMyLocation() async {
    if (_locating) {
      return;
    }
    setState(() => _locating = true);
    final BuildContext screen = context;
    final PlacesProvider places = context.read<PlacesProvider>();
    try {
      final DeviceLocation location = await places.currentLocation();
      if (!screen.mounted) {
        return;
      }
      // Six decimal places is enough for the form. Save reads this text
      // back with parseDecimal.
      _latitudeController.text = location.latitude.toStringAsFixed(6);
      _longitudeController.text = location.longitude.toStringAsFixed(6);
    } on LocationFailure catch (error) {
      if (!screen.mounted) {
        return;
      }
      _showMessage(screen, error.message);
    } catch (_) {
      if (!screen.mounted) {
        return;
      }
      _showMessage(screen, AppStrings.locationFailed);
    } finally {
      if (screen.mounted) {
        setState(() => _locating = false);
      }
    }
  }

  /// Shows [message] once. The form stays open.
  void _showMessage(BuildContext screen, String message) {
    ScaffoldMessenger.of(screen).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    // watch rebuilds the button when the phone goes offline, so Save
    // stops accepting taps. The typed text stays in the controllers.
    final bool offline = context.watch<PlacesProvider>().isOffline;
    final List<String> countryNames = <String>[
      // A stored country that is not in the fixed list must still be an item,
      // or the dropdown crashes when its value is missing.
      if (_country != null && !Countries.all.contains(_country)) _country!,
      ...Countries.all,
    ];
    return ScreenScaffold(
      title: widget.existing == null
          ? AppStrings.addPlace
          : AppStrings.editPlace,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: AppStrings.placeName,
              ),
              validator: validateRequired,
            ),
            const SizedBox(height: AppSpacing.medium),
            DropdownButtonFormField<String>(
              initialValue: _country,
              isExpanded: true,
              decoration: const InputDecoration(labelText: AppStrings.country),
              items: <DropdownMenuItem<String>>[
                for (final String name in countryNames)
                  DropdownMenuItem<String>(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              validator: validateRequired,
              onChanged: (String? value) {
                setState(() => _country = value);
              },
            ),
            const SizedBox(height: AppSpacing.medium),
            TextFormField(
              controller: _areaController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: AppStrings.area),
              validator: validateRequired,
            ),
            const SizedBox(height: AppSpacing.medium),
            _MultilineField(
              controller: _descriptionController,
              label: AppStrings.description,
              validator: validateRequired,
            ),
            const SizedBox(height: AppSpacing.medium),
            _MultilineField(
              controller: _directionsController,
              label: AppStrings.howToGetThere,
              validator: validateRequired,
            ),
            const SizedBox(height: AppSpacing.medium),
            _MultilineField(
              controller: _extraController,
              label: AppStrings.extraInfo,
            ),
            const SizedBox(height: AppSpacing.medium),
            ElevatedButton(
              // GPS does not use the network, so this stays enabled offline.
              // A null callback and the spinner stop a second tap.
              onPressed: _locating ? null : _useMyLocation,
              child: _locating
                  ? const SizedBox(
                      width: AppSpacing.medium,
                      height: AppSpacing.medium,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(AppStrings.useMyLocation),
            ),
            const SizedBox(height: AppSpacing.medium),
            TextFormField(
              controller: _latitudeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: AppStrings.latitude),
              validator: validateLatitude,
            ),
            const SizedBox(height: AppSpacing.medium),
            TextFormField(
              controller: _longitudeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: AppStrings.longitude,
              ),
              validator: validateLongitude,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.medium),
            _PhotoActions(
              enabled: !_saving && _photos.length < _maxPhotos,
              onCamera: _pickCamera,
              onGallery: _pickGallery,
            ),
            if (_photos.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.medium),
              SizedBox(
                height: AppSpacing.minTouchTarget * 2,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  separatorBuilder: (BuildContext context, int index) {
                    return const SizedBox(width: AppSpacing.small);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final _ChosenPhoto photo = _photos[index];
                    return _PhotoThumbnail(
                      bytes: photo.image?.bytes,
                      url: photo.url,
                      onRemove: _saving
                          ? null
                          : () {
                              setState(() => _photos.removeAt(index));
                            },
                    );
                  },
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.medium),
              child: ElevatedButton(
                // Offline saves are refused. A null callback shows the button
                // disabled. The spinner blocks a second tap while saving.
                onPressed: _saving || offline ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: AppSpacing.medium,
                        height: AppSpacing.medium,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(AppStrings.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tall text field. Description, directions and extra info use this.
///
/// [validator] is null for extra info, which may be left empty.
class _MultilineField extends StatelessWidget {
  /// Creates a multi-line field with [label].
  const _MultilineField({
    required this.controller,
    required this.label,
    this.validator,
  });

  /// Holds the typed text.
  final TextEditingController controller;

  /// Text shown on the field.
  final String label;

  /// Check run by the form, or null when the field is optional.
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      minLines: 3,
      // null lets the field grow. The page scroll view then moves it
      // above the keyboard, including in landscape.
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
      validator: validator,
    );
  }
}

/// Camera and gallery buttons. Both are disabled when five photos are chosen.
class _PhotoActions extends StatelessWidget {
  /// Creates the two buttons. [enabled] is false when no more photos fit.
  const _PhotoActions({
    required this.enabled,
    required this.onCamera,
    required this.onGallery,
  });

  /// When false, both buttons use a null callback.
  final bool enabled;

  /// Opens the camera.
  final VoidCallback onCamera;

  /// Opens the gallery.
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: ElevatedButton(
            onPressed: enabled ? onCamera : null,
            child: const Text(AppStrings.camera),
          ),
        ),
        const SizedBox(width: AppSpacing.medium),
        Expanded(
          child: ElevatedButton(
            onPressed: enabled ? onGallery : null,
            child: const Text(AppStrings.gallery),
          ),
        ),
      ],
    );
  }
}

/// One photo on the form: either a link already saved, or a photo just picked.
class _ChosenPhoto {
  /// A photo that is already stored. Saving it again does not upload it.
  const _ChosenPhoto.saved(this.url) : image = null;

  /// A photo picked on this visit. It is uploaded when the form is saved.
  const _ChosenPhoto.picked(this.image) : url = null;

  /// Cloudinary link, or null for a newly picked photo.
  final String? url;

  /// Bytes to upload, or null for a photo that is already stored.
  final PendingPlaceImage? image;
}

/// One chosen photo and the button that removes it.
class _PhotoThumbnail extends StatelessWidget {
  /// Creates a thumbnail. [url] is a saved photo. [bytes] is a new photo.
  const _PhotoThumbnail({required this.onRemove, this.bytes, this.url});

  /// Encoded photo, or null when [url] is shown instead.
  final Uint8List? bytes;

  /// Saved photo link, or null when [bytes] is shown instead.
  final String? url;

  /// Removes this photo, or null when the form is busy.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final double size = AppSpacing.minTouchTarget * 2;
    final Uint8List? bytes = this.bytes;
    final String? url = this.url;
    final Widget image;
    if (bytes != null) {
      image = Image.memory(bytes, fit: BoxFit.cover, errorBuilder: _failed);
    } else if (url != null) {
      image = Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder:
            (BuildContext context, Widget child, ImageChunkEvent? progress) {
              if (progress == null) {
                return child;
              }
              return const ColoredBox(
                color: AppColors.background,
                child: Center(
                  child: SizedBox(
                    width: AppSpacing.extraLarge,
                    height: AppSpacing.extraLarge,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            },
        errorBuilder: _failed,
      );
    } else {
      image = _failed(context, Object(), null);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: ClipRRect(
              borderRadius: AppSpacing.borderRadius,
              child: image,
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: AppStrings.removePhoto,
              onPressed: onRemove,
              color: AppColors.danger,
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        ],
      ),
    );
  }

  /// Icon used when a photo cannot be shown.
  static Widget _failed(BuildContext context, Object error, StackTrace? stack) {
    return const ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Icon(Icons.broken_image_outlined, color: AppColors.mutedText),
      ),
    );
  }
}
