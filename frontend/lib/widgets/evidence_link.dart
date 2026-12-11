import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// Chip tautan bukti. Menampilkan nama situs dan membuka alamatnya di tab baru.
class EvidenceLink extends StatelessWidget {
  final String url;
  const EvidenceLink({super.key, required this.url});

  String get _host {
    final host = Uri.tryParse(url)?.host ?? url;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  // Situs repositori kode mendapat ikon kode, selain itu ikon tautan keluar
  bool get _isRepository {
    final h = _host.toLowerCase();
    return h == 'github.com' || h == 'gitlab.com' || h == 'bitbucket.org';
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: url,
      child: ActionChip(
        avatar: Icon(_isRepository ? Icons.code : Icons.open_in_new, size: 18),
        label: Text(
          'Bukti: $_host',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: () async {
          final uri = Uri.tryParse(url);
          if (uri == null) return;
          await launchUrl(uri, webOnlyWindowName: '_blank');
        },
      ),
    );
  }
}
