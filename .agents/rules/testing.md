---
trigger: always_on
description: TDD, sıfır regresyon, statik analiz ve gerçek sanal ECU doğrulama kuralları.
---

# Test, Hata Ayıklama ve Doğrulama Kuralları

1. **Test Güdümlü Geliştirme (RED → GREEN → REFACTOR):**
   - Her yeni protokol ayrıştırıcı, ISO-TP birleştirici, adaptör yetenek profili, BLE parçalayıcı, SQLite sorgusu, ODX/DoIP bileşeni ve UI durumu için önce başarısız test yazılır, sonra kod yazılır, sonra refaktör edilir.
2. **Sıfır Regresyon ve Zayıflatılmamış Assertion Yasası:**
   - Mevcut 73 test (`flutter test`) %100 geçmeye devam etmelidir; hiçbir mevcut test silinemez veya assertion'ları zayıflatılamaz.
3. **Statik Analiz & Güvenlik:**
   - Dart statik analizi için **`dart analyze`** çalıştırılır (`0 issue` zorunlu; proje yolundaki Türkçe `ı` karakteri nedeniyle `flutter analyze` LSP hatası bilinmektedir).
   - Üretim kodunda yasaklı UDS yazma/reset SID'leri ve `ATPP` EEPROM yazmaları `0` bulgu ile geçmelidir.
4. **Hata Ayıklama Disiplini:**
   - Tahmini yama yapılmaz; 4 fazlı kök neden analizi ve duruma bağlı bekleme (`condition-based-waiting`) uygulanır.
5. **Tamamlama Öncesi Kanıt (`verification-before-completion`):**
   - "Çalışıyor olmalı" ifadesi yasaktır. Birim testleri, JSONL replay fixture testleri, sanal ECU E2E testleri (`ELM327-emulator`, `obd-simulator` senaryoları, `python-can` `virtual` + `udsoncan` + `can-isotp`, sahte DoIP), `dart analyze` ve `flutter build apk --debug` gerçek `exit 0` çıktısıyla kanıtlanmadan görev kapatılmaz.
