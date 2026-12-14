# GSP647 - Configuring IAM Permissions with gcloud

Script otomatis untuk lab Google Cloud **GSP647 (Configuring IAM Permissions with gcloud)**.

**Credit: Jutapen** | GitHub: https://github.com/Jutapen

## Cara pakai (satu baris)

```bash
curl -fsSL https://raw.githubusercontent.com/Jutapen/GSP647-CONFIGURING-IAM-PERMISSIONS-WITH-GCLOUD/main/gsp647.sh | bash
```

Perintah yang **sama** dijalankan **dua kali** di dua tempat. Mode dipilih otomatis dari hostname:

1. **Cloud Shell** (login sebagai Username 1): membuat `lab-1` sampai `lab-4` dan semua binding IAM.
2. **SSH VM `centos-clean`**: mengisi konfigurasi gcloud (zona default, profil `user2`) dan variabel `PROJECTID2`/`USERID2` di `~/.bashrc`. Checker lab membaca kondisi di dalam VM ini.

Mode bisa dipaksa: `curl ... | bash -s vm` atau `curl ... | bash -s cloudshell`.

Tidak ada nilai pribadi di script. Project dan akun dideteksi otomatis dari gcloud. Jika tidak terdeteksi, script bertanya lewat terminal. Nilai juga bisa diberikan lewat environment (`P1`, `P2`, `USER2`).

## Langkah manual (GUI)

1. Buka jendela Incognito, klik **Start Lab**, lalu login ke Google Cloud console dengan **Username 1** dari panel *Lab setup and access*.
2. Klik **Activate Cloud Shell** (ikon `>_`) lalu jalankan perintah satu baris di atas.
3. Script berhenti di setiap titik **Check my progress**. Klik tombolnya di halaman lab, lalu tekan ENTER.
4. Setelah selesai di Cloud Shell, buka **Navigation Menu > Compute Engine > VM instances**, klik **SSH** pada `centos-clean`, lalu jalankan perintah satu baris yang sama.
5. Kembali ke halaman lab dan klik semua **Check my progress** yang tersisa.
6. Jawab kuis di halaman lab:
   - Override zona satu kali: tambahkan `--zone DIFFERENT_ZONE`.
   - Dua dari tiga item saat binding role ke project: project id dan account.
   - Yang TIDAK benar tentang service account: "Service accounts always provide full admin rights to the project."

## Yang normal terjadi

- Di awal, script menampilkan project dan akun yang terdeteksi lalu meminta ENTER untuk konfirmasi.
- Pesan `lab-X sudah ada, dilewati` saat script dijalankan ulang. Script aman diulang.
- SSH ke `lab-3` lewat IAP bisa gagal beberapa kali di awal karena VM belum siap. Script mencoba ulang sampai 6 kali.
- Saat pertama SSH, Cloud Shell membuat SSH key otomatis.
- Di VM `centos-clean`, `gcloud config set project` bisa menampilkan peringatan "You do not appear to have access to project". Ini wajar karena VM tidak punya kredensial.
- Di VM, jika `yum` gagal karena egress dibatasi, script tetap lanjut dan tidak memengaruhi penilaian.
- Di akhir tampil banner "DONE", daftar centang, dan daftar instance atau konfigurasi hasil.

## Disclaimer

Script ini dibuat untuk tujuan edukasi. Repo ini tidak berafiliasi dengan Google. Gunakan hanya akun student sementara dari lab (jangan akun Google Cloud pribadi atau produksi). Baca dan pahami script sebelum dijalankan.

## Lisensi

MIT. Lihat berkas `LICENSE`.
