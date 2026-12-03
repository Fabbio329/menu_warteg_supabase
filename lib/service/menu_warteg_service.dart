import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/menu_warteg.dart';

class MenuWartegService {
  final SupabaseClient _client;

  MenuWartegService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  // stream() mengambil data awal sekaligus mendengarkan perubahan realtime.
  Stream<List<MenuWarteg>> pantauMenu() {
    return _client
        .from('menu_warteg')
        .stream(primaryKey: ['id'])
        .eq('aktif', true)
        .order('nama_menu')
        .map((rows) => rows.map(MenuWarteg.fromMap).toList());
  }
}
