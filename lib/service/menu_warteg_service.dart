import 'dart:io';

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
  try {
    final result = await _client
        .from('menu_warteg')
        .delete()
        .eq('id', id)
        .select('id');

    if (result.isEmpty) {
      throw Exception(
        'Menu tidak ditemukan atau tidak berhasil dihapus.'
      );
    }
  } catch (e) {
    throw Exception('Gagal menghapus menu: $e');
  }
  }

  Future<String> unggahFoto(File file) async {
    final extension = file.path.split('.').last.toLowerCase();
    final safeExtension = ['jpg', 'jpeg', 'png', 'webp'].contains(extension)
        ? extension
        : 'jpg';
    final path = 'menu_${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    final contentType = switch (safeExtension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    await _client.storage.from(bucketFoto).upload(
      path,
      file,
      fileOptions: FileOptions(contentType: contentType),
    );
    return _client.storage.from(bucketFoto).getPublicUrl(path);
  }
}
