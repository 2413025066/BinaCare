
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PengajuanKonselingGuruPage extends StatefulWidget {
  const PengajuanKonselingGuruPage({super.key});

  @override
  State<PengajuanKonselingGuruPage> createState() =>
      _PengajuanKonselingGuruPageState();
}

class _PengajuanKonselingGuruPageState
    extends State<PengajuanKonselingGuruPage> {
  static const Color biru = Color(0xFF2F6FA3);
  static const Color biruGelap = Color(0xFF214F82);
  static const Color latar = Color(0xFFF5F8FC);
  static const Color teks = Color(0xFF202B3C);
  static const Color teksSekunder = Color(0xFF778396);
  static const Color garis = Color(0xFFE7EDF4);

  final User? _user = FirebaseAuth.instance.currentUser;

  String _filterStatus = 'Semua';

  Stream<QuerySnapshot<Map<String, dynamic>>> _streamPengajuan() {
    if (_user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('pengajuan_konseling')
        .where('guruBkId', isEqualTo: _user.uid)
        .snapshots();
  }

  String _tanggal(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      const bulan = [
        'Januari', 'Februari', 'Maret', 'April',
        'Mei', 'Juni', 'Juli', 'Agustus',
        'September', 'Oktober', 'November', 'Desember'
      ];

      return '${date.day} ${bulan[date.month - 1]} ${date.year}';
    }

    if (value is DateTime) {
      const bulan = [
        'Januari', 'Februari', 'Maret', 'April',
        'Mei', 'Juni', 'Juli', 'Agustus',
        'September', 'Oktober', 'November', 'Desember'
      ];

      return '${value.day} ${bulan[value.month - 1]} ${value.year}';
    }

    return '-';
  }

  void _pesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _kirimNotifikasi({
    required String siswaId,
    required String pengajuanId,
    required String judul,
    required String pesan,
  }) async {
    if (_user == null || siswaId.isEmpty) return;

    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .add({
        'userId': siswaId,
        'judul': judul,
        'pesan': pesan,
        'tipe': 'status',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'pengajuanId': pengajuanId,
        'pengirimId': _user.uid,
      });
    } catch (e) {
      debugPrint('Gagal mengirim notifikasi: $e');
    }
  }

  Future<void> _terimaPengajuan(
    String id,
    Map<String, dynamic> data,
  ) async {
    if (_user == null) return;

    if ((data['status'] ?? 'Menunggu') != 'Menunggu') {
      _pesan('Pengajuan ini sudah diproses.');
      return;
    }

    final siswaId = data['siswaId']?.toString() ?? '';

    if (siswaId.isEmpty) {
      _pesan('UID siswa tidak ditemukan.');
      return;
    }

    try {
      final ref = FirebaseFirestore.instance
          .collection('pengajuan_konseling')
          .doc(id);

      final terbaru = await ref.get();

      if (!terbaru.exists ||
          terbaru.data()?['status'] != 'Menunggu') {
        _pesan('Pengajuan ini sudah diproses.');
        return;
      }

      await ref.update({
        'status': 'Diterima',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _kirimNotifikasi(
        siswaId: siswaId,
        pengajuanId: id,
        judul: 'Pengajuan Konseling Diterima',
        pesan: 'Pengajuan konseling kamu telah diterima oleh Guru BK. '
            'Silakan hubungi Guru BK untuk informasi jadwal konseling.',
      );

      _pesan('Pengajuan berhasil diterima.');
    } on FirebaseException catch (e) {
      _pesan('Gagal menerima pengajuan: ${e.message ?? e.code}');
    } catch (e) {
      _pesan('Terjadi kesalahan: $e');
    }
  }

  Future<void> _tolakPengajuan(
    String id,
    Map<String, dynamic> data,
  ) async {
    if (_user == null) return;

    if ((data['status'] ?? 'Menunggu') != 'Menunggu') {
      _pesan('Pengajuan ini sudah diproses.');
      return;
    }

    final siswaId = data['siswaId']?.toString() ?? '';

    if (siswaId.isEmpty) {
      _pesan('UID siswa tidak ditemukan.');
      return;
    }

    final controller = TextEditingController();

    try {
      final alasan = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Tolak Pengajuan'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Alasan penolakan',
              hintText: 'Masukkan alasan penolakan',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isEmpty) {
                  _pesan('Alasan penolakan wajib diisi.');
                  return;
                }

                Navigator.pop(dialogContext, value);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Tolak'),
            ),
          ],
        ),
      );

      if (alasan == null || !mounted) return;

      final ref = FirebaseFirestore.instance
          .collection('pengajuan_konseling')
          .doc(id);

      final terbaru = await ref.get();

      if (!terbaru.exists ||
          terbaru.data()?['status'] != 'Menunggu') {
        _pesan('Pengajuan ini sudah diproses.');
        return;
      }

      await ref.update({
        'status': 'Ditolak',
        'alasanPenolakan': alasan,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _kirimNotifikasi(
        siswaId: siswaId,
        pengajuanId: id,
        judul: 'Pengajuan Konseling Ditolak',
        pesan: 'Pengajuan konseling kamu belum dapat diterima. '
            'Alasan: $alasan',
      );

      _pesan('Pengajuan berhasil ditolak.');
    } on FirebaseException catch (e) {
      _pesan('Gagal menolak pengajuan: ${e.message ?? e.code}');
    } catch (e) {
      _pesan('Terjadi kesalahan: $e');
    } finally {
      controller.dispose();
    }
  }

  void _detail(
    String id,
    Map<String, dynamic> data,
  ) {
    final status = data['status']?.toString() ?? 'Menunggu';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
        ),
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(26),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail Pengajuan',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: teks,
                ),
              ),
              const SizedBox(height: 20),
              _detailItem('Nama Siswa', data['namaSiswa']),
              _detailItem('Kelas', data['kelas']),
              _detailItem('NIS', data['nis']),
              _detailItem('Kategori', data['kategori']),
              _detailItem('Cerita / Alasan', data['cerita']),
              _detailItem('Tanggal Pengajuan', _tanggal(data['createdAt'])),
              _detailItem('Status', status),
              if (status == 'Ditolak')
                _detailItem(
                  'Alasan Penolakan',
                  data['alasanPenolakan'],
                ),
              if (status == 'Diterima')
                _detailItem(
                  'Informasi',
                  'Pengajuan diterima. Jadwal konseling akan diinformasikan kemudian.',
                ),
              const SizedBox(height: 16),
              if (status == 'Menunggu')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _tolakPengajuan(id, data);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _terimaPengajuan(id, data);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: biru,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: const Text('Terima'),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Tutup'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailItem(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: teksSekunder,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value?.toString().trim().isNotEmpty == true
                ? value.toString()
                : '-',
            style: const TextStyle(
              color: teks,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'Diterima':
        return const Color(0xFF218653);
      case 'Ditolak':
        return Colors.red.shade700;
      default:
        return const Color(0xFFB7791F);
    }
  }

  Widget _kartuPengajuan(
    String id,
    Map<String, dynamic> data,
  ) {
    final nama = data['namaSiswa']?.toString() ?? '-';
    final kelas = data['kelas']?.toString() ?? '-';
    final kategori = data['kategori']?.toString() ?? '-';
    final status = data['status']?.toString() ?? 'Menunggu';

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: garis),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: biru,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: teks,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelas $kelas • $kategori',
                      style: const TextStyle(
                        fontSize: 11,
                        color: teksSekunder,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _warnaStatus(status).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: _warnaStatus(status),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Divider(color: garis, height: 1),
          const SizedBox(height: 9),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: teksSekunder,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _tanggal(data['createdAt']),
                  style: const TextStyle(
                    color: teksSekunder,
                    fontSize: 11,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _detail(id, data),
                child: const Text(
                  'Lihat Detail',
                  style: TextStyle(
                    color: biru,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (status == 'Menunggu') ...[
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _tolakPengajuan(id, data),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _terimaPengajuan(id, data),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: biru,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Terima'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login kembali.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: latar,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Pengajuan Konseling',
          style: TextStyle(
            color: teks,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        iconTheme: const IconThemeData(color: teks),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _streamPengajuan(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: biru),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal mengambil data pengajuan.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final dokumen = snapshot.data?.docs.toList() ?? [];

          dokumen.sort((a, b) {
            final waktuA = a.data()['createdAt'];
            final waktuB = b.data()['createdAt'];

            final dateA = waktuA is Timestamp
                ? waktuA.toDate()
                : DateTime(2000);
            final dateB = waktuB is Timestamp
                ? waktuB.toDate()
                : DateTime(2000);

            return dateB.compareTo(dateA);
          });

          final hasilFilter = dokumen.where((doc) {
            final status = doc.data()['status']?.toString() ?? 'Menunggu';

            return _filterStatus == 'Semua' ||
                status == _filterStatus;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kelola permohonan konseling dari siswa.',
                      style: TextStyle(
                        color: teksSekunder,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 17),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['Semua', 'Menunggu', 'Diterima', 'Ditolak']
                            .map((status) {
                          final aktif = _filterStatus == status;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(status),
                              selected: aktif,
                              onSelected: (_) {
                                setState(() {
                                  _filterStatus = status;
                                });
                              },
                              selectedColor: biru,
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: aktif ? Colors.white : teks,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                              side: BorderSide(
                                color: aktif ? biru : garis,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: hasilFilter.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.inbox_outlined,
                              size: 55,
                              color: Color(0xFF9AA7B5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _filterStatus == 'Semua'
                                  ? 'Belum ada pengajuan konseling.'
                                  : 'Tidak ada pengajuan dengan status $_filterStatus.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: teksSekunder,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 5, 18, 24),
                        itemCount: hasilFilter.length,
                        itemBuilder: (context, index) {
                          final doc = hasilFilter[index];

                          return _kartuPengajuan(
                            doc.id,
                            doc.data(),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
