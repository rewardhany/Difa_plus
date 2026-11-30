import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/conversion_controller.dart';
import '../../core/theme/app_theme.dart';

/// Boundary untuk UC-09 Convert Course Material.
/// Hanya menampilkan; logika ada di ConversionController.
class AiConversionPage extends StatelessWidget {
  const AiConversionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ConversionController(),
      child: const _AiConversionView(),
    );
  }
}

class _AiConversionView extends StatelessWidget {
  const _AiConversionView();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ConversionController>();
    final converting = c.status == ConversionStatus.converting;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(
              child: Icon(Icons.auto_awesome, size: 64, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'AI Konversi',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ubah materi kuliah (PPT atau PDF) menjadi audio sesuai kebutuhanmu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: FilledButton.icon(
                onPressed: converting ? null : c.pickMaterial,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pilih Materi'),
              ),
            ),
            if (converting) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: const Text('Memproses materi...'),
              ),
              const SizedBox(height: 8),
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: OutlinedButton.icon(
                  onPressed: c.cancelConversion,
                  icon: const Icon(Icons.close),
                  label: const Text('Batal'),
                ),
              ),
            ],
            if (c.status == ConversionStatus.cancelled) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: const Text('Konversi dibatalkan.'),
              ),
            ],
            if (c.status == ConversionStatus.error) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  c.errorMessage ?? 'Terjadi kesalahan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            if (c.status == ConversionStatus.success) ...[
              const SizedBox(height: 16),
              Text('Materi dipilih: ${c.fileName}', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 120),
                child: SingleChildScrollView(child: Text(c.resultText ?? '')),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 60,
                      child: FilledButton.icon(
                        onPressed: c.speak,
                        icon: const Icon(Icons.volume_up),
                        label: const Text('Bacakan'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 60,
                      child: OutlinedButton.icon(
                        onPressed: c.stop,
                        icon: const Icon(Icons.stop),
                        label: const Text('Berhenti'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}