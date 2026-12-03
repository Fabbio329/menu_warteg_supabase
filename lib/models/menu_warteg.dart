class MenuWarteg {
  final int id;
  final String namaMenu;
  final String kategori;
  final double harga;
  final int stok;
  final String fotoAsset;
  final bool aktif;

  const MenuWarteg({
    required this.id,
    required this.namaMenu,
    required this.kategori,
    required this.harga,
    required this.stok,
    required this.fotoAsset,
    required this.aktif,
  });

  factory MenuWarteg.fromMap(Map<String, dynamic> data) {
    return MenuWarteg(
      id: (data['id'] as num).toInt(),
      namaMenu: data['nama_menu'] as String,
      kategori: data['kategori'] as String,
      harga: (data['harga'] as num).toDouble(),
      stok: (data['stok'] as num).toInt(),
      fotoAsset: data['foto_asset'] as String,
      aktif: data['aktif'] as bool? ?? true,
    );
  }
}
