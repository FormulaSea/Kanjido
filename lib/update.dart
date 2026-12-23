import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class UpdateInfo {
  const UpdateInfo({required this.build, required this.url, required this.notes, required this.size});
  final int build;
  final String url;
  final String notes;
  final int size;
}

/// Açık sürüm reposundaki son APK'yı denetler, indirir ve kurulumu başlatır.
class Updater {
  Updater._();

  /// CI'da `--dart-define=BUILD_NUMBER=<run>` ile gömülür; yerel derlemede 0 (denetim yapılmaz).
  static const build = int.fromEnvironment('BUILD_NUMBER');
  static const repo = String.fromEnvironment('UPDATE_REPO', defaultValue: 'FormulaSea/FormulaSea-Releases-Repo');

  /// Ortak sürüm reposunda bu uygulamanın sürümleri bu önekle etiketlenir.
  static const tagPrefix = 'kanjido-';
  static bool shownThisLaunch = false;

  static int _num(String tag) => int.tryParse(RegExp(r'(\d+)$').firstMatch(tag)?.group(1) ?? '') ?? 0;

  /// Yalnızca Android: iOS'ta güncellemeleri SideStore kaynağı bildirir.
  static bool get supported => Platform.isAndroid && build > 0;

  static Future<UpdateInfo?> check() async {
    if (!supported) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse('https://api.github.com/repos/$repo/releases?per_page=30'));
      req.headers.set(HttpHeaders.userAgentHeader, 'Kanjido/$build');
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final all = (jsonDecode(await res.transform(utf8.decoder).join()) as List).cast<Map<String, dynamic>>();
      final mine = all.where((r) => (r['tag_name'] as String? ?? '').startsWith(tagPrefix) && r['draft'] != true).toList()
        ..sort((a, b) => _num(b['tag_name'] as String).compareTo(_num(a['tag_name'] as String)));
      if (mine.isEmpty) return null;
      final j = mine.first;
      final n = _num(j['tag_name'] as String);
      if (n <= build) return null;
      final assets = (j['assets'] as List? ?? []).cast<Map<String, dynamic>>();
      final apk = assets.where((a) => (a['name'] as String? ?? '').endsWith('.apk')).firstOrNull;
      if (apk == null) return null;
      return UpdateInfo(
        build: n,
        url: apk['browser_download_url'] as String,
        notes: (j['body'] as String? ?? '').trim(),
        size: apk['size'] as int? ?? 0,
      );
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  /// İndirir; ilerleme 0..1 olarak bildirilir. Bitince dosya yolunu döndürür.
  static Future<String> download(UpdateInfo u, void Function(double) onProgress) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/kanjido-${u.build}.apk');
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse(u.url));
      req.headers.set(HttpHeaders.userAgentHeader, 'Kanjido/$build');
      final res = await req.close();
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final total = res.contentLength > 0 ? res.contentLength : u.size;
      final sink = file.openWrite();
      var got = 0;
      var shown = -1;
      try {
        await for (final chunk in res) {
          sink.add(chunk);
          got += chunk.length;
          // Yüzde değiştikçe bildir: her parçada ekranı yeniden çizmeye gerek yok.
          final pct = total > 0 ? (got * 100 ~/ total) : 0;
          if (total > 0 && pct != shown) {
            shown = pct;
            onProgress(got / total);
          }
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && got < total) throw const HttpException('İndirme yarıda kesildi');
      return file.path;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Android kurulum ekranını açar. Hata varsa açıklamasını döndürür.
  static Future<String?> install(String path) async {
    final r = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
    return r.type == ResultType.done ? null : r.message;
  }
}
