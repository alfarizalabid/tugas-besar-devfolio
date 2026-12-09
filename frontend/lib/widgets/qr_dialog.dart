import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

// Menampilkan kode QR untuk link portofolio. Dosen cukup memindainya dengan kamera ponsel.
Future<void> showPortfolioQr(BuildContext context, String link, {String? name}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _QrDialog(link: link, name: name),
  );
}

class _QrDialog extends StatefulWidget {
  final String link;
  final String? name;
  const _QrDialog({required this.link, this.name});

  @override
  State<_QrDialog> createState() => _QrDialogState();
}

class _QrDialogState extends State<_QrDialog> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.link));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = (MediaQuery.sizeOf(context).shortestSide * 0.6).clamp(200.0, 320.0);
    final host = Uri.tryParse(widget.link)?.host ?? '';
    // Alamat lokal tidak bisa dibuka dari ponsel lain
    final isLocal = host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.qr_code_2, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text('Kode QR portofolio',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 4),
            Text(
              widget.name == null || widget.name!.isEmpty
                  ? 'Pindai dengan kamera ponsel untuk membuka portofolio.'
                  : 'Pindai dengan kamera ponsel untuk membuka portofolio ${widget.name}.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: QrImageView(
                  data: widget.link,
                  version: QrVersions.auto,
                  size: size,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(widget.link, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            if (isLocal) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.warning_amber_rounded, size: 20, color: theme.colorScheme.onErrorContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Link ini memakai alamat lokal sehingga tidak bisa dibuka dari ponsel. '
                      'Untuk demo, buka aplikasi lewat alamat ngrok lalu tampilkan kode QR dari sana.',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onErrorContainer),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(
                onPressed: _copy,
                icon: Icon(_copied ? Icons.check : Icons.copy, size: 18),
                label: Text(_copied ? 'Tersalin' : 'Salin link'),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup')),
            ]),
          ]),
        ),
      ),
    );
  }
}