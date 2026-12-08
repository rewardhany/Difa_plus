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

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} • $h:$min';
  }

  void _openHistorySheet(BuildContext context, ConversionController controller) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return ChangeNotifierProvider.value(
          value: controller,
          child: Consumer<ConversionController>(
            builder: (ctx, c, _) {
              final theme = Theme.of(ctx);
              return DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.65,
                minChildSize: 0.4,
                maxChildSize: 0.9,
                builder: (_, scrollController) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: theme.dividerColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.history,
                                color: AppColors.primary, size: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Riwayat Konversi (${c.history.length})',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tutup riwayat',
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.of(sheetContext).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (c.history.isEmpty)
                          const Expanded(
                            child: Center(
                              child: Text(
                                'Belum ada riwayat materi yang dikonversi.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: ListView.separated(
                              controller: scrollController,
                              itemCount: c.history.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final item = c.history[index];
                                final isSelected =
                                    item.id == c.activeHistoryId &&
                                        c.status == ConversionStatus.success;
                                return Semantics(
                                  button: true,
                                  label:
                                      'Buka riwayat konversi ${item.fileName}, tanggal ${_formatDate(item.createdAt)}',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () {
                                      c.selectHistory(item);
                                      Navigator.of(sheetContext).pop();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 12),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        color: isSelected
                                            ? AppColors.primary
                                                .withValues(alpha: 0.12)
                                            : theme.colorScheme.surface,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : theme.dividerColor,
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.article_outlined,
                                            color: isSelected
                                                ? AppColors.primary
                                                : theme.iconTheme.color,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.fileName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme.bodyMedium
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  _formatDate(item.createdAt),
                                                  style:
                                                      theme.textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip:
                                                'Hapus riwayat ${item.fileName}',
                                            constraints: const BoxConstraints(
                                                minWidth: 48, minHeight: 48),
                                            icon: const Icon(
                                                Icons.delete_outline),
                                            onPressed: () =>
                                                c.deleteHistory(item.id),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ConversionController>();
    final converting = c.status == ConversionStatus.converting;
    final hasResult = c.status == ConversionStatus.success;
    final theme = Theme.of(context);
    final historyLabel =
        c.history.isEmpty ? 'Riwayat' : 'Riwayat (${c.history.length})';
    final bottomNavClearance = MediaQuery.paddingOf(context).bottom + 104;

    // Mode 1: Sudah ada hasil konversi -> kotak teks lega di atas, semua tombol tepat di atas navbar
    if (hasResult) {
      return Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottomNavClearance),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.description,
                            size: 20, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.fileName ?? 'Hasil Konversi',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          c.resultText ?? '',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.55,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Baris kontrol suara di zona jempol
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: c.speak,
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Bacakan'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: c.stop,
                      icon: const Icon(Icons.stop),
                      label: const Text('Berhenti'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Baris ganti materi / buka riwayat tepat di atas navbar
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: c.pickMaterial,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Materi Baru'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _openHistorySheet(context, c),
                      icon: const Icon(Icons.history),
                      label: Text(historyLabel),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Mode 2: Belum ada hasil -> semua elemen & tombol terpusat di tengah layar (aman dari navbar)
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(28, 24, 28, bottomNavClearance + 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(
              child: Icon(
                Icons.auto_awesome,
                size: 64,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'AI Konversi',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ubah materi kuliah (PPT, PDF, atau TXT) menjadi audio dan narasi aksesibel.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: FilledButton.icon(
                onPressed: converting ? null : c.pickMaterial,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pilih Materi'),
              ),
            ),
            if (c.history.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed:
                      converting ? null : () => _openHistorySheet(context, c),
                  icon: const Icon(Icons.history),
                  label: Text(historyLabel),
                ),
              ),
            ],
            if (converting) ...[
              const SizedBox(height: 20),
              Semantics(
                liveRegion: true,
                child: const Text('Memproses materi...'),
              ),
              const SizedBox(height: 10),
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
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
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}