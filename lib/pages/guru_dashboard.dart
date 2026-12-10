
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'profil_guru_page.dart';
import 'jadwal_guru_page.dart';
import 'data_siswa_page.dart';
import 'riwayat_konseling_guru_page.dart';
import 'notifikasi_page.dart';
import 'pengajuan_konseling_guru_page.dart';

class GuruDashboard extends StatefulWidget {
  const GuruDashboard({super.key});

  @override
  State<GuruDashboard> createState() => _GuruDashboardState();
}

class _GuruDashboardState extends State<GuruDashboard> {
  static const Color biru = Color(0xFF2F6FA3);
  static const Color biruGelap = Color(0xFF214F82);
  static const Color latar = Color(0xFFF5F8FC);
  static const Color teks = Color(0xFF202B3C);
  static const Color teksSekunder = Color(0xFF778396);
  static const Color garis = Color(0xFFE7EDF4);

  final User? _user = FirebaseAuth.instance.currentUser;

  String _namaGuru = 'Guru BK';

  List<Map<String, String>> _daftarPengajuan = [];

  @override
  void initState() {
    super.initState();
    _ambilProfilGuru();
  }

  // =====================================================
  // MENGAMBIL PROFIL GURU BK
  // =====================================================

  Future<void> _ambilProfilGuru() async {
    if (_user == null) return;

    try {
      final dokumen = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .get();

      if (!mounted) return;

      if (dokumen.exists) {
        setState(() {
          _namaGuru =
              dokumen.data()?['nama']?.toString() ?? 'Guru BK';
        });
      }
    } catch (e) {
      debugPrint('Gagal mengambil profil Guru BK: $e');
    }
  }

  // =====================================================
  // STREAM PENGAJUAN DARI FIRESTORE
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> _streamPengajuan() {
    if (_user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('pengajuan_konseling')
        .where('guruBkId', isEqualTo: _user.uid)
        .snapshots();
  }

  // =====================================================
  // STREAM NOTIFIKASI
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> _streamNotifikasi() {
    if (_user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: _user.uid)
        .snapshots();
  }

  Widget _ikonNotifikasi() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _streamNotifikasi(),
      builder: (context, snapshot) {
        final adaNotifikasiBelumDibaca =
            snapshot.hasData &&
            snapshot.data!.docs.any(
              (doc) => doc.data()['isRead'] == false,
            );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: _bukaNotifikasi,
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: teks,
                size: 26,
              ),
            ),
            if (adaNotifikasiBelumDibaca)
              Positioned(
                right: 9,
                top: 8,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // =====================================================
  // FORMAT TANGGAL
  // =====================================================

  String _formatTanggal(DateTime value) {
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${value.day} ${bulan[value.month - 1]} ${value.year}';
  }

  String _tanggalDariData(dynamic value) {
    if (value is Timestamp) {
      return _formatTanggal(value.toDate());
    }

    if (value is DateTime) {
      return _formatTanggal(value);
    }

    return '-';
  }

  // =====================================================
  // MENGUBAH DATA FIRESTORE MENJADI FORMAT TAMPILAN
  // =====================================================

  List<Map<String, String>> _ubahDataFirestore(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> dokumen,
  ) {
    final hasil = dokumen.map((doc) {
      final data = doc.data();

      final tanggalPengajuan = data['createdAt'] is Timestamp
          ? data['createdAt']
          : data['tanggalKonseling'];

      return <String, String>{
        'id': doc.id,
        'siswaId': data['siswaId']?.toString() ?? '',
        'nama': data['namaSiswa']?.toString() ?? '-',
        'kelas': data['kelas']?.toString() ?? '-',
        'alasan': data['cerita']?.toString() ??
            data['kategori']?.toString() ??
            '-',
        'kategori': data['kategori']?.toString() ?? '-',
        'tanggal': _tanggalDariData(tanggalPengajuan),
        'status': data['status']?.toString() ?? 'Menunggu',
        'jadwalTanggal':
            _tanggalDariData(data['tanggalKonseling']),
        'jadwalWaktu':
            data['jamKonseling']?.toString() ?? '-',
        'jadwalTempat':
            data['tempat']?.toString() ?? '-',
        'alasanPenolakan':
            data['alasanPenolakan']?.toString() ?? '',
        'urgensi': data['urgensi']?.toString() ?? '-',
        'nis': data['nis']?.toString() ?? '-',
        'email': data['emailSiswa']?.toString() ?? '-',
      };
    }).toList();

    hasil.sort((a, b) {
      final docA = dokumen.firstWhere(
        (doc) => doc.id == a['id'],
      );
      final docB = dokumen.firstWhere(
        (doc) => doc.id == b['id'],
      );

      final waktuA = docA.data()['createdAt'];
      final waktuB = docB.data()['createdAt'];

      final dateA =
          waktuA is Timestamp ? waktuA.toDate() : DateTime(2000);
      final dateB =
          waktuB is Timestamp ? waktuB.toDate() : DateTime(2000);

      return dateB.compareTo(dateA);
    });

    return hasil;
  }

  // =====================================================
  // PESAN
  // =====================================================

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  // =====================================================
  // NAVIGASI HALAMAN
  // =====================================================

  void _bukaProfil() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const ProfilGuruPage(),
      ),
    );
  }

  void _bukaNotifikasi() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const NotifikasiPage(),
      ),
    );
  }

  // Halaman khusus Pengajuan Konseling
  void _bukaHalamanPengajuan() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const PengajuanKonselingGuruPage(),
      ),
    );
  }

  void _bukaMenu(String menu) {
    switch (menu) {
      case 'Pengajuan Konseling':
        _bukaHalamanPengajuan();
        break;

      case 'Jadwal Konseling':
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => JadwalGuruPage(
              daftarPengajuan: _daftarPengajuan,
            ),
          ),
        );
        break;

      case 'Data Siswa':
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => DataSiswaPage(
              daftarPengajuan: _daftarPengajuan,
            ),
          ),
        );
        break;

      case 'Riwayat Konseling':
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => RiwayatKonselingGuruPage(
              daftarPengajuan: _daftarPengajuan,
            ),
          ),
        );
        break;
    }
  }

  // =====================================================
  // TAMPILAN DASHBOARD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login kembali.'),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _streamPengajuan(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            backgroundColor: latar,
            body: Center(
              child: CircularProgressIndicator(color: biru),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: latar,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal mengambil pengajuan konseling.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        final dokumen = snapshot.data?.docs ?? [];

        _daftarPengajuan = _ubahDataFirestore(dokumen);

        final jumlahMenunggu = _daftarPengajuan
            .where((item) => item['status'] == 'Menunggu')
            .length;

        final jumlahDiterima = _daftarPengajuan
            .where((item) => item['status'] == 'Diterima')
            .length;

        final jumlahDitolak = _daftarPengajuan
            .where((item) => item['status'] == 'Ditolak')
            .length;

        return Scaffold(
          backgroundColor: latar,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: false,
            titleSpacing: 20,
            title: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF4D91D0),
                        biruGelap,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 11),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BinaCare',
                      style: TextStyle(
                        color: teks,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'LAYANAN KONSELING',
                      style: TextStyle(
                        color: teksSekunder,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              _ikonNotifikasi(),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: InkWell(
                  onTap: _bukaProfil,
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: biru.withOpacity(0.25),
                        width: 1.5,
                      ),
                    ),
                    child: const CircleAvatar(
                      radius: 17,
                      backgroundColor: Color(0xFFEAF3FA),
                      child: Icon(
                        Icons.person_rounded,
                        color: biru,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DASHBOARD GURU BK',
                    style: TextStyle(
                      color: teksSekunder,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Halo, $_namaGuru 👋',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: teks,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Mari bantu siswa tumbuh dan berkembang hari ini.',
                    style: TextStyle(
                      fontSize: 13,
                      color: teksSekunder,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),

                  _bannerPengajuan(jumlahMenunggu),

                  const SizedBox(height: 26),

                  const Text(
                    'Ringkasan Pengajuan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: teks,
                    ),
                  ),
                  const SizedBox(height: 13),

                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          title: 'Menunggu',
                          jumlah: jumlahMenunggu,
                          icon: Icons.hourglass_top_rounded,
                          warna: const Color(0xFFD99A23),
                          warnaLatar: const Color(0xFFFFF5DF),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statCard(
                          title: 'Diterima',
                          jumlah: jumlahDiterima,
                          icon: Icons.check_circle_outline_rounded,
                          warna: const Color(0xFF218653),
                          warnaLatar: const Color(0xFFE5F6EC),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statCard(
                          title: 'Ditolak',
                          jumlah: jumlahDitolak,
                          icon: Icons.cancel_outlined,
                          warna: const Color(0xFFD64545),
                          warnaLatar: const Color(0xFFFDECEC),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 27),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Layanan Guru BK',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: teks,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '4 Layanan',
                          style: TextStyle(
                            color: biru,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 13),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.10,
                    children: [
                      _menuCard(
                        icon: Icons.assignment_outlined,
                        title: 'Pengajuan Konseling',
                        subtitle: 'Kelola permohonan siswa',
                        onTap: () =>
                            _bukaMenu('Pengajuan Konseling'),
                      ),
                      _menuCard(
                        icon: Icons.calendar_month_rounded,
                        title: 'Jadwal Konseling',
                        subtitle: 'Atur waktu konseling',
                        onTap: () =>
                            _bukaMenu('Jadwal Konseling'),
                      ),
                      _menuCard(
                        icon: Icons.groups_rounded,
                        title: 'Data Siswa',
                        subtitle: 'Informasi siswa',
                        onTap: () => _bukaMenu('Data Siswa'),
                      ),
                      _menuCard(
                        icon: Icons.history_rounded,
                        title: 'Riwayat Konseling',
                        subtitle: 'Lihat riwayat layanan',
                        onTap: () =>
                            _bukaMenu('Riwayat Konseling'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 27),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Pengajuan Terbaru',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: teks,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _bukaHalamanPengajuan,
                        child: const Text(
                          'Lihat Semua',
                          style: TextStyle(
                            color: biru,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 5),

                  if (_daftarPengajuan.isEmpty)
                    _tampilanKosong()
                  else
                    ...List.generate(
                      _daftarPengajuan.length < 3
                          ? _daftarPengajuan.length
                          : 3,
                      (index) => _pengajuanCard(index),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // BANNER PENGAJUAN
  // =====================================================

  Widget _bannerPengajuan(int jumlahMenunggu) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF347DB6),
            biruGelap,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: biru.withOpacity(0.20),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '✦ Pusat Layanan BK',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  'Pengajuan Konseling',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  jumlahMenunggu == 0
                      ? 'Semua pengajuan sudah diproses.'
                      : 'Ada $jumlahMenunggu pengajuan yang menunggu tindakan Anda.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _bukaHalamanPengajuan,
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                  ),
                  label: const Text('Lihat Pengajuan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: biru,
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(
            Icons.assignment_turned_in_rounded,
            color: Colors.white,
            size: 45,
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KARTU STATISTIK
  // =====================================================

  Widget _statCard({
    required String title,
    required int jumlah,
    required IconData icon,
    required Color warna,
    required Color warnaLatar,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: warnaLatar,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: warna,
              size: 19,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$jumlah',
            style: TextStyle(
              color: warna,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: teksSekunder,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KARTU MENU
  // =====================================================

  Widget _menuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: garis),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: biru,
                  size: 23,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: teks,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: teksSekunder,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // TAMPILAN KOSONG
  // =====================================================

  Widget _tampilanKosong() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: garis),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.inbox_rounded,
            size: 42,
            color: Color(0xFF9AA7B5),
          ),
          SizedBox(height: 10),
          Text(
            'Belum ada pengajuan konseling.',
            style: TextStyle(color: teksSekunder),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KARTU PENGAJUAN TERBARU DI DASHBOARD
  // =====================================================

  Widget _pengajuanCard(int index) {
    final pengajuan = _daftarPengajuan[index];
    final status = pengajuan['status'] ?? 'Menunggu';

    final Color warnaStatus;
    final Color latarStatus;
    final IconData ikonStatus;

    if (status == 'Diterima') {
      warnaStatus = const Color(0xFF218653);
      latarStatus = const Color(0xFFE5F6EC);
      ikonStatus = Icons.check_circle_rounded;
    } else if (status == 'Ditolak') {
      warnaStatus = const Color(0xFFD64545);
      latarStatus = const Color(0xFFFDECEC);
      ikonStatus = Icons.cancel_rounded;
    } else {
      warnaStatus = const Color(0xFFB7791F);
      latarStatus = const Color(0xFFFFF4DB);
      ikonStatus = Icons.hourglass_top_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: garis),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FA),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: biru,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pengajuan['nama'] ?? '-',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: teks,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelas ${pengajuan['kelas'] ?? '-'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: teksSekunder,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      pengajuan['alasan'] ?? '-',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: teks,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: latarStatus,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ikonStatus,
                      color: warnaStatus,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: warnaStatus,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Divider(height: 1, color: garis),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: teksSekunder,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  pengajuan['tanggal'] ?? '-',
                  style: const TextStyle(
                    fontSize: 11,
                    color: teksSekunder,
                  ),
                ),
              ),
              TextButton(
                onPressed: _bukaHalamanPengajuan,
                style: TextButton.styleFrom(
                  foregroundColor: biru,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  minimumSize: const Size(0, 34),
                ),
                child: const Text(
                  'Lihat Pengajuan',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
