import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/menu_warteg.dart';

class MenuWartegService {
  final SupabaseClient _client;
  MenuWartegService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  static const String bucketFoto = 'menu-warteg';

  Stream<List<MenuWarteg>> pantauMenu() {
    return _client
        .from('menu_warteg')
        .stream(primaryKey: ['id'])
        .eq('aktif', true)
        .order('nama_menu')
        .map((rows) => rows.map(MenuWarteg.fromMap).toList());
  }

  Future<void> tambahMenu({
    required String namaMenu,
    required String kategori,
    required double harga,
    required int stok,
    required String fotoAsset,
  }) async {
    await _client.from('menu_warteg').insert({
      'nama_menu': namaMenu,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'foto_asset': fotoAsset,
      'aktif': true,
    });
  }

  Future<void> ubahMenu({
    required int id,
    required String namaMenu,
    required String kategori,
    required double harga,
    required int stok,
    required String fotoAsset,
  }) async {
    await _client.from('menu_warteg').update({
      'nama_menu': namaMenu,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'foto_asset': fotoAsset,
    }).eq('id', id);
  }

  Future<void> hapusMenu(int id) async {
    await _client.from('menu_warteg').delete().eq('id', id);
  }

  Future<String> unggahFoto(Uint8List bytes, String namaFile) async {
    final extension = namaFile.contains('.')
        ? namaFile.split('.').last.toLowerCase()
        : 'jpg';
    final safeExtension = ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
        ? extension
        : 'jpg';
    final path = 'menu_${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    final contentType = switch (safeExtension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    // Upload bytes langsung, tidak membaca ulang file cache image_picker.
    await _client.storage.from(bucketFoto).uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );
    return _client.storage.from(bucketFoto).getPublicUrl(path);
  }
}
