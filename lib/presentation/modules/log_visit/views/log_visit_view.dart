import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../controllers/log_visit_controller.dart';
import '../widgets/outcome_selector.dart';
import '../widgets/photo_picker_card.dart';

class LogVisitView extends GetView<LogVisitController> {
  const LogVisitView({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: GestureDetector(
        onTap: FocusScope.of(context).unfocus,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Log a visit'),
            leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Cancel', onPressed: controller.close),
          ),
          body: Form(
            key: controller.formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
              children: [
                Obx(
                  () => PhotoPickerCard(
                    photoPath: controller.photoPath.value,
                    onPick: controller.pickPhoto,
                    onRemove: controller.removePhoto,
                  ),
                ),
                const _Label('Shop name'),
                TextFormField(
                  controller: controller.shopNameController,
                  validator: controller.validateShopName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Sharma General Store',
                    prefixIcon: Icon(Icons.storefront_rounded),
                  ),
                ),
                const _Label('Outcome'),
                Obx(
                  () => OutcomeSelector(
                    selected: controller.outcome.value,
                    onSelected: controller.selectOutcome,
                    showError: controller.showOutcomeError.value,
                  ),
                ),
                const _Label('Note'),
                TextFormField(
                  controller: controller.noteController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: LogVisitController.noteMaxLength,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Stock levels, who you met, what to follow up on…',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: const _SaveBar(),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl + 2, bottom: AppSpacing.sm, left: 2),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(color: AppColors.inkSoft, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1),
      ),
    );
  }
}

class _SaveBar extends GetView<LogVisitController> {
  const _SaveBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Obx(
                () => FilledButton.icon(
                  onPressed: controller.isSaving.value ? null : controller.save,
                  icon: controller.isSaving.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(controller.isSaving.value ? 'Saving…' : 'Save visit'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Obx(() {
                final online = controller.isOnline.value;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(online ? Icons.cloud_upload_rounded : Icons.lock_rounded, size: 14, color: AppColors.inkMuted),
                    const SizedBox(width: 6),
                    Text(
                      online ? 'Saved on this phone, then synced' : 'Offline: saved on this phone, syncs later',
                      style: const TextStyle(color: AppColors.inkMuted, fontSize: 12.5),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
