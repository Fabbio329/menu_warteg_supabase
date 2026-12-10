import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/menu_warteg.dart';
import '../service/menu_warteg_service.dart';
import '../theme/app_colors.dart';

class FormMenuPage extends StatefulWidget {
  final MenuWartegService service;
  final MenuWarteg? menu;

  const FormMenuPage({super.key, required this.service, this.menu});

  @override
  State<FormMenuPage> createState() => _FormMenuPageState();
}

class _FormMenuPageState extends State<FormMenuPage> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _harga = TextEditingController();
  final _stok = TextEditingController();
  final _picker = ImagePicker();
  String _kategori = 'Lauk';
  String? _fotoLama;
  Uint8List? _fotoBaruBytes;
  String? _namaFileFoto;
  bool _menyimpan = false;

  static const _kategoriList = ['Lauk', 'Sayuran', 'Gorengan', 'Sambal', 'Minuman'];

  bool get _modeEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();
    final menu = widget.menu;
    if (menu != null) {
      _nama.text = menu.namaMenu;
      _harga.text = menu.harga.toStringAsFixed(0);
      _stok.text = menu.stok.toString();
      _kategori = menu.kategori;
      _fotoLama = menu.fotoAsset;
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    _stok.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final result = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1400,
    );
    if (result == null) return;

    // Baca bytes segera setelah foto dipilih. Jangan menyimpan path cache
    // image_picker karena file scaled_* dapat hilang sebelum proses upload.
    try {
      final bytes = await result.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoBaruBytes = bytes;
        _namaFileFoto = result.name;
      });
    } catch (e) {
      if (mounted) _pesan('Tidak dapat membaca foto yang dipilih: $e');
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_modeEdit && _fotoBaruBytes == null) {
      _pesan('Pilih foto makanan terlebih dahulu.');
      return;
    }

    setState(() => _menyimpan = true);
    try {
      var foto = _fotoLama ?? '';
      if (_fotoBaruBytes != null) {
        foto = await widget.service.unggahFoto(
          _fotoBaruBytes!,
          _namaFileFoto ?? 'menu.jpg',
        );
      }

      final harga = double.parse(_harga.text.trim().replaceAll('.', '').replaceAll(',', '.'));
      final stok = int.parse(_stok.text.trim());
      if (_modeEdit) {
        await widget.service.ubahMenu(
          id: widget.menu!.id,
          namaMenu: _nama.text.trim(),
          kategori: _kategori,
          harga: harga,
          stok: stok,
          fotoAsset: foto,
        );
      } else {
        await widget.service.tambahMenu(
          namaMenu: _nama.text.trim(),
          kategori: _kategori,
          harga: harga,
          stok: stok,
          fotoAsset: foto,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _pesan('Gagal menyimpan menu: $e');
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  void _pesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  String? _validasiWajib(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 13)),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator ?? (v) => _validasiWajib(v, label),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.greenDark),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.green, width: 1.5)),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final existingIsUrl = (_fotoLama ?? '').startsWith('http');
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        title: Text(_modeEdit ? 'Edit Menu' : 'Tambah Menu', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Foto makanan', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 13)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: _fotoBaruBytes != null
                      ? Image.memory(_fotoBaruBytes!, fit: BoxFit.cover)
                      : (_fotoLama != null && existingIsUrl)
                          ? Image.network(_fotoLama!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _placeholderFoto())
                          : (_fotoLama != null)
                              ? Image.asset(_fotoLama!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _placeholderFoto())
                              : _placeholderFoto(),
                ),
              ),
              const SizedBox(height: 11),
              OutlinedButton.icon(
                onPressed: _menyimpan ? null : _pilihFoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pilih foto dari galeri'),
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.greenDark, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              ),
              const SizedBox(height: 5),
              const Text('Foto baru akan diunggah ke Supabase Storage.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
            ]),
          ),
          const SizedBox(height: 18),
          _field(label: 'Nama menu', hint: 'Contoh: Ayam Bakar', controller: _nama, icon: Icons.restaurant_menu),
          const SizedBox(height: 16),
          const Text('Kategori', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 13)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _kategori,
            items: _kategoriList.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: _menyimpan ? null : (value) => setState(() => _kategori = value ?? 'Lauk'),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.category_outlined, color: AppColors.greenDark), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.line))),
          ),
          const SizedBox(height: 16),
          _field(
            label: 'Harga per porsi', hint: 'Contoh: 12000', controller: _harga,
            icon: Icons.payments_outlined, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Harga wajib diisi';
              final parsed = double.tryParse(v.trim().replaceAll('.', '').replaceAll(',', '.'));
              if (parsed == null || parsed < 0) return 'Masukkan harga yang valid';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _field(
            label: 'Jumlah stok', hint: 'Contoh: 20', controller: _stok,
            icon: Icons.inventory_2_outlined, keyboardType: TextInputType.number,
            validator: (v) {
              final parsed = int.tryParse(v ?? '');
              if (parsed == null || parsed < 0) return 'Stok harus berupa angka 0 atau lebih';
              return null;
            },
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _menyimpan ? null : _simpan,
            icon: _menyimpan ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_rounded),
            label: Text(_menyimpan ? 'Menyimpan...' : (_modeEdit ? 'Simpan Perubahan' : 'Tambahkan Menu')),
            style: FilledButton.styleFrom(backgroundColor: AppColors.greenDark, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 53), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), textStyle: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }

  Widget _placeholderFoto() => Container(color: AppColors.softGreen, child: const Center(child: Icon(Icons.fastfood_rounded, size: 58, color: AppColors.greenDark)));
}
