import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/kos_model.dart';

class WhatsAppService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String normalizePhoneNumber(String rawPhone) {
    String digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';

    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (digits.startsWith('8')) {
      digits = '62$digits';
    }
    return digits;
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return 'Rp $buf';
  }

  String buildDefaultMessage(KosModel kos) {
    final hargaText =
    kos.rentPrice > 0 ? '${_formatRupiah(kos.rentPrice)}/bulan' : '-';
    final alamatText =
    kos.address.trim().isNotEmpty ? kos.address.trim() : '-';

    return 'Halo Pak/Bu pemilik *${kos.name}*,\n'
        'Saya tertarik dengan info kos di aplikasi *KostLy*:\n'
        '• Nama Kos: ${kos.name}\n'
        '• Tipe: ${kos.type}\n'
        '• Harga Sewa: $hargaText\n'
        '• Alamat: $alamatText\n\n'
        'Apakah kamarnya masih tersedia? Terima kasih.';
  }

  bool _hasOwnerRole(Map<String, dynamic> data) {
    final rawRoles = data['roles'] ?? data['role'];
    if (rawRoles is String) {
      return rawRoles.trim().toLowerCase() == 'owner';
    }
    if (rawRoles is Iterable) {
      return rawRoles.any(
            (item) => item.toString().trim().toLowerCase() == 'owner',
      );
    }
    return false;
  }

  bool _isVerifiedOwner(Map<String, dynamic> data) {
    if (data['isVerified'] == true || data['is_verified'] == true) {
      return true;
    }

    final status = (data['verificationStatus'] ??
        data['verification_status'] ??
        data['status'] ??
        '')
        .toString()
        .trim()
        .toLowerCase();

    return status == 'verified' || status == 'approved';
  }

  String _extractPhone(Map<String, dynamic> data) {
    final raw = (data['whatsapp'] ??
        data['whatsapp_number'] ??
        data['phone'] ??
        data['no_hp'] ??
        data['phone_number'] ??
        '')
        .toString()
        .trim();
    return raw;
  }

  Future<String> fetchVerifiedOwnerPhone(String userId) async {
    if (userId.trim().isEmpty) {
      throw StateError('Data pemilik kos tidak ditemukan.');
    }

    final doc = await _db.collection('users').doc(userId).get();
    final data = doc.data();
    if (!doc.exists || data == null) {
      throw StateError('Akun pemilik kos tidak ditemukan.');
    }

    if (!_hasOwnerRole(data) || !_isVerifiedOwner(data)) {
      throw StateError(
        'Kontak WhatsApp hanya tersedia untuk pemilik kos yang sudah terverifikasi.',
      );
    }

    final rawPhone = _extractPhone(data);
    if (rawPhone.isEmpty) {
      throw StateError('Pemilik kos belum mencantumkan nomor WhatsApp.');
    }

    return rawPhone;
  }

  Future<void> openKosOwnerChat(KosModel kos) async {
    final rawPhone = await fetchVerifiedOwnerPhone(kos.userId);
    final normalized = normalizePhoneNumber(rawPhone);

    if (normalized.isEmpty) {
      throw StateError('Format nomor WhatsApp pemilik kos tidak valid.');
    }

    final encodedMessage = Uri.encodeComponent(buildDefaultMessage(kos));
    final uri = Uri.parse('https://wa.me/$normalized?text=$encodedMessage');

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched) {
      throw StateError('Tidak dapat membuka aplikasi WhatsApp di perangkat ini.');
    }
  }
}