# Google Play Store Yayın Paketi — X O X

Bu dosya, Google Play Console'da mağaza sayfanızı doldururken doğrudan kopyalayıp yapıştırabileceğiniz **Türkçe & İngilizce** metinleri, **Veri Güvenliği (Data Safety)** yanıtlarını ve **yayın kontrol listesini** içerir.

---

## 1. Mağaza Metinleri (Türkçe — `tr-TR`)

- **Uygulama Adı (≤30 karakter):**
  `X O X — Reklamsız` *(17 karakter)*

- **Kısa Açıklama (≤80 karakter):**
  `Reklamsız, akıcı XOX! Klasik & Sonsuz 3-Taş modu, akıllı AI ve oda kodlu online.` *(80 karakter)*

- **Tam Açıklama:**
```text
Reklamlardan, açılır pencerelerden ve karmaşadan uzak, saf XOX deneyimi.

X O X; modern neon-cam tasarımı, dokunsal ses efektleri, rahatlatıcı ambiyans müziği ve akıcı animasyonlarıyla klasik oyunu bambaşka bir seviyeye taşıyor.

ÖNE ÇIKAN ÖZELLİKLER
• %100 Reklamsız & Hesapsız: İndir ve saniyeler içinde oynamaya başla.
• Sonsuz XOX (3-Taş Kuralı): Beraberlik bitti! Tahtada en fazla 3 taşın kalabilir; 4. taşını koyduğunda en eski taşın silinir.
• Klasik 3x3 XOX: Bildiğin klasik mod, keskin görsellerle.
• Akıllı Yapay Zeka (Offline): Kolay, Orta ve İmkansız zorluk seviyeleri (Sonsuz modu da bilir!).
• Aynı Ekranda 2 Kişilik: İnternetsiz, arkadaşınla yan yana oyna.
• Oda Kodlu Online Mod: 5 haneli oda kodu oluştur, arkadaşına gönder ve anında eşleş. Canlı hızlı tepkiler ve karşılıklı rövanş onayıyla kesintisiz keyif.
• 3 Farklı Renk Teması: Siber Neon, Altın Obsidyen ve Zümrüt Lüks arasında tek dokunuşla geçiş yap.
• Türkçe & İngilizce Dil Desteği.

Hiçbir özellik kilitli değildir. Oyunu beğenirsen köşedeki küçük Kahve kutusundan dilediğin miktarda destek olabilirsin.
```

- **Sürüm Notları (`1.0.0`):**
```text
İlk sürüm yayında!
• Klasik & Sonsuz (3 Taş) XOX modları
• Offline (3 zorluklu AI + 2 Kişilik) ve Oda Kodlu Online oyun
• 3 canlı neon renk teması, prosedürel sesler ve ambiyans müziği
• Tamamen reklamsız deneyim
```

---

## 2. Store Listing (English — `en-US`)

- **App Name (≤30 chars):**
  `X O X — No Ads` *(14 chars)*

- **Short Description (≤80 chars):**
  `Ad-free neon Tic-Tac-Toe! Classic & Infinite 3-Piece modes, smart AI & online.` *(78 chars)*

- **Full Description:**
```text
Pure Tic-Tac-Toe — zero ads, zero pop-ups, zero clutter.

X O X elevates the timeless strategy game with luminous neon-glass visuals, tactile audio feedback, calming ambient soundscapes, and silky-smooth animations.

KEY FEATURES
• 100% Ad-Free & No Account Needed: Launch and play in seconds.
• Infinite Mode (3-Piece Rule): No more endless draws! Keep at most 3 pieces on the board — placing your 4th vanishes your oldest piece.
• Classic 3x3 Mode: The iconic game, crafted to perfection.
• Smart Offline AI: Easy, Medium, and Impossible levels (trained for both Classic & Infinite modes).
• Pass & Play (2 Players): Local multiplayer on one screen, completely offline.
• Online Room Codes: Create a 5-character room code, share with a friend, and jump straight in — complete with quick reactions and mutual rematch confirmation.
• 3 Live Color Themes: Switch seamlessly between Cyber Neon, Gold Obsidian, and Emerald Lux.
• Turkish & English Support.

Every single game feature is completely free. If you enjoy the game, you can optionally support the indie developer via the discreet Coffee button in the corner.
```

- **Release Notes (`1.0.0`):**
```text
Initial release!
• Classic & Infinite (3-Piece) XOX modes
• Offline (3 AI difficulties + 2-Player) and Room-Code Online multiplayer
• 3 dynamic neon color themes, procedural SFX, and ambient music
• 100% ad-free experience
```

---

## 3. Google Play Console — Veri Güvenliği (Data Safety) Formu

1. **"Uygulamanız gerekli kullanıcı veri türlerinden herhangi birini topluyor veya paylaşıyor mu?"**
   - Cevap: **Hayır (No)** *(Not: Kişisel veri toplanmıyor; Google Play Billing işlemleri Google tarafından yürütülür. İstersen satın alma geçmişi için yalnızca "Finansal bilgiler → Satın alma geçmişi → Toplanan (Google Play Billing)" işaretlenebilir, paylaşılan: Hayır.)*
2. **"Uygulamanız reklam içeriyor mu?"**
   - Cevap: **Hayır, uygulamam reklam içermiyor.**
3. **İçerik Derecelendirme (IARC):**
   - Kategori: **Oyun (Masa / Bulmaca)**
   - Şiddet / kumar / müstehcenlik / kullanıcılar arası serbest metin sohbeti: **Tümü Hayır** (Online modda sadece 4 sabit tepki simgesi vardır, serbest sohbet yoktur).
   - Sonuç: **PEGI 3 / Herkes (Everyone)**.

---

## 4. Yayın Öncesi Adım Adım Kontrol Listesi

1. **Gizlilik Politikasını Yayınla:**
   - `store/privacy_policy.html` dosyası (`catrangames@gmail.com` ile hazır) ücretsiz olarak **GitHub Pages**, **Cloudflare Pages** veya **Netlify Drop**'a yüklenip çıkan `https://...` linki Play Console → Gizlilik Politikası alanına yapıştırılır.
2. **Keystore Bağla:**
   - Paket adı `com.catrangames.xox` olarak `export_presets.cfg` ve `scripts/billing_manager.gd` dosyalarında eşitlendi.
   - Godot'da **Proje → Dışa Aktar → Android (Google Play AAB)** seçip kendi `release.keystore` dosyanı bağla.
3. **Google Play Billing Eklentisini Aktif Et:**
   - Godot 4 için **AndroidIAPP (Billing Library v7+)** eklentisini indirip `addons/` içine koy ve Android export şablonunda işaretle.
   - Play Console → **Para Kazanma** altında şu 5 ürünü birebir oluştur:
     - Tek seferlik ürünler (`inapp`): `coffee_tip_099` ($0.99), `coffee_tip_299` ($2.99), `coffee_tip_499` ($4.99), `coffee_tip_999` ($9.99)
     - Abonelik (`subs`): `coffee_sub_099_monthly` ($0.99 / ay)
4. **Görselleri Yükle:**
   - Uygulama ikonu: `store/app_icon_512.png` (`512 × 512`)
   - Özellik grafiği: `store/feature_graphic_1024x500.png` (`1024 × 500`)
   - Ekran görüntüleri: Godot'da oyunu F5 ile açıp ana menü, oyun tahtası (zafer anı), Sonsuz mod ve Kahve penceresinden 4 adet ekran görüntüsü al.
5. **`.aab` Çıktısını Al ve Test Et:**
   - Godot'dan `builds/xox-release.aab` çıktısını al.
   - Önce **Dahili Test (Internal Testing)** kanalına yükleyip kendi Android telefonunda ödeme, online oda kodu ve geri tuşunu doğrula.
   - Yeni bireysel geliştirici hesabın varsa **Kapalı Test (Closed Testing)** ile 12 testçi / 14 gün kuralını tamamlayıp **Üretim (Production)** yayınına gönder!
