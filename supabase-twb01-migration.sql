-- ============================================================================
-- TampletWebBerita01 - Migrasi Database Supabase (Terisolasi dengan label twb01_)
-- Jalankan file ini di Supabase Dashboard -> SQL Editor (project: xeyxjyfaafontcudxebo)
-- ============================================================================

create table if not exists public.twb01_articles (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text unique not null,
  excerpt text,
  content text not null,
  category text not null default 'Nasional',
  category_slug text not null default 'nasional',
  categories jsonb not null default '[]'::jsonb,
  category_slugs text[] not null default array['nasional']::text[],
  author text not null default 'Redaksi',
  image_url text,
  images jsonb not null default '[]'::jsonb,
  user_id uuid references auth.users(id) on delete set null default auth.uid(),
  published boolean not null default true,
  is_headline boolean not null default false,
  created_at timestamptz not null default now()
);

comment on table public.twb01_articles is 'TampletWebBerita01: Tabel artikel berita';

create index if not exists idx_twb01_articles_created_at on public.twb01_articles (created_at desc);
create index if not exists idx_twb01_articles_category_slugs on public.twb01_articles using gin (category_slugs);

alter table public.twb01_articles enable row level security;
grant select on public.twb01_articles to anon, authenticated;
grant insert, update, delete on public.twb01_articles to authenticated;

drop policy if exists "twb01_public_read_articles" on public.twb01_articles;
create policy "twb01_public_read_articles" on public.twb01_articles for select to anon, authenticated using (published = true);

drop policy if exists "twb01_auth_manage_articles_select" on public.twb01_articles;
create policy "twb01_auth_manage_articles_select" on public.twb01_articles for select to authenticated using ((select auth.uid()) is not null);

drop policy if exists "twb01_auth_insert_articles" on public.twb01_articles;
create policy "twb01_auth_insert_articles" on public.twb01_articles for insert to authenticated with check ((select auth.uid()) is not null);

drop policy if exists "twb01_auth_update_articles" on public.twb01_articles;
create policy "twb01_auth_update_articles" on public.twb01_articles for update to authenticated using ((select auth.uid()) is not null) with check ((select auth.uid()) is not null);

drop policy if exists "twb01_auth_delete_articles" on public.twb01_articles;
create policy "twb01_auth_delete_articles" on public.twb01_articles for delete to authenticated using ((select auth.uid()) is not null);

create table if not exists public.twb01_site_settings (
  id text primary key default 'default',
  media_name text not null default '',
  whatsapp_number text not null default '',
  logo_url text not null default '/uploads/local/logo-warta-nusantara.jpg',
  certificate_image text not null default '',
  promo_ad_image text not null default '',
  top_ads jsonb not null default '[]'::jsonb,
  primary_color text not null default '#780000',
  accent_color text not null default '#C00000',
  about_who text not null default '',
  kode_etik text not null default '',
  pedoman_media_siber text not null default '',
  redaksi_content text not null default '',
  kontak_pengaduan text not null default '',
  updated_at timestamptz not null default now()
);

comment on table public.twb01_site_settings is 'TampletWebBerita01: Pengaturan tampilan & profil media';

alter table public.twb01_site_settings enable row level security;
grant select on public.twb01_site_settings to anon, authenticated;
grant insert, update, delete on public.twb01_site_settings to authenticated;

drop policy if exists "twb01_public_read_settings" on public.twb01_site_settings;
create policy "twb01_public_read_settings" on public.twb01_site_settings for select to anon, authenticated using (true);

drop policy if exists "twb01_auth_insert_settings" on public.twb01_site_settings;
create policy "twb01_auth_insert_settings" on public.twb01_site_settings for insert to authenticated with check ((select auth.uid()) is not null);

drop policy if exists "twb01_auth_update_settings" on public.twb01_site_settings;
create policy "twb01_auth_update_settings" on public.twb01_site_settings for update to authenticated using ((select auth.uid()) is not null) with check ((select auth.uid()) is not null);

create table if not exists public.twb01_redaksi (
  id uuid primary key default gen_random_uuid(),
  section text not null check (section in ('pusat', 'tim_khusus', 'perwakilan', 'lampung')),
  jabatan text not null,
  nama text not null default '-',
  keterangan text default '',
  sort_order int not null default 100,
  created_at timestamptz not null default now()
);

comment on table public.twb01_redaksi is 'TampletWebBerita01: Struktur redaksi';

alter table public.twb01_redaksi enable row level security;
grant select on public.twb01_redaksi to anon, authenticated;
grant insert, update, delete on public.twb01_redaksi to authenticated;

drop policy if exists "twb01_public_read_redaksi" on public.twb01_redaksi;
create policy "twb01_public_read_redaksi" on public.twb01_redaksi for select to anon, authenticated using (true);

drop policy if exists "twb01_auth_manage_redaksi" on public.twb01_redaksi;
create policy "twb01_auth_manage_redaksi" on public.twb01_redaksi for all to authenticated using ((select auth.uid()) is not null) with check ((select auth.uid()) is not null);

insert into storage.buckets (id, name, public)
values ('twb01-media', 'twb01-media', true)
on conflict (id) do nothing;

drop policy if exists "twb01_public_view_media" on storage.objects;
create policy "twb01_public_view_media" on storage.objects for select to anon, authenticated using (bucket_id = 'twb01-media');

drop policy if exists "twb01_auth_insert_media" on storage.objects;
create policy "twb01_auth_insert_media" on storage.objects for insert to authenticated with check (bucket_id = 'twb01-media');

drop policy if exists "twb01_auth_update_media" on storage.objects;
create policy "twb01_auth_update_media" on storage.objects for update to authenticated using (bucket_id = 'twb01-media') with check (bucket_id = 'twb01-media');

-- ============================================================================
-- Seed Data: twb01_site_settings
-- ============================================================================
insert into public.twb01_site_settings (
  id, media_name, whatsapp_number, logo_url, certificate_image, promo_ad_image,
  top_ads, primary_color, accent_color, about_who, kode_etik, pedoman_media_siber,
  redaksi_content, kontak_pengaduan, updated_at
) values (
  'default',
  '',
  '',
  '/uploads/local/logo-warta-nusantara.jpg',
  '',
  '',
  '["","","","","","","","","",""]'::jsonb,
  '#780000',
  '#C00000',
  'TENTANG KAMI

Portal berita ini merupakan media siber independen yang menyajikan informasi aktual, faktual, dan terpercaya dari berbagai daerah di Indonesia maupun mancanegara. Kami hadir untuk memenuhi kebutuhan publik terhadap berita yang cepat, akurat, dan tetap menjunjung tinggi prinsip jurnalisme profesional.

Seluruh kegiatan pemberitaan dijalankan dengan berpedoman pada Undang-Undang Republik Indonesia Nomor 40 Tahun 1999 tentang Pers, Kode Etik Jurnalistik (KEJ), serta Pedoman Pemberitaan Media Siber yang ditetapkan oleh Dewan Pers. Setiap wartawan kami dibekali kartu pers resmi dan bekerja secara independen tanpa intervensi pihak mana pun.

VISI
Menjadi media berita daring yang tepercaya, independen, dan konstruktif dalam mencerdaskan kehidupan masyarakat serta mengawal keterbukaan informasi publik.

MISI
1. Menyajikan berita yang cepat, akurat, berimbang (cover both sides), dan terverifikasi.
2. Menjalankan fungsi pers sebagai kontrol sosial yang objektif dan berpihak pada kepentingan publik.
3. Mengedepankan etika jurnalistik, praduga tak bersalah, serta menghormati keberagaman dan hak asasi manusia.
4. Melayani hak jawab dan hak koreksi masyarakat secara cepat, terbuka, dan proporsional.
5. Membangun ekosistem media digital yang sehat, edukatif, dan bertanggung jawab.',
  'KODE ETIK JURNALISTIK (DEWAN PERS)
Disahkan melalui Peraturan Dewan Pers Nomor 6/Peraturan-DP/V/2008

Kemerdekaan berpendapat, berekspresi, dan pers adalah hak asasi manusia yang dilindungi Pancasila, Undang-Undang Dasar 1945, dan Deklarasi Universal Hak Asasi Manusia PBB. Kemerdekaan pers adalah sarana masyarakat untuk memperoleh informasi dan berkomunikasi, guna memenuhi kebutuhan hakiki dan meningkatkan kualitas kehidupan manusia. Atas dasar itu, wartawan Indonesia menetapkan dan menaati Kode Etik Jurnalistik:

Pasal 1
Wartawan Indonesia bersikap independen, menghasilkan berita yang akurat, berimbang, dan tidak beritikad buruk.

Pasal 2
Wartawan Indonesia menempuh cara-cara yang profesional dalam melaksanakan tugas jurnalistik.

Pasal 3
Wartawan Indonesia selalu menguji informasi, memberitakan secara berimbang, tidak mencampurkan fakta dan opini yang menghakimi, serta menerapkan asas praduga tak bersalah.

Pasal 4
Wartawan Indonesia tidak membuat berita bohong, fitnah, sadis, dan cabul.

Pasal 5
Wartawan Indonesia tidak menyebutkan dan menyiarkan identitas korban kejahatan susila dan tidak menyebutkan identitas anak yang menjadi pelaku kejahatan.

Pasal 6
Wartawan Indonesia tidak menyalahgunakan profesi dan tidak menerima suap.

Pasal 7
Wartawan Indonesia memiliki hak tolak untuk melindungi narasumber yang tidak bersedia diketahui identitas maupun keberadaannya, menghargai ketentuan embargo, informasi latar belakang, dan off the record sesuai dengan kesepakatan.

Pasal 8
Wartawan Indonesia tidak menulis atau menyiarkan berita berdasarkan prasangka atau diskriminasi terhadap seseorang atas dasar perbedaan suku, ras, warna kulit, agama, jenis kelamin, dan bahasa serta tidak merendahkan martabat orang lemah, miskin, sakit, cacat jiwa atau cacat jasmani.

Pasal 9
Wartawan Indonesia menghormati hak narasumber tentang kehidupan pribadinya, kecuali untuk kepentingan publik.

Pasal 10
Wartawan Indonesia segera mencabut, meralat, dan memperbaiki berita yang keliru dan tidak akurat disertai dengan permintaan maaf kepada pembaca, pendengar, dan/atau pemirsa.

Pasal 11
Wartawan Indonesia melayani hak jawab dan hak koreksi secara proporsional.',
  'PEDOMAN PEMBERITAAN MEDIA SIBER
Peraturan Dewan Pers Nomor: 1/Peraturan-DP/III/2012

1. Ruang Lingkup
a. Media Siber adalah segala bentuk media yang menggunakan wahana internet dan melaksanakan kegiatan jurnalistik, serta memenuhi persyaratan Undang-Undang Pers dan Standar Perusahaan Pers yang ditetapkan Dewan Pers.
b. Isi Buatan Pengguna (User Generated Content) adalah segala isi yang dibuat dan/atau dipublikasikan oleh pengguna media siber, antara lain artikel, gambar, komentar, suara, video, dan berbagai bentuk unggahan yang melekat pada media siber.

2. Verifikasi dan Keberimbangan Berita
a. Pada prinsipnya setiap berita harus melalui verifikasi.
b. Berita yang dapat merugikan pihak lain memerlukan verifikasi pada berita yang sama untuk memenuhi prinsip akurasi dan keberimbangan.
c. Ketentuan butir (a) dikecualikan apabila berita mengandung kepentingan publik yang mendesak, sumber pertama jelas identitasnya serta kredibel dan kompeten, subyek berita tidak diketahui keberadaannya atau tidak dapat diwawancarai, dan media mencantumkan penjelasan bahwa berita tersebut masih memerlukan verifikasi lebih lanjut secepatnya.

3. Isi Buatan Pengguna (User Generated Content)
a. Media siber wajib mencantumkan syarat dan ketentuan mengenai Isi Buatan Pengguna yang tidak bertentangan dengan UU No. 40 Tahun 1999 tentang Pers dan Kode Etik Jurnalistik.
b. Media siber mewajibkan pengguna melakukan registrasi dan log-in sebelum mempublikasikan Isi Buatan Pengguna.
c. Isi Buatan Pengguna dilarang memuat konten bohong, fitnah, sadis, cabul, kebencian atau permusuhan SARA, serta konten diskriminatif.
d. Media siber berwenang penuh menyunting atau menghapus Isi Buatan Pengguna yang melanggar ketentuan, serta menyediakan mekanisme pengaduan dengan tindak lanjut maksimal 2 x 24 jam setelah pengaduan diterima.

4. Ralat, Koreksi, dan Hak Jawab
a. Ralat, koreksi, dan hak jawab mengacu pada Undang-Undang Pers, Kode Etik Jurnalistik, dan Pedoman Hak Jawab Dewan Pers.
b. Setiap berita ralat, koreksi, dan hak jawab wajib ditautkan pada berita yang diralat atau dikoreksi serta mencantumkan waktu pemuatannya.

5. Pencabutan Berita
a. Berita yang telah dipublikasikan tidak dapat dicabut karena alasan penyensoran pihak luar redaksi, kecuali terkait masalah SARA, kesusilaan, masa depan anak, penyandang disabilitas, atau pertimbangan khusus Dewan Pers.
b. Pencabutan berita wajib disertai alasan pencabutan dan diumumkan kepada publik.

6. Iklan
a. Media siber wajib membedakan secara tegas antara produk berita dan iklan.
b. Setiap konten berbayar wajib mencantumkan keterangan advertorial, iklan, sponsored, atau kata lain yang menjelaskan sifat komersialnya.

7. Hak Cipta
Media siber wajib menghormati hak cipta sebagaimana diatur dalam peraturan perundang-undangan yang berlaku.

8. Pencantuman Pedoman
Media siber wajib mencantumkan Pedoman Pemberitaan Media Siber ini secara terang dan jelas pada laman medianya.

9. Sengketa
Penilaian akhir mengenai sengketa pelaksanaan Pedoman Pemberitaan Media Siber diselesaikan oleh Dewan Pers.',
  'STRUKTUR SUSUNAN REDAKSI

Penerbit / Badan Hukum: 
SK Kemenkumham: 

Pimpinan Perusahaan
- Komisaris Utama: 
- Pemimpin Umum:

Dewan Redaksi
- Pemimpin Redaksi / Penanggung Jawab:
- Wakil Pemimpin Redaksi:
- Dewan Penasihat / Ombudsman Redaksi:

Tim Redaksi
- Redaktur Pelaksana: 
- Redaktur Desk Nasional & Politik: 
- Redaktur Desk Ekonomi & Bisnis: 
- Redaktur Desk Hukum & Kriminal: 
- Redaktur Desk Daerah & Nusantara: 
- Redaktur Desk Olahraga & Pendidikan: 

Liputan & Produksi
- Koordinator Liputan: 
- Reporter / Wartawan Daerah:
- Fotografer & Editor Video: 

Teknologi, Desain & Bisnis
- Pengembangan Web & IT: 
- Desain Grafis & Media Sosial: 
- Pemasaran, Iklan & Kerja Sama: 
- Administrasi & Keuangan:',
  'STRUKTUR KONTAK & PENGADUAN REDAKSI

Kantor Redaksi
- Perusahaan Pers: 
- Alamat Lengkap: 

Kontak Resmi
- Email Redaksi & Rilis Berita: 
- Email Kerja Sama & Iklan: 
- Telepon / WhatsApp Redaksi: 
- Jam Operasional: [Hari & Jam Kerja, misal Senin–Jumat, 09.00–17.00 WIB]

Layanan Pengaduan, Hak Jawab & Hak Koreksi
- Email Pengaduan Pemberitaan: 
- Penanggung Jawab Pengaduan: 

Prosedur Pengajuan Hak Jawab / Pengaduan:
1. Sertakan identitas lengkap pengirim beserta nomor telepon/email aktif.
2. Cantumkan tautan (URL) berita atau judul artikel yang dimaksud.
3. Uraikan bagian berita yang perlu diklarifikasi, dikoreksi, atau diberi hak jawab disertai bukti pendukung jika ada.
4. Redaksi akan memverifikasi dan menindaklanjuti pengaduan sesuai Kode Etik Jurnalistik dan Pedoman Pemberitaan Media Siber.',
  '2026-12-02T17:52:56.000Z'
) on conflict (id) do update set
  media_name = excluded.media_name,
  whatsapp_number = excluded.whatsapp_number,
  logo_url = excluded.logo_url,
  certificate_image = excluded.certificate_image,
  top_ads = excluded.top_ads,
  primary_color = excluded.primary_color,
  accent_color = excluded.accent_color,
  about_who = excluded.about_who,
  kode_etik = excluded.kode_etik,
  pedoman_media_siber = excluded.pedoman_media_siber,
  redaksi_content = excluded.redaksi_content,
  kontak_pengaduan = excluded.kontak_pengaduan,
  updated_at = excluded.updated_at;

-- ============================================================================
-- Seed Data: twb01_articles (30 berita)
-- ============================================================================
insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '719ca103-5c12-43d1-a722-299b2d77909f',
  'KBRI pulangkan 49 WNI korban perdagangan orang dari Malaysia',
  'kbri-pulangkan-49-wni-korban-perdagangan-orang-dari-malaysia-3bm4w9',
  'Kedutaan Besar Republik Indonesia (KBRI) di Kuala Lumpur bersama Direktorat Pelindungan Warga Negara Indonesia (Dit. ......',
  'Kuala Lumpur (ANTARA) - Kedutaan Besar Republik Indonesia (KBRI) di Kuala Lumpur bersama Direktorat Pelindungan Warga Negara Indonesia (Dit. PWNI) Kementerian Luar Negeri RI memfasilitasi pemulangan 49 pekerja migran Indonesia (PMI) yang menjadi korban Tindak Pidana Perdagangan Orang (TPPO) ke tanah air pada Rabu.

Para korban terdiri atas 48 warga asal Nusa Tenggara Timur (NTT) dan satu warga asal Jawa Barat, dipulangkan melalui Bandara Internasional Kuala Lumpur (KLIA), di Selangor, Malaysia, setelah merampungkan seluruh proses pemberian keterangan sebagai saksi di pengadilan Malaysia.

&ldquo;Sejak menerima laporan masyarakat, KBRI Kuala Lumpur telah berupaya maksimal mengawal penanganan kasus ini. Upaya tersebut dilakukan secara menyeluruh, mulai dari memastikan penyelamatan dan perlindungan para korban, mendampingi mereka dalam proses hukum serta memperjuangkan pemenuhan hak-haknya, hingga memfasilitasi pemulangan ke Tanah Air," kata Duta Besar RI untuk Malaysia Raden Dato'' Moh. Iman Hascarya Kusumo saat melepas kepulangan 49 PMI dari Kuala Lumpur menuju Indonesia.

Dubes Iman menyampaikan bahwa perwakilan RI di Malaysia ingin memastikan bahwa para korban mendapatkan pelindungan dan pendampingan pada setiap tahapan penanganan kasus.

Dubes menjelaskan pengungkapan kasus TPPO ini berawal dari laporan masyarakat mengenai dugaan eksploitasi kerja terhadap puluhan PMI di kawasan Klang, Selangor.

Untuk menindaklanjuti laporan tersebut, KBRI Kuala Lumpur berkoordinasi dengan Polis Diraja Malaysia (PDRM) berhasil menyelamatkan ke-49 WNI dari sejumlah rumah penampungan milik majikan maupun agen pada Oktober 2025.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231632968-1.jpg',
  '["/uploads/local/trending/trending-1796231632968-1.jpg"]'::jsonb,
  true,
  true,
  '2026-12-02T15:34:26.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '126830c8-b979-4a8e-80d4-411dcc90a6e5',
  'KemenPPPA dorong revisi UU Perlindungan Anak dan UU SPPA dipercepat',
  'kemenpppa-dorong-revisi-uu-perlindungan-anak-dan-uu-sppa-dipercepat-sw5mgp',
  'Kementerian Pemberdayaan Perempuan dan Perlindungan Anak (PPPA) mendorong percepatan revisi Undang-Undang tentang ......',
  'Jakarta (ANTARA) - Kementerian Pemberdayaan Perempuan dan Perlindungan Anak (PPPA) mendorong percepatan revisi Undang-Undang tentang Perlindungan Anak (UU PA) dan Undang-Undang tentang Sistem Peradilan Pidana Anak (UU SPPA).

"Dalam revisi UU PA, kami mengusulkan tiga hal utama terkait pengasuhan, yaitu penguatan regulasi sistem pengasuhan nasional berbasis hak anak, penguatan pengasuhan sementara dan alternatif yang aman, serta penyusunan standar pengasuhan sesuai tahap perkembangan anak," kata Menteri PPPA Arifah Fauzi dalam keterangan di Jakarta, Rabu.

Hal itu dikatakannya dalam Rapat Dengar Pendapat (RDP) bersama Badan Legislasi (Baleg) DPR RI di Kompleks Parlemen, Jakarta.

Pihaknya juga mendorong agar regulasi memperkuat pencegahan kekerasan antar-anak, termasuk perundungan, serta perlindungan anak dari kekerasan di ruang digital, dan penyalahgunaan kecerdasan buatan (AI).

Menteri Arifah mengatakan penguatan regulasi juga perlu diikuti dengan pemerataan sarana dan sumber daya pendukung, seperti Lembaga Penempatan Anak Sementara (LPAS), Lembaga Pembinaan Khusus Anak (LPKA), Lembaga Penyelenggaraan Kesejahteraan Sosial (LPKS), dan Balai Pemasyarakatan (Bapas).

Selain itu penguatan layanan UPTD PPA dan pengembangan SIMFONI PPA versi 3 diperlukan, kata dia, agar penanganan kasus dapat berjalan lebih optimal dan didukung data yang berkualitas.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633050-2.jpg',
  '["/uploads/local/trending/trending-1796231633050-2.jpg"]'::jsonb,
  true,
  true,
  '2026-12-02T15:19:00.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'eb8b985e-cd7b-4822-801a-ba2537eb7bb8',
  'Pemda dan TNI-Polri intensifkan dialog redam konflik di Manokwari',
  'pemda-dan-tni-polri-intensifkan-dialog-redam-konflik-di-manokwari-aqj9q6',
  'Pemerintah daerah bersama aparat TNI-Polri mengintensifkan dialog dengan tokoh pemuda, tokoh adat, tokoh agama dan ......',
  'Manokwari (ANTARA) - Pemerintah daerah bersama aparat TNI-Polri mengintensifkan dialog dengan tokoh pemuda, tokoh adat, tokoh agama dan tokoh masyarakat guna meredam konflik sosial secara meluas di Kabupaten Manokwari, Papua Barat.

Gubernur Papua Barat Dominggus Mandacan di Manokwari, Rabu, mengatakan pemulihan stabilitas keamanan wilayah akibat aksi unjuk rasa berujung tindakan anarkis memerlukan keterlibatan seluruh elemen masyarakat.

"Kita semua punya tanggung jawab bersama untuk menjaga keamanan di Manokwari dan Papua Barat pada umumnya," ujar Dominggus.

Menurut dia, aksi tersebut merupakan buntut dari peristiwa pembakaran asrama mahasiswa Papua di Kendari, Sulawesi Tenggara, yang mengakibatkan satu mahasiswa meninggal dunia, sedangkan lainnya menderita luka-luka.

Pemerintah daerah berharap agar insiden di Kendari segera diusut hingga tuntas dan seluruh pelaku ditindak tegas sesuai mekanisme hukum yang berlaku, sehingga hal tersebut tidak terulang kembali pada masa mendatang.

"Unjuk rasa yang terjadi di Manokwari dan beberapa wilayah di Tanah Papua hari ini sebagai dampak dari peristiwa di Kendari," ujarnya.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633130-3.jpg',
  '["/uploads/local/trending/trending-1796231633130-3.jpg"]'::jsonb,
  true,
  true,
  '2026-12-02T14:32:14.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'dc21b21b-db3e-4462-9a13-215d0933f169',
  'Prabowo minta penanganan keamanan Papua utamakan keselamatan warga',
  'prabowo-minta-penanganan-keamanan-papua-utamakan-keselamatan-warga-ek0rcu',
  'Menteri Sekretaris Negara (Mensesneg) Prasetyo Hadi menyampaikan Presiden Prabowo Subianto memberikan perhatian serius ......',
  'Jakarta (ANTARA) - Menteri Sekretaris Negara (Mensesneg) Prasetyo Hadi menyampaikan Presiden Prabowo Subianto memberikan perhatian serius terhadap perkembangan situasi keamanan terkait Papua, termasuk kericuhan di Kendari, Sulawesi Tenggara, yang menimbulkan korban jiwa dan luka serta pembakaran asrama mahasiswa Papua.

"Bapak Presiden menyampaikan dukacita yang mendalam kepada seluruh keluarga korban. Beliau menegaskan bahwa segala bentuk kekerasan terhadap siapa pun tidak dapat ditoleransi," ujar Prasetyo dalam keterangan di Jakarta, Rabu.

Prasetyo mengatakan Presiden Prabowo telah menginstruksikan Menteri Koordinator Bidang Politik dan Keamanan, Panglima TNI, Kapolri dan Kepala BIN untuk segera mengambil langkah-langkah terkoordinasi guna memulihkan situasi keamanan, melindungi masyarakat, serta mencegah meluasnya konflik.

Ia menegaskan bahwa keselamatan dan perlindungan masyarakat menjadi prioritas utama Presiden dalam penanganan situasi tersebut.

"Negara harus hadir melindungi seluruh rakyat tanpa terkecuali, termasuk masyarakat Papua dan para mahasiswa Papua yang tengah menempuh pendidikan di berbagai wilayah Indonesia," kata Mensesneg.

Lebih lanjut, Prasetyo menyebut Presiden Prabowo juga memerintahkan agar seluruh tindakan kekerasan, pembakaran, dan penganiayaan diusut secara tuntas.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633206-4.jpg',
  '["/uploads/local/trending/trending-1796231633206-4.jpg"]'::jsonb,
  true,
  true,
  '2026-12-02T14:23:47.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '7f3b6edc-7602-4aac-9745-cc755c5dab71',
  'Bakom: Presiden libatkan akademisi kelola 12 juta ha aset negara',
  'bakom-presiden-libatkan-akademisi-kelola-12-juta-ha-aset-negara-1p7qid',
  'Presiden Prabowo Subianto mendukung keterlibatan akademisi dan perguruan tinggi dalam pengelolaan aset serta kekayaan ......',
  'Jakarta (ANTARA) - Presiden Prabowo Subianto mendukung keterlibatan akademisi dan perguruan tinggi dalam pengelolaan aset serta kekayaan negara yang telah dan akan diambil alih pemerintah yang diharapkan dapat memastikan kekayaan negara dikelola secara produktif dan memberikan manfaat.

Kepala Badan Komunikasi Pemerintah (Bakom) RI Syahganda Nainggolan dalam pernyataan yang diterima di Jakarta, Rabu mengatakan Presiden membuka ruang kepada akademisi untuk memberikan masukan dan pernyataan dalam acara HUT Partai Golkar ditujukan kepada profesor yang dinilai tidak jujur, bukan kepada kalangan akademisi secara keseluruhan.

"Saya bersama Menteri Dikti Saintek (Brian Yuliarto) itu diminta oleh Bapak Presiden untuk bagaimana mencari orang-orang terbaik dari perguruan tinggi agar ikut terlibat dalam membenahi, mengurus kembali harta-harta kekayaan negara itu agar bisa digunakan sebanyak-banyaknya untuk kepentingan ilmu pengetahuan dan rakyat banyak," ujar Syahganda seusai menghadiri Forum Akademisi: Bakom Mendengar, Sumbangsih Akademiki untuk Negeri di Kampus Universitas Airlangga, Surabaya, Rabu.

Para akademisi diharapkan dapat berkontribusi dalam membenahi dan mengelola kembali aset-aset negara, termasuk lahan tambang, hutan, dan perkebunan sawit.

Syahganda menjelaskan, aset negara yang dikelola pemerintah memiliki potensi besar untuk mendukung pembangunan nasional. Total lahan yang telah dan direncanakan untuk diambil alih negara diproyeksikan mencapai sekitar 12 juta hektare (ha) dalam waktu dekat, dari sebelumnya sekitar 8 juta ha.

Menurutnya, perguruan tinggi dapat berkontribusi melalui keahlian, hasil penelitian, dan sumber daya akademik yang dimiliki. Hasil riset kampus juga diharapkan dapat dimanfaatkan oleh BUMN maupun program-program strategis pemerintah, termasuk Koperasi Desa/Kelurahan Merah Putih dan program Makan Bergizi Gratis (MBG).',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633284-5.jpg',
  '["/uploads/local/trending/trending-1796231633284-5.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T14:07:48.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'a33358e3-ccc5-481f-8ecf-4633b796515c',
  'I.League yakin kompensasi FIFA pacu persaingan klub siapkan pemain',
  'ileague-yakin-kompensasi-fifa-pacu-persaingan-klub-siapkan-pemain-oazsyk',
  'Operator liga I.League meyakni kompensasi dari FIFA melalui Program FIFA Club Benefits untuk 15 klub sepak bola ......',
  'Jakarta (ANTARA) - Operator liga I.League meyakni kompensasi dari FIFA melalui Program FIFA Club Benefits untuk 15 klub sepak bola Indonesia akan memacu persaingan klub-klub dalam menyiapkan pemain untuk direkrut oleh tim nasional.

"Ya, tentu saja (kompensasi FIFA ini akan memacu klub-klub bersaing menyiapkan pemainnya)," kata Direktur Kompetisi I.League Asep Saputra kepada wartawan pada acara FIFA-PSSI Football Governance Conference 2026 di Jakarta, Rabu.

Ia menyampaikan hal itu menanggapi pemberian kompensasi FIFA untuk 15 klub Indonesia yang telah mengirim pemain untuk tampil pada kualifikasi dan putaran final Piala Dunia 2026.

Klub-klub penerima manfaat Program FIFA Club Benefits adalah Persib Bandung, Persija Jakarta, Dewa United Banten FC, Borneo FC Samarinda, Persebaya Surabaya, Persis Solo, PSS Sleman, dan Madura United FC.

Kemudian, Malut United FC, Persikabo 1973, Arema FC, Bhayangkara Presisi Lampung FC, Persik Kediri, PSM Makassar, dan PS Barito Putera.

Nilai kompensasi yang diperoleh total mencapai 678.000 dolar AS, dengan nilai terbesar diterima Persib sebesar 219 ribu dolar AS karena memiliki pemain yang bermain dalam kualifikasi dan putaran final Piala Dunia.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633367-6.jpg',
  '["/uploads/local/trending/trending-1796231633367-6.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T13:31:11.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '1704c946-5b3d-413b-ac76-b3f207b4c94f',
  'Mata Elang Berulah di Tangerang, Rampas Motor-Cekcok dengan Polisi',
  'mata-elang-berulah-di-tangerang-rampas-motor-cekcok-dengan-polisi-916dan',
  'Insiden cekcok antara Polsek Cikupa dan debt collector terjadi setelah warga melapor sepeda motornya diambil paksa. Polisi edukasi aturan penarikan kendaraan....',
  'Sejumlah anggota Polsek Cikupa terlibat cekcok dengan sekelompok '' mata elang '' (matel) atau penagih utang pihak ketiga ( debt collector/ DC) di kantor PT APL BM di kawasan Citra Raya, Kabupaten Tangerang, Banten, Selasa (1/12).

Perdebatan tersebut dipicu pengaduan seorang warga bernama Angela yang mengaku sepeda motornya diambil secara paksa oleh kelompok penagih utang saat melintas di kawasan Citra Raya.

Insiden adu mulut antara polisi dan kelompok matel itu terekam dalam video yang beredar di media sosial. Dalam rekaman tersebut, kedua pihak terlihat saling membentak dengan suara keras. Namun, tidak terlihat adanya kontak fisik.

Kanit Reskrim Polsek Cikupa, Ipda Syaiful Rusdiansyah mengatakan, kedatangan petugas ke kantor debt collector bertujuan menindaklanjuti pengaduan Angela.

Dalam kedatangan aparat, kata Syaiful, petugas juga memberikan edukasi kepada kelompok penagih utang mengenai aturan penarikan kendaraan.

"Kita berikan edukasi kalau di dalam undang-undang terkait penarikan jaminan fidusia kepada debitur, penarikan tidak boleh dilakukan secara sewenang-wenang, terutama di ruas jalan. Karena perbuatan tersebut dapat membahayakan diri sendiri maupun orang lain," kata Syaiful, Rabu (2/12).',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633563-7.jpg',
  '["/uploads/local/trending/trending-1796231633563-7.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T16:59:51.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '71f2863f-3a9f-401b-995f-91241ffaefcf',
  'Gubernur-Kapolda Sultra Jamin Keamanan Mahasiswa Papua Pascabentrok',
  'gubernur-kapolda-sultra-jamin-keamanan-mahasiswa-papua-pascabentrok-83syi7',
  'Gubernur Sultra, Andi Sumangerukka, jamin keamanan mahasiswa Papua di Kendari. Pemprov siapkan tempat tinggal sementara dan pengamanan 24 jam....',
  'Gubernur Sulawesi Tenggara (Sultra), Andi Sumangerukka menjamin keamanan serta mencegah terjadinya bentrokan mahasiswa Papua dengan warga di Kota Kendari tidak terulang kembali.

"Saya bersama bapak kapolda menjamin keamanan mahasiswa asal Papua yang menempuh pendidikan di Sulawesi Tenggara," kata Andi Sumangerukka dalam keterangannya, Rabu (2/12).

Purnawirawan TNI ini mengatakan Pemprov Sultra telah memfasilitasi seluruh mahasiswa Papua yang berada di Kendari untuk menyiapkan tempat tinggal sementara.

"Pemerintah Provinsi Sulawesi Tenggara juga akan memfasilitasi tempat tinggal sementara bagi mereka di Balai Pelatihan Kesehatan (Bapelkes) Kendari," ungkapnya.

Andi Sumangerukka menuturkan pihak kepolisian dan TNI akan melakukan pengamanan serta penjagaan di lokasi tempat tinggal sementara para mahasiswa Papua.

"Tempat itu akan dijaga satu kali 24 jam oleh rekan-rekan TNI dan kepolisian," ujarnya.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633750-8.jpg',
  '["/uploads/local/trending/trending-1796231633750-8.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T16:30:27.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'bceb931b-26a2-45b6-8afc-7624ae75ad53',
  'Kasus Siswi Malang: 4 Tersangka Dijerat Pasal Pembunuhan Berencana',
  'kasus-siswi-malang-4-tersangka-dijerat-pasal-pembunuhan-berencana-36ztdm',
  'Polda Jatim resmi menjerat empat remaja sebagai tersangka pembunuhan berencana dalam kasus tewasnya siswi SMAN 7 Malang. Empat tersangka lagi pasal pembiaran....',
  'Polda Jawa Timur (Jatim) menjerat empat tersangka utama kasus dugaan perundungan dan pengeroyokan yang menewaskan siswi SMAN 7 Malang, Silva Nur Intania Putri (17), dengan pasal pembunuhan berencana.

Keempat tersangka atau anak berkonflik dengan hukum (ABH) yang disangkakan pasal pembunuhan berencana itu yakni CAN (16), SP (16), IDH (17), dan WRLI (16). Seluruhnya merupakan remaja putri dan masih berstatus sebagai pelajar di sejumlah SMA Kota Malang.

Kabid Humas Polda Jatim Kombes Jules Abraham Abast menyebut, peningkatan konstruksi hukum menuju pasal pembunuhan berencana tersebut telah disepakati bersama antara penyidik dengan jaksa penuntut umum.

Penetapan tersangka itu, kata dia, juga berdasarkan fakta serta alat bukti yang terkumpul.

"Penyidik telah melakukan koordinasi intensif dengan pihak kejaksaan selaku penuntut umum. Berdasarkan hasil koordinasi tersebut telah terdapat kesepahaman antara penyidik dan pihak kejaksaan terkait penerapan pasal pembunuhan berencana," kata Jules, saat konferensi pers di Mapolda Jatim, Surabaya, Rabu (2/12) malam.

Jules melanjutkan, dengan demikian konstruksi pasal yang dipersangkakan terhadap keempat tersangka utama itu yakni Pasal 459 juncto Pasal 20 atau Pasal 458 ayat (1) juncto Pasal 20 Undang-Undang Nomor 1 tahun 2023 tentang KUHP, dan atau Pasal 80 ayat (1), (2), dan (3) juncto Pasal 76C Undang-Undang Nomor 35 Tahun 2014 tentang Perubahan atas Undang-Undang Nomor 23 Tahun 2002 tentang Perlindungan Anak.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231633903-9.jpg',
  '["/uploads/local/trending/trending-1796231633903-9.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T16:22:48.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '52fbee06-5e0f-4c01-b022-4884f93434dd',
  'Di Reuni 212, Habiburohkman Janji Tampung Aspirasi Buka Kasus KM 50',
  'di-reuni-212-habiburohkman-janji-tampung-aspirasi-buka-kasus-km-50-143mg4',
  'Ketua Komisi III DPR Habiburokhman berjanji menampung aspirasi peserta reuni 212, termasuk tuntutan untuk membongkar tragedi KM 50 dan mengadili Jokowi....',
  'Ketua Komisi III DPR Habiburokhman berjanji menampung aspirasi umat yang menghadiri reuni akbar 212 di Monas, Jakarta Pusat, Rabu (2/12).

Dalam acara itu, pembaca acara yakni Hanif Alatas awalnya menyinggung kehadiran Habiburokhman.

Ia mengatakan Komisi III DPR RI membidangi hukum. Oleh karena itu, ia berharap aspirasi peserta 212 soal peristiwa 212 bisa disambut.

Peristiwa itu adalah bentrokan antara polisi dengan Laskar FPI terjadi di Tol Cikampek KM 50. Dalam insiden tersebut, enam anggota Laskar FPI tewas ditembak aparat kepolisian.

Habiburokhman lalu menyambut pernyataan itu. Ia berjanji akan menampung dan memperjuangkan aspirasi peserta reuni.

"Saya selaku Ketua Komisi III DPR siap menampung aspirasi saudara sekalian, siap memperjuangkan aspirasi saudaraku sekalian," ujar Habib yang Ketua Fraksi Gerindra di MPR.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231634057-10.jpg',
  '["/uploads/local/trending/trending-1796231634057-10.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T15:59:37.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'dd70a7a3-44cb-4504-877c-3550fde54d47',
  'Hasto: PDIP Masih Tunggu Instruksi Megawati soal Pilihan Cawapres',
  'hasto-pdip-masih-tunggu-instruksi-megawati-soal-pilihan-cawapres-jw61rj',
  'Sekjen PDIP Hasto mengatakan anggota partainya di MPR masih menunggu instruksi Ketum Megawati terkait calon wakil presiden pilihan....',
  'Sekretaris Jenderal (Sekjen) PDIP Hasto Kristiyanto menyatakan fraksi partainya di MPR masih menunggu instruksi Ketua Umum Megawati Soekarnoputri soal pilihan calon wakil presiden.

Sebelumnya Presiden RI Prabowo Subianto mengajukan dua calon wapres dari kabinetnya yakni Menko PM Sugiono yang juga Sekjen Gerindra dan Menteri Pertanian Amran Sulaiman--yang sejauh ini nonpartai.

Sugiono dan Amran ditawarkan untuk salah satunya dipilih MPR menggantikan Gibran Rakabuming Raka yang mundur dari jabatan wapres.

Hasto mengatakan pilihan fraksinya untuk menjadi wapres itu akan disampaikan pada momentum yang tepat. Sementara ini, Hasto menegaskan Megawati telah menginstruksikan kadernya di MPR guna memastikan proses pemilihan wapres berjalan sesuai peraturan perundang-undangan.

"Instruksinya untuk mengamankan seluruh jalannya persidangan agar berjalan dengan baik sesuai dengan tata tertib MPR RI, nama nanti akan diberikan pada momentum yang tepat," ujar Hasto di Sekolah Partai, Rabu (2/12).

Namun, Hasto mengatakan fraksi partainya di MPR terus menjalin komunikasi dengan fraksi-fraksi lain.',
  'Nasional',
  'nasional',
  '[{"name":"Nasional","slug":"nasional"}]'::jsonb,
  array['nasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231634229-11.jpg',
  '["/uploads/local/trending/trending-1796231634229-11.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T15:45:27.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'e882aa9a-2cc6-4ee8-a10f-40fcf7ffad5c',
  'ESDM: BBM dari Sampah Plastik di Surabaya Sudah Bisa Dijual Terbatas',
  'esdm-bbm-dari-sampah-plastik-di-surabaya-sudah-bisa-dijual-terbatas-32u651',
  'Kementerian ESDM menerbitkan izin penjualan bahan bakar minyak (BBM) jenis solar hasil pengolahan sampah plastik di Surabaya, Jawa Timur....',
  'Kementerian Energi dan Sumber Daya Mineral (ESDM) menerbitkan izin penjualan bahan bakar minyak (BBM) solar hasil pengolahan sampah plastik di Surabaya, Jawa Timur.

Namun, BBM tersebut belum bisa dijual secara bebas karena penggunaannya dibatasi hanya untuk perusahaan atau koperasi tertentu yang tercantum dalam izin.

Direktur Jenderal Energi Baru, Terbarukan, dan Konservasi Energi (EBTKE) Kementerian ESDM Eniya Listiani Dewi mengatakan izin usaha untuk BBM hasil proses pirolisis tersebut telah diterbitkan melalui sistem Online Single Submission (OSS). Perizinan yang diberikan berupa pemenuhan standar mutu.

"Ini baru pertama kali BBM boleh dari sampah plastik. Perizinannya hanya standar mutu saja. Jadi, perizinan yang dilakukan oleh pembangkit yang ada di Benowo, Surabaya, PT Prakarsa Energi Sejahtera," ujar Eniya di Kementerian Koordinator Bidang Pangan, Jakarta Pusat, Selasa (1/12).

Ia menjelaskan BBM hasil pengolahan sampah plastik tersebut sudah bisa dijual, tetapi pembelinya harus sesuai dengan nama perusahaan atau badan usaha yang tercantum dalam dokumen perizinan.

Dengan demikian, produk tersebut tak dapat dipasarkan secara bebas kepada masyarakat.',
  'Ekonomi',
  'ekonomi',
  '[{"name":"Ekonomi","slug":"ekonomi"}]'::jsonb,
  array['ekonomi']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231634356-12.jpg',
  '["/uploads/local/trending/trending-1796231634356-12.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T14:30:52.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'fd925df1-0e33-44ed-ba2b-af5d8cc78b05',
  'Mendag Bidik Transaksi Harbolnas 2026 Tembus Rp40 T',
  'mendag-bidik-transaksi-harbolnas-2026-tembus-rp40-t-hgiavx',
  'Menteri Perdagangan (Mendag) Budi Santoso menargetkan Hari Belanja Online Nasional (Harbolnas) 2026 mencatat transaksi hingga Rp40 triliun....',
  'Menteri Perdagangan (Mendag) Budi Santoso menargetkan Hari Belanja Online Nasional (Harbolnas) 2026 mencatat transaksi hingga Rp40 triliun.

Program yang digelar pada 10-16 Desember 2026 itu diharapkan dapat memperluas pasar produk industri dan usaha mikro, kecil, dan menengah (UMKM) dalam negeri.

"Kita ingin menyediakan pasar buat industri kita, buat UMKM kita," ujar Budi dalam Rapat Koordinasi Pusat dan Daerah (Rakorpusda) Pertumbuhan Ekonomi 2026 di Jakarta, Selasa (1/12).

Budi mengatakan industri dan UMKM selama ini memiliki kemampuan untuk memproduksi barang, tetapi masih menghadapi kendala dalam pemasaran.

Karena itu, pemerintah mendorong program belanja nasional untuk membantu mempertemukan produk lokal dengan konsumen sekaligus meningkatkan daya beli masyarakat.

Ia mencatat transaksi program belanja nasional pada tahun lalu mencapai Rp3,93 triliun. Sementara itu, transaksi hingga kuartal III 2026 telah mencapai Rp259 triliun.',
  'Ekonomi',
  'ekonomi',
  '[{"name":"Ekonomi","slug":"ekonomi"}]'::jsonb,
  array['ekonomi']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231634588-13.jpg',
  '["/uploads/local/trending/trending-1796231634588-13.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T14:00:39.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '15e00e75-52eb-4d4c-86ee-6e72cc4b9149',
  'Bakom Pastikan Daging Babi Tak Disajikan dalam MBG di Cirebon',
  'bakom-pastikan-daging-babi-tak-disajikan-dalam-mbg-di-cirebon-kueqw5',
  'Bakom RI memastikan daging yang terindikasi mengandung babi dan sempat dikirim ke dapur MBG di Kab. Cirebon, Jabar, tidak disajikan kepada penerima manfaat....',
  'Badan Komunikasi Pemerintah ( Bakom ) RI memastikan daging yang terindikasi mengandung babi dan sempat dikirim ke dapur Makan Bergizi Gratis ( MBG ) di Kabupaten Cirebon, Jawa Barat, tidak sampai diolah maupun disajikan kepada penerima manfaat.

Temuan tersebut terjadi di dapur MBG alias Satuan Pelayanan Pemenuhan Gizi (SPPG) Babakan 2 pada 1 September 2026.

Sebanyak 90 kilogram (kg) daging yang dipesan sebagai daging sapi dihentikan penggunaannya setelah petugas menemukan perubahan warna saat bahan baku mulai dicairkan.

Plt Deputi IV Bakom RI Hariqo Satria mengatakan Pengawas Gizi SPPG mendeteksi ketidaksesuaian karakteristik daging saat proses pencairan.

Kepala SPPG kemudian menghentikan proses produksi dan mengirim sampel untuk pemeriksaan laboratorium. Hasil pemeriksaan menunjukkan daging tersebut mengandung babi.

"Penanganan kasus berjalan sejak 1 September 2026 hingga pelaporan kepada Satgas MBG Kabupaten Cirebon pada 7 September 2026. SPPG menolak pembayaran, koordinator wilayah mengeluarkan pemasok dari daftar pemasok SPPG, dan kepolisian telah meminta keterangan pengelola SPPG," ujar Hariqo dalam keterangan resmi, Rabu (2/12).',
  'Ekonomi',
  'ekonomi',
  '[{"name":"Ekonomi","slug":"ekonomi"}]'::jsonb,
  array['ekonomi']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231638667-14.jpg',
  '["/uploads/local/trending/trending-1796231638667-14.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T13:24:44.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '8dba74e4-9a3e-48da-8f6d-6f2558144f53',
  '5 Instansi Ini Masih Sepi Pelamar CPNS 2026, Apa Saja?',
  '5-instansi-ini-masih-sepi-pelamar-cpns-2026-apa-saja-uly26n',
  'Sejumlah instansi pemerintah masih mencatat jumlah pelamar yang relatif sedikit dalam seleksi Calon Pegawai Negeri Sipil (CPNS) 2026....',
  'Sejumlah instansi pemerintah masih mencatat jumlah pelamar yang relatif sedikit dalam seleksi Calon Pegawai Negeri Sipil (CPNS) 2026 .

Bahkan, beberapa instansi memiliki pelamar yang belum mengirimkan dokumen persyaratan meski telah membuat akun pendaftaran.

Berdasarkan data Badan Kepegawaian Negara (BKN) per 1 Desember 2026 pukul 09.49 WIB, Kementerian Luar Negeri menjadi instansi dengan jumlah pelamar paling sedikit.

Melansir rilis resmi Badan Komunikasi Pemerintah (Bakom RI), dari 22 kementerian dan lembaga yang telah membuka lowongan, Kemlu baru menerima 110 pelamar. Namun, belum ada satu pun yang menyelesaikan pengiriman dokumen atau submit.

Badan Intelijen Negara (BIN) berada di urutan berikutnya dengan 329 pelamar. Dari jumlah tersebut, baru empat orang yang telah mengirimkan dokumen persyaratan.

Selanjutnya, Kementerian Pendidikan Dasar dan Menengah mencatat 475 pelamar, tetapi baru empat orang yang menyelesaikan pengiriman dokumen.',
  'Ekonomi',
  'ekonomi',
  '[{"name":"Ekonomi","slug":"ekonomi"}]'::jsonb,
  array['ekonomi']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231638783-15.jpg',
  '["/uploads/local/trending/trending-1796231638783-15.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T13:03:42.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '3aa77bf8-9a6a-4882-a95d-3bdd498af2c5',
  'Wamenko Dradjad Ungkap 4 Mesin Utama Kejar Pertumbuhan Ekonomi RI',
  'wamenko-dradjad-ungkap-4-mesin-utama-kejar-pertumbuhan-ekonomi-ri-cwayi5',
  'Wamenko Perekonomian Dradjad Hari Wibowo mengungkap empat mesin utama untuk mengejar target pertumbuhan ekonomi nasional pada 2027 sebesar 6 persen....',
  'Wakil Menteri Koordinator Bidang Perekonomian Dradjad Hari Wibowo mengungkap empat mesin utama untuk mengejar target pertumbuhan ekonomi nasional pada 2027 sebesar 6 persen.

Dradjad mengatakan empat mesin tersebut adalah mendorong investasi produktif di sektor bernilai tambah tinggi, meningkatkan produktivitas tenaga kerja dan industri, memperkuat ekspor bernilai tambah melalui hilirisasi dan efisiensi logistik, serta menjaga stabilitas makroekonomi dan disiplin fiskal.

"Kuncinya bukan hanya mendorong pertumbuhan yang lebih tinggi, tapi memastikan fondasi pertumbuhan semakin kuat, produktif, dan inklusif," ujar Dradjad dalam acara Pertama Bank Economic Outlook 2027 di Jakarta, Selasa (1/12), dikutip melalui keterangan resmi.

Ia menjelaskan dorongan pada mesin investasi dan hilirisasi mulai terlihat dari realisasi investasi kuartal III 2026 yang mencapai Rp528,7 triliun.

Menurut Dradjad, sebanyak 51,4 persen di antaranya mengalir ke luar Pulau Jawa yang ditopang pengembangan 25 Kawasan Ekonomi Khusus (KEK) dengan menekan Incremental Capital Output Ratio (ICOR) ke kisaran 4 persen.

Kemudian, di jalur ekspor dan perluasan pasar, pemerintah mengoptimalkan peran BUMN Ekspor (DSI) sebagai perantara tunggal untuk memverifikasi keakuratan dokumen ekspor sebelum masuk ke sistem kepabeanan tanpa mengambil alih transaksi komersial eksportir.',
  'Ekonomi',
  'ekonomi',
  '[{"name":"Ekonomi","slug":"ekonomi"}]'::jsonb,
  array['ekonomi']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231638935-16.jpg',
  '["/uploads/local/trending/trending-1796231638935-16.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T12:35:12.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'cf4bda4b-716d-4951-904f-a0c23fc7d883',
  'Hansi Flick Abaikan Persaingan Juara La Liga: Yang Penting Menang',
  'hansi-flick-abaikan-persaingan-juara-la-liga-yang-penting-menang-6y8gbc',
  'Pelatih Barcelona Hansi Flick fokus pada kemenangan melawan Atletico Madrid tanpa memikirkan persaingan gelar juara La Liga....',
  'Pelatih Barcelona Hansi Flick tidak ingin terlalu memikirkan persaingan perebutan gelar juara La Liga . Fokus utama Barcelona adalah meraih kemenangan di setiap laga.

Pernyataan tersebut disampaikan Flick menjelang pertandingan Barcelona melawan Atletico Madrid pada pekan ke-15 La Liga. Duel kedua tim akan berlangsung di Stadion Camp Nou, Kamis (3/12) dini hari WIB.

Flick menyebut kemenangan atas Atletico menjadi penting karena lawannya saat ini menempati posisi kedua klasemen. Meski demikian, ia tidak ingin para pemain terbebani oleh perhitungan selisih poin dalam persaingan gelar.

"Yang penting bagi kami adalah menang, terlebih karena kami menghadapi tim peringkat kedua. Namun, kami fokus memenangkan pertandingan dan tidak melihat selisih poin. Perjalanan masih panjang, masih ada 24 pertandingan lagi," ujar Flick, seperti dikutip dari Marca .

Flick juga menilai Barcelona dan Atletico sama-sama memiliki kualitas untuk mengatasi persoalan pemain yang absen. Ia menganggap kedua tim mempunyai kedalaman skuad yang cukup untuk menghadapi situasi tersebut.

"Kami berdua memiliki kualitas untuk mengelola situasi, ada kualitas di kedua bangku cadangan. Kami memiliki kualitas hebat, yang telah kami tunjukkan musim ini."',
  'Olahraga',
  'olahraga',
  '[{"name":"Olahraga","slug":"olahraga"}]'::jsonb,
  array['olahraga']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639082-17.jpg',
  '["/uploads/local/trending/trending-1796231639082-17.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T16:45:00.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'ee18c988-30fb-48c7-a1ab-20c0ec5f4ba2',
  'Profil Farazandi Fidinansyah yang Daftar Jadi Calon Ketua Umum FFI',
  'profil-farazandi-fidinansyah-yang-daftar-jadi-calon-ketua-umum-ffi-89j162',
  'Berikut profil Farazandi Fidinansyah yang mendaftar sebagai calon Ketua Umum Federasi Futsal Indonesia (FFI)....',
  'Farazandi Fidinansyah resmi mendaftarkan diri sebagai calon Ketua Umum Federasi Futsal Indonesia ( FFI ) periode 2026-2030 pada hari terakhir pendaftaran, Rabu (2/12). Berikut profil Farazandi yang dikenal sebagai pengusaha sekaligus politisi.

Politisi Partai Amanat Nasional (PAN) tersebut maju dengan mengklaim dukungan mayoritas sebanyak 47 pemilik hak suara. Rincian dukungan itu berasal dari 30 Asosiasi Futsal Provinsi (AFP), 11 klub putra, dan enam klub putri.

Pria yang dikenal sebagai putra mantan Ketua Umum PP Muhammadiyah, Din Syamsuddin, ini memiliki latar belakang pendidikan yang lekat dengan bisnis dan manajemen. Farazandi meraih gelar sarjana Marketing Communication di Prasetiya Mulya Business School dan gelar magister Event Management di Coventry University, Inggris.

Sebelum mencalonkan diri sebagai ketua umum, Farazandi telah meniti karier sebagai dosen, juga pengusaha. Di sektor korporasi, saat ini dia menjabat sebagai Komisaris Independen PT Elnusa Tbk dan Strategic People and Business Partnership Advisory Telkomsel sejak Agustus 2025.

Di panggung politik, sosok berusia 37 tahun yang juga aktif di BPP HIPMI tersebut pernah duduk sebagai anggota DPRD Provinsi DKI Jakarta periode 2019-2024 dari Fraksi PAN.

Kiprah Farazandi di dunia si kulit bulat bermula saat dirinya menjadi pembina klub sepak bola PSJS yang kini dikenal sebagai Jaksel FC dan Persikabo. Langkahnya berlanjut ketika dilantik menjadi bagian dari kepengurusan FFI pada 2024 di bawah koordinasi Komite Eksekutif (Exco) Kawendra Lukistian.',
  'Olahraga',
  'olahraga',
  '[{"name":"Olahraga","slug":"olahraga"}]'::jsonb,
  array['olahraga']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639240-18.jpg',
  '["/uploads/local/trending/trending-1796231639240-18.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T16:15:48.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '85e760c3-9b1a-4eef-8ece-0e82fcca42b3',
  'Bursa Ketum PSSI Masih Nihil Pendaftar, KP Ingatkan Aturan Ketat Paket',
  'bursa-ketum-pssi-masih-nihil-pendaftar-kp-ingatkan-aturan-ketat-paket-pfrx5x',
  'Komite Pemilihan (KP) menyatakan belum ada satu pun kandidat yang mendaftar dalam bursa calon Ketua Umum dan Exco PSSI periode 2027-2031 hingga Rabu (2/12)....',
  'Komite Pemilihan (KP) menyatakan belum ada satu pun kandidat yang mendaftar dalam bursa calon Ketua Umum dan anggota Komite Eksekutif (Exco) PSSI periode 2027-2031 hingga Rabu (2/12).

Ketua KP PSSI Amir Burhannudin memastikan belum ada berkas pencalonan resmi yang masuk, baik secara langsung, melalui kurir, maupun lewat surat elektronik.

Padahal, masa pendaftaran menuju Kongres Biasa Pemilihan pada 6 Januari 2027 tersebut sudah memasuki hari ketiga dari batas akhir 6 Desember 2026.

"Belum ada, sampai sekarang belum ada yang mendaftar secara resmi ya, baik di email, ataupun kurir, ataupun datang sendiri belum ada," ujar Amir di Jakarta, Rabu (2/12).

Meski demikian, Amir mencatat lalu lintas konsultasi dan pengunduhan formulir melalui situs resmi PSSI cukup padat. Banyak pihak menanyakan mekanisme pencalonan karena pemilihan kali ini menerapkan regulasi baru berupa sistem paket.

Dalam aturan tersebut, PSSI membatasi maksimal dua figur yang dapat maju sebagai calon ketua umum dengan syarat minimal 35 dukungan. Dukungan itu wajib memiliki komposisi ketat berupa 20 suara klub serta 15 suara gabungan Asosiasi Provinsi (Asprov) atau asosiasi anggota lainnya.',
  'Olahraga',
  'olahraga',
  '[{"name":"Olahraga","slug":"olahraga"}]'::jsonb,
  array['olahraga']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639357-19.jpg',
  '["/uploads/local/trending/trending-1796231639357-19.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T15:45:48.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'bd089ab6-aea8-4ffc-b263-4332e7846257',
  'Hakim Danish Finis ke-8 di Moto3 2026, Sang Guru Senang Bukan Kepalang',
  'hakim-danish-finis-ke-8-di-moto3-2026-sang-guru-senang-bukan-kepalang-xu77kr',
  'Kemampuan Hakim Danish menempati peringkat kedelapan dalam Moto3 2026 mendapat sambutan dari sang mentor sekaligus manajer Zulfahmi Khairuddin....',
  'Kemampuan Hakim Danish menempati peringkat kedelapan dalam Moto3 2026 mendapat sambutan dari sang mentor sekaligus manajer Zulfahmi Khairuddin.

Danish membuktikan daya saing dalam ajang Grand Prix balap roda dua ''kelas ringan''. Selain menduduki peringkat kedelapan dengan 128 poin, Danish juga mencatatkan gelar di Moto3 Ceko dan podium di Moto3 Italia.

"Musim yang baik untuk seorang pembalap pendatang baru! Sampai jumpa lagi tahun depan," kata Khairuddin.

Mantan pembalap yang pernah berlaga di kelas 125cc dan Moto3 sejak 2009 hingga 2015 itu juga memberikan apresiasi kepada sponsor yang memberi dukungan.

"Terima kasih kepada MSi Racing Team atas segala usaha, bimbingan dan komitmen dalam menjaga serta membimbing Danish sepanjang musim ini," ucap Khairuddin dikutip dari Harian Metro.

AEON Credit Service jadi sponsor utama, sementara ada pula sokongan dari Sirkuit Internasional Sepang (SIC) dan Kementerian Pemuda dan Olahraga Malaysia.',
  'Olahraga',
  'olahraga',
  '[{"name":"Olahraga","slug":"olahraga"}]'::jsonb,
  array['olahraga']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639509-20.jpg',
  '["/uploads/local/trending/trending-1796231639509-20.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T15:15:00.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'b835f8ae-f322-459d-abd7-0947637a7e59',
  'Detik-detik Petugas Selamatkan Warga dan Anjing usai Badai Terjang LA',
  'detik-detik-petugas-selamatkan-warga-dan-anjing-usai-badai-terjang-la-vflumg',
  'Pemadam kebakaran Los Angeles, Amerika Serikat menyelamatkan seseorang yang terjebak di tengah banjir pada Selasa (1/12)....',
  'Pemadam kebakaran Los Angeles, Amerika Serikat menyelamatkan seseorang yang terjebak di tengah banjir pada Selasa (1/12).

Petugas juga mengevakuasi seekor anjing di tengah badai dahsyat yang mencakup sebagian wilayah California.

Banjir bandang mengakibatkan evakuasi, operasi penyelamatan dan penutupan sekolah.',
  'Internasional',
  'internasional',
  '[{"name":"Internasional","slug":"internasional"}]'::jsonb,
  array['internasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639623-21.jpg',
  '["/uploads/local/trending/trending-1796231639623-21.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T16:30:00.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '9aae9609-6b73-4ba6-a76a-7fa6bb891a21',
  'Luapan Air Rendam Sejumlah Jalan di California hingga Los Angeles',
  'luapan-air-rendam-sejumlah-jalan-di-california-hingga-los-angeles-b11gua',
  'Curah hujan tinggi menyebabkan sejumlah sungai meluap dan merendam jalan di California, Amerika Serikat, pada Selasa (1/12)....',
  'Curah hujan tinggi menyebabkan sejumlah sungai meluap dan merendam jalan di California, Amerika Serikat, pada Selasa (1/12).',
  'Internasional',
  'internasional',
  '[{"name":"Internasional","slug":"internasional"}]'::jsonb,
  array['internasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639761-22.jpg',
  '["/uploads/local/trending/trending-1796231639761-22.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T15:30:00.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '95cb260a-b409-49d7-931b-884fe1e569ba',
  'Penampakan Dua Masjid Texas AS yang Diduga Sengaja Dibakar',
  'penampakan-dua-masjid-texas-as-yang-diduga-sengaja-dibakar-7gjk9l',
  'Dua masjid di Texas, Amerika Serikat, kebakaran di waktu tidak jauh berbeda pada Selasa (1/12)....',
  'Dua masjid di Texas, Amerika Serikat, kebakaran di waktu tidak jauh berbeda pada Selasa (1/12).

Kebakaran tersebut terjadi di The Rio Grande Valley Islamic Center di Weslaco pada Selasa pagi.

Pita polisi berwarna kuning dipasang mengelilingi masjid saat petugas pemadam kebakaran memeriksa area tersebut.

Pihak berwenang mengatakan masjid sedang tidak digunakan saat kebakaran berlangsung dan tidak ada korban luka.

Pejabat setempat juga membuka penyelidikan kebakaran dua masjid yang diduga saling berkaitan.

Council on American-Islamic Relation bahkan mengumumkan penawaran hadiah sebesar US$10.000 (Rp183 juta) bagi siapa pun yang memiliki informasi mengenai kedua kebakaran tersebut.',
  'Internasional',
  'internasional',
  '[{"name":"Internasional","slug":"internasional"}]'::jsonb,
  array['internasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231639902-23.jpg',
  '["/uploads/local/trending/trending-1796231639902-23.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T15:00:25.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '006ac08e-f335-447d-b7e0-85fe63186256',
  'Pelajar China Ditangkap usai Dorong Perempuan ke Rel di Jepang',
  'pelajar-china-ditangkap-usai-dorong-perempuan-ke-rel-di-jepang-ffkd3q',
  'Polisi menangkap seorang pelajar China, Zhang Yuxuan usai mendorong acak perempuan berusia 19 tahun Haruka Yanase ke rel kereta di stasiun JR Bakurocho Tokyo....',
  'Polisi Jepang menangkap seorang pelajar asal China, Zhang Yuxuan (20 tahun, usai mendorong secara acak perempuan berusia 19 tahun Haruka Yanase ke rel kereta di stasiun JR Bakurocho, Tokyo, Jepang.

Zhang ditangkap di sekitar stasiun dengan tuduhan pembunuhan terhadap Yanase. Perempuan ini tewas usai tertabrak kereta tujuan Tsudanuma.

Menurut keterangan polisi pelaku dan korban tak saling kenal. Dia hanya memilih orang secara acak dan mendorongnya ke rel.

Berdasarkan rekaman CCTV pelaku terlihat mendorong korban yang sedang antre bersama penumpang lain.

Zhang dilaporkan tiba di Tokyo pada Oktober lalu dan tengah menempuh pendidikan di Jepang. Saat dimintai keterangan polisi, dia mengaku mencari perhatian dari sang ibu yang belum pernah mengunjunginya di ibu kota Negeri Sakura ini.

"Jadi, saya pikir, saya mungkin bisa melihat dia jika saya melakukan tindakan kriminal," kata Zhang, dikutip The Independent .',
  'Internasional',
  'internasional',
  '[{"name":"Internasional","slug":"internasional"}]'::jsonb,
  array['internasional']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640089-24.jpg',
  '["/uploads/local/trending/trending-1796231640089-24.jpg"]'::jsonb,
  true,
  false,
  '2026-12-02T14:30:30.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'd8b9aa80-199b-4b6b-84bf-c2d802fbddd1',
  '6 risiko membeli rumah yang hanya memiliki AJB, wajib tahu!',
  '6-risiko-membeli-rumah-yang-hanya-memiliki-ajb-wajib-tahu-t2prqc',
  'Membeli rumah menjadi salah satu keputusan finansial yang membutuhkan pertimbangan matang. Selain memperhatikan lokasi, ......',
  'Jakarta (ANTARA) - Membeli rumah menjadi salah satu keputusan finansial yang membutuhkan pertimbangan matang. Selain memperhatikan lokasi, harga, kondisi bangunan, dan fasilitas, calon pembeli juga perlu memastikan legalitas tanah serta dokumen kepemilikannya.

Salah satu hal yang perlu diperhatikan adalah rumah atau tanah yang hanya memiliki Akta Jual Beli (AJB), tetapi belum dilengkapi Sertifikat Hak Milik (SHM) atau sertifikat hak atas tanah lainnya. Kondisi ini kerap ditemukan dalam transaksi properti, terutama pada rumah yang dijual secara perorangan atau berada di kawasan permukiman lama.

Lantas, apa risiko membeli rumah yang masih berstatus AJB? Apakah properti tersebut aman untuk dibeli?

Sebelum memutuskan membeli, calon pembeli perlu memahami bahwa AJB dan sertifikat tanah memiliki fungsi hukum yang berbeda. AJB merupakan akta autentik yang dibuat oleh Pejabat Pembuat Akta Tanah (PPAT) sebagai bukti telah terjadinya transaksi jual beli tanah. Sementara itu, sertifikat merupakan tanda bukti hak atas tanah yang telah didaftarkan secara resmi.

Dengan demikian, keberadaan AJB saja belum cukup untuk memastikan bahwa seluruh aspek legalitas rumah sudah aman.

Risiko pertama yang perlu diperhatikan adalah kemungkinan munculnya sengketa kepemilikan tanah.',
  'Hukum',
  'hukum',
  '[{"name":"Hukum","slug":"hukum"}]'::jsonb,
  array['hukum']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640400-25.jpg',
  '["/uploads/local/trending/trending-1796231640400-25.jpg"]'::jsonb,
  true,
  false,
  '2026-11-15T02:27:25.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '06640681-7304-45d7-bed9-5db172e63c99',
  '7 cara mengecek sertifikat rumah asli atau palsu sebelum membeli',
  '7-cara-mengecek-sertifikat-rumah-asli-atau-palsu-sebelum-membeli-uhdar3',
  'Membeli rumah bukan hanya soal menyiapkan dana dan memilih lokasi yang strategis. Calon pembeli juga perlu memastikan ......',
  'Jakarta (ANTARA) - Membeli rumah bukan hanya soal menyiapkan dana dan memilih lokasi yang strategis. Calon pembeli juga perlu memastikan keaslian dokumen kepemilikan tanah dan bangunan agar tidak terjebak dalam transaksi properti bermasalah. Salah satu dokumen penting yang harus diperiksa adalah sertifikat tanah atau rumah.

Sertifikat tanah menjadi bukti hak atas tanah yang diakui secara hukum. Namun, dalam transaksi jual beli properti, pembeli tidak cukup hanya melihat dokumen fisik yang diberikan penjual. Keaslian sertifikat, kesesuaian identitas pemilik, luas tanah, hingga status hukumnya perlu diperiksa untuk menghindari risiko pemalsuan maupun sengketa kepemilikan.

Lantas, bagaimana cara mengetahui sertifikat rumah asli atau palsu? Ada beberapa langkah yang dapat dilakukan calon pembeli, mulai dari memeriksa dokumen fisik hingga melakukan pengecekan langsung melalui Kantor Pertanahan.

Langkah pertama adalah memeriksa dokumen fisik sertifikat tanah yang diberikan penjual. Perhatikan sejumlah informasi penting, seperti nomor sertifikat, nama pemegang hak, lokasi tanah, luas bidang, nomor surat ukur, serta tanggal penerbitan.

Pastikan seluruh informasi tersebut tercantum dengan jelas dan tidak menunjukkan tanda-tanda perubahan yang mencurigakan. Perhatikan pula kondisi dokumen, termasuk tulisan, cap, tanda tangan, dan bagian lain yang berkaitan dengan identitas penerbit.

Namun, pemeriksaan fisik saja tidak cukup untuk memastikan keaslian sertifikat. Dokumen palsu dapat dibuat menyerupai dokumen resmi sehingga tetap membutuhkan pemeriksaan melalui sistem pertanahan.',
  'Hukum',
  'hukum',
  '[{"name":"Hukum","slug":"hukum"}]'::jsonb,
  array['hukum']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640501-26.jpg',
  '["/uploads/local/trending/trending-1796231640501-26.jpg"]'::jsonb,
  true,
  false,
  '2026-11-15T02:08:32.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  '4a722dc4-c076-4c62-81ef-049eae3de0e4',
  'Beli rumah? Kenali perbedaan AJB, SHGB, dan SHM',
  'beli-rumah-kenali-perbedaan-ajb-shgb-dan-shm-csrpzb',
  'Membeli rumah bukan sekadar mempertimbangkan lokasi, harga, dan kondisi bangunan. Calon pembeli juga perlu memahami ......',
  'Jakarta (ANTARA) - Membeli rumah bukan sekadar mempertimbangkan lokasi, harga, dan kondisi bangunan. Calon pembeli juga perlu memahami status hukum tanah yang menjadi tempat berdirinya rumah tersebut. Hal ini penting karena setiap dokumen pertanahan memiliki fungsi, kekuatan hukum, dan ketentuan kepemilikan yang berbeda.

Di Indonesia, beberapa istilah yang sering ditemukan dalam transaksi properti adalah Akta Jual Beli (AJB), Sertifikat Hak Guna Bangunan (SHGB), dan Sertifikat Hak Milik (SHM). Ketiganya kerap dianggap memiliki fungsi yang sama, padahal terdapat perbedaan mendasar.

Memahami perbedaan tersebut dapat membantu calon pembeli menghindari kesalahpahaman, terutama ketika hendak membeli rumah dari pengembang maupun pemilik perorangan.

Akta Jual Beli atau AJB merupakan dokumen autentik yang membuktikan telah berlangsungnya transaksi jual beli tanah atau bangunan antara penjual dan pembeli. Dokumen ini dibuat oleh Pejabat Pembuat Akta Tanah (PPAT) sesuai dengan ketentuan hukum yang berlaku.

Berbeda dengan sertifikat tanah, AJB bukan merupakan bukti kepemilikan tanah yang berdiri sendiri. Dokumen ini menjadi bukti perbuatan hukum jual beli sekaligus dasar untuk mengurus pendaftaran peralihan hak atas tanah di Kantor Pertanahan.

Artinya, seseorang yang telah melakukan pembayaran dan menerima AJB tetap perlu memastikan proses pendaftaran peralihan hak atau balik nama sertifikat diselesaikan.',
  'Hukum',
  'hukum',
  '[{"name":"Hukum","slug":"hukum"}]'::jsonb,
  array['hukum']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640574-27.jpg',
  '["/uploads/local/trending/trending-1796231640574-27.jpg"]'::jsonb,
  true,
  false,
  '2026-11-09T12:40:14.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'c15499db-2c1c-421b-8f0e-a84543fca2fe',
  'BSU Rp900 ribu belum cair meski rekening terdaftar? Ini 5 alasannya',
  'bsu-rp900-ribu-belum-cair-meski-rekening-terdaftar-ini-5-alasannya-jj834p',
  'Bantuan Subsidi Upah (BSU) sebesar Rp900 ribu masih menjadi perhatian pekerja pada November 2026. Sebagian masyarakat ......',
  'Jakarta (ANTARA) - Bantuan Subsidi Upah (BSU) sebesar Rp900 ribu masih menjadi perhatian pekerja pada November 2026. Sebagian masyarakat mengaku telah melakukan pengkinian data rekening, tetapi bantuan belum masuk ke rekening. Kondisi ini menimbulkan pertanyaan apakah rekening yang sudah terdaftar menjamin BSU akan segera dicairkan.

Namun, rekening terdaftar tidak otomatis berarti seseorang sudah ditetapkan sebagai penerima BSU atau dana telah dikirim. Ada sejumlah tahapan yang harus dilalui sebelum bantuan benar-benar masuk ke rekening pekerja, mulai dari pemeriksaan data, penetapan penerima, hingga proses penyaluran.

BSU 2026 diberikan sebesar Rp300 ribu per bulan selama tiga bulan, yakni periode Oktober hingga Desember 2026. Dengan demikian, pekerja yang memenuhi kriteria akan menerima bantuan sebesar Rp900 ribu yang dibayarkan sekaligus.

Meski penyaluran sebelumnya direncanakan berlangsung pada November hingga Desember 2026, hingga 23 November pemerintah belum menyalurkan bantuan tersebut. Prosesnya masih menunggu penyelesaian administrasi di Kementerian Keuangan.

Menteri Ketenagakerjaan Yassierli sebelumnya menyampaikan bahwa proses BSU masih berada dalam tahap administrasi di Kementerian Keuangan. Karena itu, pekerja belum menerima dana meskipun sudah menyiapkan atau memperbarui rekening untuk keperluan penyaluran.

Penyebab BSU Rp900 ribu tidak cair meski rekening terdaftar',
  'Pendidikan',
  'pendidikan',
  '[{"name":"Pendidikan","slug":"pendidikan"}]'::jsonb,
  array['pendidikan']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640644-28.jpg',
  '["/uploads/local/trending/trending-1796231640644-28.jpg"]'::jsonb,
  true,
  false,
  '2026-11-30T08:10:20.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'b7e8dfef-603a-4f3d-907b-5217f71905d3',
  'Bolehkah muslim bembaca tarot? Ini penjelasan hukumnya dalam Islam',
  'bolehkah-muslim-bembaca-tarot-ini-penjelasan-hukumnya-dalam-islam-294exi',
  'Pembacaan kartu tarot atau tarot reading kini semakin mudah ditemukan di media sosial. Praktik ini kerap digunakan ......',
  'Jakarta (ANTARA) - Pembacaan kartu tarot atau tarot reading kini semakin mudah ditemukan di media sosial. Praktik ini kerap digunakan untuk menjawab berbagai pertanyaan, mulai dari urusan asmara, karier, keuangan, hingga gambaran masa depan seseorang.

Sebagian orang menganggap tarot sekadar hiburan atau sarana mengenali diri sendiri. Namun, tidak sedikit pula yang menjadikan hasil pembacaan kartu sebagai petunjuk dalam mengambil keputusan hidup.

Lantas, bagaimana hukumnya percaya pada tarot menurut Islam?

Dalam ajaran Islam, keyakinan terhadap ramalan yang mengklaim dapat mengetahui masa depan perlu disikapi dengan serius. Sebab, perkara gaib merupakan sesuatu yang hanya diketahui Allah SWT.

Islam mengajarkan bahwa manusia tidak memiliki kemampuan untuk mengetahui seluruh perkara gaib, termasuk kejadian yang belum berlangsung.

Hal tersebut ditegaskan dalam Al-Qur''an surah An-Naml ayat 65 yang artinya, "Tidak ada siapa pun di langit dan di bumi yang mengetahui sesuatu yang gaib selain Allah."',
  'Pendidikan',
  'pendidikan',
  '[{"name":"Pendidikan","slug":"pendidikan"}]'::jsonb,
  array['pendidikan']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640714-29.jpg',
  '["/uploads/local/trending/trending-1796231640714-29.jpg"]'::jsonb,
  true,
  false,
  '2026-11-15T03:46:32.000Z'
) on conflict (slug) do nothing;

insert into public.twb01_articles (
  id, title, slug, excerpt, content, category, category_slug, categories, category_slugs,
  author, image_url, images, published, is_headline, created_at
) values (
  'd4222206-ff69-4ea1-8eec-40a67d259059',
  'Hukum menunda shalat karena pekerjaan, apakah diperbolehkan?',
  'hukum-menunda-shalat-karena-pekerjaan-apakah-diperbolehkan-ndco9x',
  'Pekerjaan yang menumpuk, rapat berkepanjangan, hingga tuntutan menyelesaikan tugas sebelum tenggat waktu terkadang ......',
  'Jakarta (ANTARA) - Pekerjaan yang menumpuk, rapat berkepanjangan, hingga tuntutan menyelesaikan tugas sebelum tenggat waktu terkadang membuat seseorang menunda shalat. Bahkan, tidak sedikit pekerja yang baru melaksanakan shalat setelah jam kerja selesai, meskipun waktu shalat tersebut sudah berakhir.

Kesibukan mencari nafkah memang menjadi bagian dari tanggung jawab sehari-hari. Namun, bagaimana hukumnya jika seseorang sengaja menunda shalat karena pekerjaan? Apakah hal tersebut diperbolehkan dalam Islam?

Pada dasarnya, shalat lima waktu merupakan kewajiban bagi setiap Muslim yang telah memenuhi syarat. Kewajiban tersebut tetap berlaku dalam kondisi bekerja, selama seseorang masih memiliki kemampuan untuk melaksanakannya.

Dalam Islam, hukum menunda shalat perlu dilihat berdasarkan waktu pelaksanaannya. Menunda shalat tidak selalu berarti melanggar ketentuan agama, sebab setiap shalat fardu memiliki rentang waktu yang telah ditentukan.

Allah SWT berfirman dalam Al Quran surah An-Nisa ayat 103:

فَاِذَا قَضَيْتُمُ الصَّلٰوةَ فَاذْكُرُوا اللّٰهَ قِيَامًا وَّقُعُوْدًا وَّعَلٰى جُنُوْبِكُمْ ۚ فَاِذَا اطْمَأْنَنْتُمْ فَاَقِيْمُوا الصَّلٰوةَ ۚ اِنَّ الصَّلٰوةَ كَانَتْ عَلَى الْمُؤْمِنِيْنَ كِتٰبًا مَّوْقُوْتًا ۝١٠٣',
  'Pendidikan',
  'pendidikan',
  '[{"name":"Pendidikan","slug":"pendidikan"}]'::jsonb,
  array['pendidikan']::text[],
  'Redaksi',
  '/uploads/local/trending/trending-1796231640786-30.jpg',
  '["/uploads/local/trending/trending-1796231640786-30.jpg"]'::jsonb,
  true,
  false,
  '2026-11-15T03:19:42.000Z'
) on conflict (slug) do nothing;

-- ============================================================================
-- Seed Admin User (Username: media / Email: admin@mediarakyatbersuara.my.id / Password: media)
-- ============================================================================
create extension if not exists pgcrypto;

do $$
declare
  v_user_id uuid;
begin
  select id into v_user_id from auth.users where email = 'admin@mediarakyatbersuara.my.id' limit 1;
  if v_user_id is null then
    v_user_id := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
      created_at, updated_at, confirmation_token, email_change, email_change_token_new, recovery_token
    ) values (
      '00000000-0000-0000-0000-000000000000',
      v_user_id,
      'authenticated',
      'authenticated',
      'admin@mediarakyatbersuara.my.id',
      crypt('media', gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"username":"media"}'::jsonb,
      now(),
      now(),
      '', '', '', ''
    );

    insert into auth.identities (
      id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
    ) values (
      gen_random_uuid(),
      v_user_id,
      jsonb_build_object('sub', v_user_id::text, 'email', 'admin@mediarakyatbersuara.my.id'),
      'email',
      v_user_id::text,
      now(),
      now(),
      now()
    );
  else
    update auth.users
    set encrypted_password = crypt('media', gen_salt('bf')),
        email_confirmed_at = coalesce(email_confirmed_at, now()),
        updated_at = now()
    where id = v_user_id;
  end if;
end $$;
