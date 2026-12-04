
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotifikasiPage extends StatelessWidget {
  const NotifikasiPage({super.key});

  static const Color biru = Color(0xFF2F6FA3);
  static const Color teks = Color(0xFF202B3C);
  static const Color teksSekunder = Color(0xFF778396);
  static const Color latar = Color(0xFFF5F8FC);
  static const Color garis = Color(0xFFE7EDF4);

  String _formatWaktu(dynamic value) {
    if (value is! Timestamp) {
      return 'Baru saja';
    }

    final tanggal = value.toDate();
    final sekarang = DateTime.now();
    final selisih = sekarang.difference(tanggal);

    if (selisih.isNegative || selisih.inMinutes < 1) {
      return 'Baru saja';
    }

    if (selisih.inMinutes < 60) {
      return '${selisih.inMinutes} menit yang lalu';
    }

    if (selisih.inHours < 24) {
      return '${selisih.inHours} jam yang lalu';
    }

    if (selisih.inDays < 7) {
      return '${selisih.inDays} hari yang lalu';
    }

    return '${tanggal.day}/${tanggal.month}/${tanggal.year}';
  }

  Future<void> _tandaiSudahDibaca(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    try {
      await reference.update({
        'isRead': true,
      });
    } on FirebaseException catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memperbarui notifikasi: ${e.message ?? e.code}',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login kembali.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: latar,
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            color: teks,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: teks),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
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
                  'Gagal memuat notifikasi.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: teksSekunder),
                ),
              ),
            );
          }

          final daftar = snapshot.data?.docs.toList() ?? [];

          // Pengurutan dilakukan di aplikasi agar tidak memerlukan
          // indeks gabungan Firestore untuk query ini.
          daftar.sort((a, b) {
            final waktuA = a.data()['createdAt'];
            final waktuB = b.data()['createdAt'];

            final tanggalA = waktuA is Timestamp
                ? waktuA.toDate()
                : DateTime(2000);

            final tanggalB = waktuB is Timestamp
                ? waktuB.toDate()
                : DateTime(2000);

            return tanggalB.compareTo(tanggalA);
          });

          if (daftar.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 68,
                      color: Color(0xFF9AA7B5),
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Belum ada notifikasi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: teks,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Notifikasi pengajuan konseling akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: teksSekunder,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final belumDibaca = daftar.where((doc) {
            return doc.data()['isRead'] != true;
          }).length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (belumDibaca > 0)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF3FA),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mark_email_unread_outlined,
                        color: biru,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$belumDibaca notifikasi belum dibaca',
                          style: const TextStyle(
                            color: biru,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: daftar.length,
                  itemBuilder: (context, index) {
                    final dokumen = daftar[index];
                    final data = dokumen.data();
                    final sudahDibaca = data['isRead'] == true;

                    final judul =
                        data['judul']?.toString() ?? 'Notifikasi';

                    final pesan =
                        data['pesan']?.toString() ?? '';

                    return Card(
                      color: sudahDibaca
                          ? Colors.white
                          : const Color(0xFFEAF3FA),
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                        side: const BorderSide(color: garis),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(17),
                        onTap: () {
                          if (!sudahDibaca) {
                            _tandaiSudahDibaca(
                              context,
                              dokumen.reference,
                            );
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 23,
                                backgroundColor: sudahDibaca
                                    ? const Color(0xFFEAF3FA)
                                    : Colors.white,
                                child: Icon(
                                  Icons.notifications_active_outlined,
                                  color: biru,
                                  size: 23,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      judul,
                                      style: const TextStyle(
                                        color: teks,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      pesan,
                                      style: const TextStyle(
                                        color: Color(0xFF596579),
                                        fontSize: 13,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    Text(
                                      _formatWaktu(data['createdAt']),
                                      style: const TextStyle(
                                        color: teksSekunder,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!sudahDibaca) ...[
                                const SizedBox(width: 8),
                                const Padding(
                                  padding: EdgeInsets.only(top: 5),
                                  child: Icon(
                                    Icons.circle,
                                    color: biru,
                                    size: 10,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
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
