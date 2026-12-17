import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/sync/sync_service.dart';
import '../../../../data/datasources/local/photo_store.dart';
import '../../../../domain/entities/visit.dart';
import '../../../../domain/entities/visit_outcome.dart';
import '../../../../domain/repositories/visit_repository.dart';
import '../../../shared/widgets/app_snack.dart';

class LogVisitController extends GetxController {
  LogVisitController({
    required VisitRepository repository,
    required SyncService syncService,
    required PhotoStore photoStore,
    ImagePicker? imagePicker,
  }) : _repository = repository,
       _sync = syncService,
       _photoStore = photoStore,
       _picker = imagePicker ?? ImagePicker();

  static const int noteMaxLength = 280;

  final VisitRepository _repository;
  final SyncService _sync;
  final PhotoStore _photoStore;
  final ImagePicker _picker;

  final formKey = GlobalKey<FormState>();
  final shopNameController = TextEditingController();
  final noteController = TextEditingController();

  final Rxn<VisitOutcome> outcome = Rxn<VisitOutcome>();

  /// Path of the picked photo in the picker's temporary location. Copied into
  /// [PhotoStore] only on save, so a cancelled form leaves no stray files.
  final RxnString photoPath = RxnString();

  final RxBool isSaving = false.obs;
  final RxBool showOutcomeError = false.obs;

  RxBool get isOnline => _sync.isOnline;

  void selectOutcome(VisitOutcome value) {
    outcome.value = value;
    showOutcomeError.value = false;
    HapticFeedback.selectionClick();
  }

  String? validateShopName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter the shop name';
    if (name.length < 2) return 'Shop name looks too short';
    return null;
  }

  Future<void> pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 80);
      if (file != null) photoPath.value = file.path;
    } on PlatformException catch (error) {
      _toast(
        error.code.contains('access_denied')
            ? 'Allow camera and photo access in Settings to attach a photo.'
            : "Couldn't open the ${source == ImageSource.camera ? 'camera' : 'gallery'}.",
      );
    }
  }

  void removePhoto() => photoPath.value = null;

  Future<void> save() async {
    if (isSaving.value) return;

    final formValid = formKey.currentState?.validate() ?? false;
    showOutcomeError.value = outcome.value == null;
    if (!formValid || outcome.value == null) {
      HapticFeedback.heavyImpact();
      return;
    }

    isSaving.value = true;
    try {
      final picked = photoPath.value;
      final photoFileName = picked == null ? null : await _photoStore.import(picked);

      final visit = await _repository.logVisit(
        shopName: shopNameController.text,
        outcome: outcome.value!,
        note: noteController.text,
        photoFileName: photoFileName,
      );

      // The visit is already safe on disk. Uploading is the sync service's
      // job, so the form doesn't wait for it.
      unawaited(_sync.requestSync());
      HapticFeedback.mediumImpact();
      close(result: visit);
    } catch (_) {
      _toast("Couldn't save the visit. Please try again.");
    } finally {
      isSaving.value = false;
    }
  }

  /// Leaves the form. Uses `closeOverlays` because if a GetX snackbar is ever
  /// showing, a plain `Get.back()` only dismisses the snackbar and leaves the
  /// form open, and saving again would log the same visit twice.
  void close({Visit? result}) => Get.back(result: result, closeOverlays: true);

  void _toast(String message) => AppSnack.show(message, icon: Icons.error_outline_rounded);

  @override
  void onClose() {
    shopNameController.dispose();
    noteController.dispose();
    super.onClose();
  }
}
