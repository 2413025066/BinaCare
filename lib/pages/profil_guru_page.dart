
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_page.dart';

class ProfilGuruPage extends StatefulWidget {
  const ProfilGuruPage({super.key});

  @override
  State<ProfilGuruPage> createState() => _ProfilGuruPageState();
}

class _ProfilGuruPageState extends State<ProfilGuruPage> {
  static const Color primary = Color(0xFF2F6FA3);
  static const Color primaryDark = Color(0xFF205783);
  static const Color background = Color(0xFFF5F8FC);
  static const Color textDark = Color(0xFF202124);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color borderColor = Color(0xFFE5EAF1);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String nama = '';
  String nip = '';
  String email = '';

  bool sedangEdit = false;
  bool sedangMemuat = true;
  bool sedangMenyimpan = false;

  String? pesanError;

  late final TextEditingController namaController;
  late final TextEditingController nipController;
  late final TextEditingController emailController;

  @override
  void initState() {
    super.initState();

    namaController = TextEditingController();
    nipController = TextEditingController();
    emailController = TextEditingController();

    _ambilProfil();
  }

  @override
  void dispose() {
    namaController.dispose();
    nipController.dispose();
    emailController.dispose();
    super.dispose();
  }

  // Mengambil data profil dari Firestore.
  Future<void> _ambilProfil() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          sedangMemuat = false;
          pesanError = 'Pengguna belum login. Silakan login kembali.';
        });
        return;
      }

      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        if (!mounted) return;

        setState(() {
          sedangMemuat = false;
          pesanError = 'Data profil Guru BK tidak ditemukan.';
        });
        return;
      }

      final data = doc.data()!;

      if (!mounted) return;

      setState(() {
        nama = data['nama']?.toString() ?? '';
        nip = data['nip']?.toString() ?? '';
        email = data['email']?.toString() ?? user.email ?? '';

        namaController.text = nama;
        nipController.text = nip;
        emailController.text = email;

        sedangMemuat = false;
        pesanError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
        pesanError = 'Gagal mengambil data profil: $e';
      });
    }
  }

  // Memulai proses edit profil.
  void _mulaiEdit() {
    namaController.text = nama;
    nipController.text = nip;
    emailController.text = email;

    setState(() {
      sedangEdit = true;
    });
  }

  // Membatalkan proses edit.
  void _batalEdit() {
    namaController.text = nama;
    nipController.text = nip;
    emailController.text = email;

    setState(() {
      sedangEdit = false;
    });
  }

  // Menyimpan perubahan profil ke Firebase.
  Future<void> _simpanProfil() async {
    final namaBaru = namaController.text.trim();
    final nipBaru = nipController.text.trim();
    final emailBaru = emailController.text.trim();

    if (namaBaru.isEmpty || nipBaru.isEmpty || emailBaru.isEmpty) {
      _tampilkanPesan(
        'Semua informasi profil harus diisi.',
        error: true,
      );
      return;
    }

    final polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!polaEmail.hasMatch(emailBaru)) {
      _tampilkanPesan(
        'Masukkan alamat email yang valid.',
        error: true,
      );
      return;
    }

    final user = _auth.currentUser;

    if (user == null) {
      _tampilkanPesan(
        'Pengguna belum login.',
        error: true,
      );
      return;
    }

    setState(() {
      sedangMenyimpan = true;
    });

    try {
      // Perbarui email di Firebase Authentication jika berubah.
      if (emailBaru != user.email) {
        await user.verifyBeforeUpdateEmail(emailBaru);
      }

      // Simpan data profil ke Firestore.
      await _firestore.collection('users').doc(user.uid).set({
        'nama': namaBaru,
        'nip': nipBaru,
        'email': emailBaru,
      }, SetOptions(merge: true));

      if (!mounted) return;

      setState(() {
        nama = namaBaru;
        nip = nipBaru;
        email = emailBaru;
        sedangEdit = false;
        sedangMenyimpan = false;
      });

      _tampilkanPesan(
        'Profil berhasil diperbarui.',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMenyimpan = false;
      });

      String pesan = e.message ?? 'Gagal memperbarui email.';

      if (e.code == 'requires-recent-login') {
        pesan = 'Perubahan email memerlukan login ulang. Silakan login kembali.';
      } else if (e.code == 'email-already-in-use') {
        pesan = 'Email tersebut sudah digunakan akun lain.';
      } else if (e.code == 'invalid-email') {
        pesan = 'Format email tidak valid.';
      }

      _tampilkanPesan(pesan, error: true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMenyimpan = false;
      });

      _tampilkanPesan(
        'Gagal menyimpan profil: $e',
        error: true,
      );
    }
  }

  void _tampilkanPesan(String pesan, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: error
            ? const Color(0xFFD32F2F)
            : const Color(0xFF2E7D32),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
        title: const Text(
          'Profil Saya',
          style: TextStyle(
            color: textDark,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: sedangMemuat
          ? const Center(
              child: CircularProgressIndicator(
                color: primary,
              ),
            )
          : pesanError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFD32F2F),
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          pesanError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: textMuted,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              sedangMemuat = true;
                              pesanError = null;
                            });
                            _ambilProfil();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileHeader(),
                      const SizedBox(height: 25),
                      _buildSectionTitle(
                        'Informasi Pribadi',
                        'Informasi identitas Guru BK yang terdaftar di BinaCare.',
                      ),
                      const SizedBox(height: 14),
                      _buildDataCard(),
                      const SizedBox(height: 14),
                      _buildEditButtons(),
                      const SizedBox(height: 20),
                      _buildPrivacyCard(),
                      const SizedBox(height: 25),
                      _buildLogoutButton(),
                      const SizedBox(height: 10),
                      const Center(
                        child: Text(
                          'BinaCare • Layanan Konseling Siswa',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 25, 22, 23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.17),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 52,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            nama,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: 15,
                ),
                SizedBox(width: 6),
                Text(
                  'Guru Bimbingan dan Konseling',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          Text(
            'Profil pengguna BinaCare',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: textMuted,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDataCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          if (sedangEdit) ...[
            _buildInputItem(
              icon: Icons.person_outline_rounded,
              label: 'Nama Lengkap',
              controller: namaController,
            ),
            _buildDivider(),
            _buildInputItem(
              icon: Icons.badge_outlined,
              label: 'Nomor Induk Pegawai (NIP)',
              controller: nipController,
              keyboardType: TextInputType.number,
            ),
            _buildDivider(),
            _buildInputItem(
              icon: Icons.email_outlined,
              label: 'Alamat Email',
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
            ),
          ] else ...[
            _profileItem(
              icon: Icons.person_outline_rounded,
              label: 'Nama Lengkap',
              value: nama,
            ),
            _buildDivider(),
            _profileItem(
              icon: Icons.badge_outlined,
              label: 'Nomor Induk Pegawai (NIP)',
              value: nip,
            ),
            _buildDivider(),
            _profileItem(
              icon: Icons.email_outlined,
              label: 'Alamat Email',
              value: email,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInputItem({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF3FA),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: primary, size: 22),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 7),
              TextField(
                controller: controller,
                keyboardType: keyboardType,
                style: const TextStyle(
                  fontSize: 14,
                  color: textDark,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: const BorderSide(
                      color: primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 15),
      child: Divider(
        height: 1,
        color: borderColor,
      ),
    );
  }

  Widget _profileItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF3FA),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: primary, size: 22),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value.isEmpty ? '-' : value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditButtons() {
    if (sedangEdit) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: sedangMenyimpan ? null : _batalEdit,
              style: OutlinedButton.styleFrom(
                foregroundColor: textMuted,
                backgroundColor: Colors.white,
                side: const BorderSide(color: borderColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Batal',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: sedangMenyimpan ? null : _simpanProfil,
              icon: sedangMenyimpan
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 18),
              label: Text(
                sedangMenyimpan ? 'Menyimpan...' : 'Simpan',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _mulaiEdit,
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text(
          'Edit Profil',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF3FA),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFD5E7F5),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: primary,
            size: 23,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privasi Data Anda',
                  style: TextStyle(
                    color: primaryDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Informasi profil Guru BK digunakan untuk mendukung pengelolaan layanan konseling di sekolah.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Color(0xFF315A78),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _showLogoutDialog,
        icon: const Icon(Icons.logout_rounded, size: 19),
        label: const Text(
          'Keluar dari Akun',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFD32F2F),
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFF0CACA)),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEEEE),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFD32F2F),
                  size: 29,
                ),
              ),
              const SizedBox(height: 17),
              const Text(
                'Keluar dari akun?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Anda akan kembali ke halaman login BinaCare.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: textMuted,
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textMuted,
                      side: const BorderSide(color: borderColor),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);

                      try {
                        await _auth.signOut();

                        if (!mounted) return;

                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginPage(),
                          ),
                          (route) => false,
                        );
                      } catch (e) {
                        if (!mounted) return;

                        _tampilkanPesan(
                          'Gagal keluar dari akun: $e',
                          error: true,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD32F2F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Ya, Keluar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
