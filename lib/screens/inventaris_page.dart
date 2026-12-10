import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/menu_warteg.dart';
import 'form_menu_page.dart';
import '../service/menu_warteg_service.dart';
import '../theme/app_colors.dart';

class InventarisPage extends StatefulWidget {
  const InventarisPage({super.key});

  @override
  State<InventarisPage> createState() => _InventarisPageState();
}

class _InventarisPageState extends State<InventarisPage> {
  final MenuWartegService _service = MenuWartegService();
  final TextEditingController _cariController = TextEditingController();
  String _pencarian = '';
  String _kategoriDipilih = 'Semua';
  // Menyimpan ID yang sudah berhasil dihapus agar kartu langsung hilang,
  // termasuk ketika event DELETE tidak diteruskan oleh Supabase Realtime.
  final Set<int> _menuDihapusLokal = <int>{};
  late Stream<List<MenuWarteg>> _menuStream;
  int _streamRevision = 0;

  static final _rupiah = NumberFormat.currency(
    locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0,
  );

  static const _kategori = <String, IconData>{
    'Semua': Icons.grid_view_rounded,
    'Lauk': Icons.set_meal_rounded,
    'Sayuran': Icons.eco_rounded,
    'Gorengan': Icons.ramen_dining_rounded,
    'Sambal': Icons.local_fire_department_rounded,
    'Minuman': Icons.local_cafe_rounded,
  };

  @override
  void initState() {
    super.initState();
    _menuStream = _service.pantauMenu();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaFormTambah,
        backgroundColor: AppColors.greenDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Menu', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: StreamBuilder<List<MenuWarteg>>(
          key: ValueKey(_streamRevision),
          stream: _menuStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _errorState(snapshot.error.toString());
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.green),
              );
            }

            // Saring ID yang sudah berhasil dihapus dari database.
            // Ini memastikan UI langsung konsisten walaupun stream DELETE
            // tidak mengirim event ke client (misalnya karena kebijakan RLS).
            final semua = snapshot.data!
                .where((menu) => !_menuDihapusLokal.contains(menu.id))
                .toList();
            final totalStok = semua.fold<int>(0, (sum, m) => sum + m.stok);
            final stokMenipis = semua.where((m) => m.stok <= 5).length;
            final hasilCari = semua.where((m) {
              final query = _pencarian.toLowerCase();
              final cocokCari = m.namaMenu.toLowerCase().contains(query) ||
                  m.kategori.toLowerCase().contains(query);
              final cocokKategori = _kategoriDipilih == 'Semua' ||
                  m.kategori == _kategoriDipilih;
              return cocokCari && cocokKategori;
            }).toList();

            return RefreshIndicator(
              color: AppColors.green,
              onRefresh: () async {
                // Stream Supabase tetap aktif; tarik layar untuk memberi feedback.
                await Future<void>.delayed(const Duration(milliseconds: 450));
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _topBar(),
                          const SizedBox(height: 24),
                          _heroBanner(semua.length),
                          const SizedBox(height: 20),
                          _stats(totalMenu: semua.length, totalStok: totalStok, menipis: stokMenipis),
                          const SizedBox(height: 25),
                          Row(
                            children: [
                              const Expanded(
                                child: Text('Menu hari ini', style: TextStyle(
                                  color: AppColors.ink, fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                )),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.softGreen,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(children: const [
                                  Icon(Icons.wifi, size: 14, color: AppColors.greenDark),
                                  SizedBox(width: 5),
                                  Text('Live sync', style: TextStyle(
                                    color: AppColors.greenDark, fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  )),
                                ]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _searchBox(),
                          const SizedBox(height: 14),
                          _categoryPicker(semua),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_kategoriDipilih == 'Semua' ? 'Semua hidangan' : _kategoriDipilih,
                                style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 16)),
                              Text('${hasilCari.length} menu', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  if (hasilCari.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: Text('Menu tidak ditemukan', style: TextStyle(color: AppColors.muted))),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _menuCard(hasilCari[index]),
                          ),
                          childCount: hasilCari.length,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(15)),
          child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 25),
        ),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
          Text('DAPUR NUSANTARA', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900, letterSpacing: 1.1, fontSize: 15)),
          SizedBox(height: 2),
          Text('Inventaris warteg', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ])),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
          child: IconButton(
            tooltip: 'Status sinkronisasi',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Data tersinkronisasi langsung dari Supabase.')),
            ),
            icon: const Icon(Icons.sync_rounded, color: AppColors.greenDark),
          ),
        ),
      ],
    );
  }

  Widget _heroBanner(int jumlahMenu) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          colors: [AppColors.greenDark, AppColors.green],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: AppColors.green.withOpacity(.20), blurRadius: 18, offset: const Offset(0, 9))],
      ),
      child: Stack(
        children: [
          Positioned(right: -12, bottom: -23, child: Icon(Icons.ramen_dining_rounded, size: 130, color: Colors.white.withOpacity(.13))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(20)),
              child: const Text('SELAMAT DATANG 👋', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .8)),
            ),
            const SizedBox(height: 13),
            const Text('Sajian lezat,\nstok selalu terpantau.', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.15, fontWeight: FontWeight.w900)),
            const SizedBox(height: 9),
            Text('$jumlahMenu pilihan menu tersedia hari ini', style: TextStyle(color: Colors.white.withOpacity(.86), fontSize: 12)),
          ]),
        ],
      ),
    );
  }

  Widget _stats({required int totalMenu, required int totalStok, required int menipis}) {
    return Row(children: [
      Expanded(child: _statCard(Icons.restaurant_rounded, '$totalMenu', 'Jenis menu', AppColors.green)),
      const SizedBox(width: 9),
      Expanded(child: _statCard(Icons.inventory_2_rounded, '$totalStok', 'Total stok', AppColors.orange)),
      const SizedBox(width: 9),
      Expanded(child: _statCard(Icons.warning_amber_rounded, '$menipis', 'Menipis', AppColors.red)),
    ]);
  }

  Widget _statCard(IconData icon, String value, String label, Color accent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 13, 8, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: accent, size: 19),
        const SizedBox(height: 9),
        Text(value, style: const TextStyle(color: AppColors.ink, fontSize: 21, fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _searchBox() {
    return TextField(
      controller: _cariController,
      onChanged: (value) => setState(() => _pencarian = value.trim()),
      decoration: InputDecoration(
        hintText: 'Cari ayam goreng, sayur, minuman...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.green),
        suffixIcon: _pencarian.isEmpty ? null : IconButton(
          onPressed: () { _cariController.clear(); setState(() => _pencarian = ''); },
          icon: const Icon(Icons.close_rounded),
        ),
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: AppColors.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: AppColors.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: AppColors.green, width: 1.5)),
      ),
    );
  }

  Widget _categoryPicker(List<MenuWarteg> menus) {
    final available = ['Semua', ..._kategori.keys.where((k) => k != 'Semua' && menus.any((m) => m.kategori == k))];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: available.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final name = available[index];
          final selected = name == _kategoriDipilih;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            child: ChoiceChip(
              avatar: Icon(_kategori[name] ?? Icons.restaurant, size: 16, color: selected ? Colors.white : AppColors.greenDark),
              label: Text(name), selected: selected, showCheckmark: false,
              selectedColor: AppColors.greenDark,
              backgroundColor: Colors.white,
              side: BorderSide(color: selected ? AppColors.greenDark : AppColors.line),
              labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink, fontWeight: FontWeight.w700, fontSize: 12),
              onSelected: (_) => setState(() => _kategoriDipilih = name),
            ),
          );
        },
      ),
    );
  }

  Widget _menuCard(MenuWarteg menu) {
    final habis = menu.stok <= 0;
    final menipis = menu.stok > 0 && menu.stok <= 5;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showMenuDetail(menu),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
          child: Row(children: [
            Hero(
              tag: 'menu-${menu.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: _gambarMenu(menu.fotoAsset, width: 94, height: 94),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.softGreen, borderRadius: BorderRadius.circular(20)),
                child: Text(menu.kategori.toUpperCase(), style: const TextStyle(color: AppColors.greenDark, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .5)),
              ),
              const SizedBox(height: 7),
              Text(menu.namaMenu, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 5),
              Text(_rupiah.format(menu.harga), style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w900, fontSize: 14)),
              const SizedBox(height: 7),
              Row(children: [
                Icon(habis ? Icons.remove_circle : menipis ? Icons.warning_amber_rounded : Icons.check_circle_rounded, size: 13, color: habis || menipis ? AppColors.red : AppColors.green),
                const SizedBox(width: 4),
                Text(habis ? 'Stok habis' : menipis ? 'Stok hampir habis' : 'Stok tersedia', style: TextStyle(color: habis || menipis ? AppColors.red : AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600)),
              ]),
            ])),
            const SizedBox(width: 8),
            Column(children: [
              Text('${menu.stok}', style: TextStyle(color: habis || menipis ? AppColors.red : AppColors.greenDark, fontWeight: FontWeight.w900, fontSize: 22)),
              const Text('Porsi', style: TextStyle(color: AppColors.muted, fontSize: 10)),
              const SizedBox(height: 8),
              PopupMenuButton<String>(
                tooltip: 'Kelola menu',
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.muted),
                onSelected: (value) {
                  if (value == 'edit') _bukaFormEdit(menu);
                  if (value == 'hapus') _konfirmasiHapus(menu);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 19), SizedBox(width: 10), Text('Edit menu')])),
                  PopupMenuItem(value: 'hapus', child: Row(children: [Icon(Icons.delete_outline, size: 19, color: AppColors.red), SizedBox(width: 10), Text('Hapus menu', style: TextStyle(color: AppColors.red))])),
                ],
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  void _showMenuDetail(MenuWarteg menu) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        decoration: const BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(5)))),
          const SizedBox(height: 18),
          ClipRRect(borderRadius: BorderRadius.circular(20), child: Hero(tag: 'menu-${menu.id}', child: _gambarMenu(menu.fotoAsset, width: double.infinity, height: 190))),
          const SizedBox(height: 16),
          Text(menu.namaMenu, style: const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(menu.kategori, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 15),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Harga per porsi', style: TextStyle(color: AppColors.muted)),
            Text(_rupiah.format(menu.harga), style: const TextStyle(color: AppColors.orange, fontSize: 18, fontWeight: FontWeight.w900)),
          ]),
          const Divider(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Stok tersedia', style: TextStyle(color: AppColors.muted)),
            Text('${menu.stok} porsi', style: const TextStyle(color: AppColors.greenDark, fontSize: 17, fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 14),
          const Text('Informasi stok diperbarui otomatis dari database Supabase.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      ),
    );
  }


  Widget _gambarMenu(String sumber, {required double width, required double height}) {
    final isUrl = sumber.startsWith('http://') || sumber.startsWith('https://');
    if (isUrl) {
      return Image.network(
        sumber,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholderGambar(width, height),
      );
    }
    return Image.asset(
      sumber,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _placeholderGambar(width, height),
    );
  }

  Widget _placeholderGambar(double width, double height) => Container(
    width: width,
    height: height,
    color: AppColors.softGreen,
    child: const Icon(Icons.fastfood_rounded, color: AppColors.greenDark, size: 35),
  );

  Future<void> _bukaFormTambah() async {
    await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => FormMenuPage(service: _service),
    ));
  }

  Future<void> _bukaFormEdit(MenuWarteg menu) async {
    await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => FormMenuPage(service: _service, menu: menu),
    ));
  }

  Future<void> _konfirmasiHapus(MenuWarteg menu) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text('Menu "${menu.namaMenu}" akan dihapus dari database. Tindakan ini tidak dapat dibatalkan.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, hapus'),
          ),
        ],
      ),
    );
    if (setuju != true) return;
    try {
      await _service.hapusMenu(menu.id);
      if (!mounted) return;
      // Database sudah mengonfirmasi penghapusan. Perbarui state lokal agar
      // kartu, statistik, dan hasil pencarian langsung ikut berubah.
      setState(() {
        _menuDihapusLokal.add(menu.id);
        // Paksa StreamBuilder berlangganan ulang agar snapshot terbaru
        // dari Supabase dibaca kembali setelah penghapusan.
        _streamRevision++;
        _menuStream = _service.pantauMenu();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${menu.namaMenu} berhasil dihapus.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus menu: $e')),
      );
    }
  }

  Widget _errorState(String error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_rounded, size: 52, color: AppColors.red),
        const SizedBox(height: 12),
        const Text('Belum bisa memuat menu', style: TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        Text(error, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
      ]),
    ),
  );
}
