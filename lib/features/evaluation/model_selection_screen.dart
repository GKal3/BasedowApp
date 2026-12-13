import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../router/app_routes.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/gradient_background.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import 'app_model.dart';

class ModelSelectionScreen extends ConsumerWidget {
  const ModelSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedModel = ref.watch(appModelProvider);
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 40,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Scegli il modello dell’app',
                          textAlign: TextAlign.center,
                          style: AppText.t(21, w: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Seleziona la modalità da usare per le valutazioni.',
                          textAlign: TextAlign.center,
                          style: AppText.t(14, c: AppColors.muted, h: 1.5),
                        ),
                        const SizedBox(height: 24),
                        for (final model in AppModel.values)
                          _ModelOption(
                            model: model,
                            selected: selectedModel == model,
                            onTap: () => ref
                                .read(appModelProvider.notifier)
                                .select(model),
                          ),
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: 'Continua',
                          onPressed: () => context.go(AppRoutes.patients),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 18,
                right: 18,
                child: Opacity(
                  opacity: 0.45,
                  child: Image.asset('assets/images/eye_mark.png', width: 43),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelOption extends StatelessWidget {
  const _ModelOption({
    required this.model,
    required this.selected,
    required this.onTap,
  });

  final AppModel model;
  final bool selected;
  final VoidCallback onTap;

  String get title => switch (model) {
    AppModel.simpleCamera => 'Fotocamera semplice',
    AppModel.currentCamera => 'Fotocamera attuale',
    AppModel.futureImplementation => 'Nuova implementazione (in sviluppo)',
  };

  String get description => switch (model) {
    AppModel.simpleCamera => 'Scatto senza guida in tempo reale.',
    AppModel.currentCamera => 'Scatto con guida e controllo del viso.',
    AppModel.futureImplementation =>
      'Per ora usa la fotocamera attuale come base.',
  };

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.orange : AppColors.sky300;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.sky50 : Colors.white,
        border: Border.all(color: color, width: selected ? 1.5 : 1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? AppColors.orange : AppColors.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.t(13, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: AppText.t(11.5, c: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
