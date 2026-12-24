import '../models/dtc_detail.dart';

/// Türkiye araç parkında en sık karşılaşılan Yakıt, Hava, Sensör, Ateşleme ve
/// LPG uyumlu karışım arıza kodlarının yerel Türkçe bilgi tabanı.
class TrDtcDictionaryFuelIgnition {
  static const Map<String, DtcKnowledgeEntry> entries = {
    'P0087': DtcKnowledgeEntry(
      code: 'P0087',
      titleTurkish: 'Yakıt Rayı / Sistem Basıncı Çok Düşük',
      plainSummaryTurkish:
          'Motor enjektör hattındaki yakıt basıncı ECU hedef değerinin altında kalıyor.',
      systemTurkish: 'Yakıt Besleme ve Yüksek Basınç Hattı',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Ani güç kesintisi veya stop riski vardır; düşük devirde güvenli noktaya çekin ve yetkili servise kontrol ettirin.',
      commonCausesTurkish: [
        'Tıkanmış mazot/benzin filtresi',
        'Depo içi alçak basınç pompası veya yüksek basınç pompası zayıflığı',
        'Yakıt basınç regülatörü (DRV/SCV) veya rail basınç sensörü arızası',
        'Enjektör geri dönüş miktarının aşırı artması',
      ],
      recommendedChecksTurkish: [
        'Yakıt filtresi değişim kilometresini kontrol edin ve hatta hava kaçağı arayın.',
        'Rölanti ve yük altındaki canlı yakıt rayı basıncını (bar) hedef değerle kıyaslayın.',
        'Enjektör geri dönüş testi yaptırın.',
      ],
      dieselContextNoteTurkish:
          'Common Rail dizel araçlarda kirli yakıt veya geciken mazot filtresi değişimi P0087 kodunun en yaygın sebebidir.',
    ),
    'P0088': DtcKnowledgeEntry(
      code: 'P0088',
      titleTurkish: 'Yakıt Rayı / Sistem Basıncı Çok Yüksek',
      plainSummaryTurkish:
          'Yakıt hattındaki basınç izin verilen güvenli üst sınırı aşıyor.',
      systemTurkish: 'Yakıt Besleme ve Yüksek Basınç Hattı',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Yüksek basınç hat elemanlarına zarar vermemek için aracı zorlamadan yetkili serviste kontrol ettirin.',
      commonCausesTurkish: [
        'Yakıt basınç regülatör valfinin (IMV/DRV) açık/kapalı konumda takılması',
        'Rail basınç sensörünün hatalı yüksek değer okuması',
        'Yakıt geri dönüş hattında tıkanıklık veya ezilme',
      ],
      recommendedChecksTurkish: [
        'Basınç regülatör soketini ve tesisat direncini ölçtürün.',
        'Kontak açık motor dururken rail sensörü sıfır değerini doğrulayın.',
      ],
    ),
    'P0089': DtcKnowledgeEntry(
      code: 'P0089',
      titleTurkish: 'Yakıt Basınç Regülatörü Performans Sorunu',
      plainSummaryTurkish:
          'Yakıt pompasının basıncını ayarlayan kontrol valfi hedeflenen tepkiyi veremiyor.',
      systemTurkish: 'Yakıt Besleme ve Basınç Kontrolü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Araç koruma moduna geçebilir; sakin kullanımla yetkili servise gidin.',
      commonCausesTurkish: [
        'Pompa üzerindeki basınç regülatör valfinde mekanik sıkışma',
        'Yakıt filtresinde kirlenme veya su birikmesi',
      ],
      recommendedChecksTurkish: [
        'Mazot/yakıt filtresini kontrol edin.',
        'Canlı sürüşte talep edilen ve gerçekleşen rail basıncını karşılaştırın.',
      ],
    ),
    'P0100': DtcKnowledgeEntry(
      code: 'P0100',
      titleTurkish: 'Hava Akış Sensörü (MAF) Devre Arızası',
      plainSummaryTurkish:
          'Motora giren hava miktarını ölçen MAF (akışmetre) sensörü sinyali ECUya ulaşmıyor.',
      systemTurkish: 'Hava Emiş ve Ölçüm Sistemi',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Çekiş düşüşü ve yakıt artışı oluşabilir; yetkili servise kadar sürülebilir.',
      commonCausesTurkish: [
        'MAF sensörü soketinde temassızlık veya kabloda kopukluk',
        'Kirlenmiş veya arızalanmış MAF sensörü teli',
      ],
      recommendedChecksTurkish: [
        'Hava filtre kutusu çıkışı soketini ve 5V besleme tesisatını kontrol edin.',
        'Rölantide canlı MAF değerinin araç sınıfına göre 2–5 g/s civarında olup olmadığına bakın.',
      ],
    ),
    'P0101': DtcKnowledgeEntry(
      code: 'P0101',
      titleTurkish: 'Hava Akış Sensörü (MAF) Aralık / Performans Hatası',
      plainSummaryTurkish:
          'MAF sensörünün ölçtüğü hava debisi, motor devri ve gaz kelebeği konumuna uymuyor.',
      systemTurkish: 'Hava Emiş ve Ölçüm Sistemi',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Yolda kalınacak acil bir arıza değildir; yakıt tüketimi artabileceğinden kontrol planlayın.',
      commonCausesTurkish: [
        'MAF sensörü sonrasında turbo/emme hortumunda yırtık veya kelepçe gevşemesi',
        'Yağ buharı ve toz nedeniyle kirlenmiş MAF sensörü',
        'EGR valfinin açık kalması veya tıkalı hava filtresi',
      ],
      recommendedChecksTurkish: [
        'Hava filtresi ile emme manifoldu arasındaki tüm plastik/kauçuk boruları kaçak açısından inceleyin.',
        'Hava filtresini kontrol edin ve uygun sensör spreyi ile MAF elemanını temizletin.',
      ],
      dieselContextNoteTurkish:
          'Turbo dizel motorlarda intercooler hortumundaki ince bir yarık veya EGR açık kalması sıklıkla P0101 tetikler.',
    ),
    'P0102': DtcKnowledgeEntry(
      code: 'P0102',
      titleTurkish: 'Hava Akış Sensörü (MAF) Düşük Giriş Sinyali',
      plainSummaryTurkish:
          'MAF sensöründen beklenenden aşırı düşük voltaj/frekans okunuyor.',
      systemTurkish: 'Hava Emiş ve Ölçüm Sistemi',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Performans kısıtlanabilir; en kısa sürede servis kontrolü alın.',
      commonCausesTurkish: [
        'Sensör besleme sigortası atması veya şase temassızlığı',
        'Arızalı MAF sensörü',
      ],
      recommendedChecksTurkish: [
        'MAF soket pinlerindeki besleme voltajını ölçtürün.',
      ],
    ),
    'P0103': DtcKnowledgeEntry(
      code: 'P0103',
      titleTurkish: 'Hava Akış Sensörü (MAF) Yüksek Giriş Sinyali',
      plainSummaryTurkish:
          'MAF sensöründen normal sınırın üzerinde sinyal veya kısa devre algılandı.',
      systemTurkish: 'Hava Emiş ve Ölçüm Sistemi',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yetkili serviste soket ve sensör ölçümü yaptırın.',
      commonCausesTurkish: [
        'Sensör sinyal hattında artı kısa devresi',
        'İç devresi bozulmuş MAF sensörü',
      ],
      recommendedChecksTurkish: [
        'MAF soketini ve tesisat yalıtımını kontrol edin.',
      ],
    ),
    'P0105': DtcKnowledgeEntry(
      code: 'P0105',
      titleTurkish: 'Emme Manifoldu Basınç Sensörü (MAP) Devre Hatası',
      plainSummaryTurkish:
          'Emme manifoldundaki hava basıncını ölçen MAP sensörü elektriksel hata veriyor.',
      systemTurkish: 'Hava Emiş ve Basınç Ölçümü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Motor sarsıntılı çalışabilir; sakin sürüşle servise ulaşabilirsiniz.',
      commonCausesTurkish: [
        'MAP sensörü soketinde oksitlenme veya kablo kopması',
        'Sensör arızası',
      ],
      recommendedChecksTurkish: [
        'Kontak açık motor kapalıyken MAP basıncının ~100 kPa atmosfer basıncına eşit olup olmadığını kontrol edin.',
      ],
    ),
    'P0106': DtcKnowledgeEntry(
      code: 'P0106',
      titleTurkish: 'MAP / Barometrik Basınç Aralık Performans Sorunu',
      plainSummaryTurkish:
          'MAP sensörü okuması ile gaz kelebeği veya devir yükü birbirini tutmuyor.',
      systemTurkish: 'Hava Emiş ve Basınç Ölçümü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Rölanti dalgalanması yapabilir; en kısa sürede kontrol ettirin.',
      commonCausesTurkish: [
        'Kurum/yağ ile tıkanmış MAP sensörü ağzı',
        'Emme manifoldu vakum kaçağı veya LPG nozul/hortum sızıntısı',
      ],
      recommendedChecksTurkish: [
        'MAP sensörünü söküp ucundaki yağ/kurum birikimini kontrol edin.',
        'Emme hattında vakum kaçağı arayın.',
      ],
      lpgContextNoteTurkish:
          'LPG dönüşümlü araçlarda manifold deliklerinden veya LPG MAP hortumundan vakum kaçması bu kodu oluşturabilir.',
    ),
    'P0107': DtcKnowledgeEntry(
      code: 'P0107',
      titleTurkish: 'MAP Sensörü Düşük Voltaj / Kısa Devre',
      plainSummaryTurkish: 'MAP sensörü sinyal voltajı alt eşik değerinin altında.',
      systemTurkish: 'Hava Emiş ve Basınç Ölçümü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yetkili serviste sensör ve tesisat kontrolü yaptırın.',
      commonCausesTurkish: ['Şaseye kısa devre', 'Arızalı MAP sensörü'],
      recommendedChecksTurkish: ['5V referans hattını ölçtürün.'],
    ),
    'P0108': DtcKnowledgeEntry(
      code: 'P0108',
      titleTurkish: 'MAP Sensörü Yüksek Voltaj / Basınç',
      plainSummaryTurkish: 'MAP sensörü sinyali üst sınırın üzerinde okunuyor.',
      systemTurkish: 'Hava Emiş ve Basınç Ölçümü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yüksek yakıt sarfiyatı ve duman yapabilir; kontrol ettirin.',
      commonCausesTurkish: ['Turbo aşırı basınç veya sensör kısa devresi'],
      recommendedChecksTurkish: ['MAP soketi ve basınç okumasını doğrulayın.'],
    ),
    'P0110': DtcKnowledgeEntry(
      code: 'P0110',
      titleTurkish: 'Emme Havası Sıcaklık Sensörü (IAT) Devre Hatası',
      plainSummaryTurkish: 'Motora giren havanın sıcaklığını ölçen sensör devresinde arıza var.',
      systemTurkish: 'Hava Emiş ve Sıcaklık Ölçümü',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish: 'ECU varsayılan sıcaklık kullanır; servis planlayabilirsiniz.',
      commonCausesTurkish: ['Soket temassızlığı', 'Bozuk IAT/MAF entegre sensörü'],
      recommendedChecksTurkish: ['Sabah soğuk motorda emme sıcaklığının dış hava sıcaklığına yakın olduğunu doğrulayın.'],
    ),
    'P0113': DtcKnowledgeEntry(
      code: 'P0113',
      titleTurkish: 'Emme Havası Sıcaklık Sensörü (IAT) Yüksek Giriş (-40 °C)',
      plainSummaryTurkish:
          'IAT sensör hattında açık devre var; ECU emme havasını -40 °C gibi algılıyor.',
      systemTurkish: 'Hava Emiş ve Sıcaklık Ölçümü',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Soket çıkmış veya kablo kopmuş olabilir; kontrol ettirin.',
      commonCausesTurkish: ['Unutulmuş sensör fişi', 'Kopuk kablo'],
      recommendedChecksTurkish: ['Hava filtresi sonrası sensör soketinin tam oturduğundan emin olun.'],
    ),
    'P0115': DtcKnowledgeEntry(
      code: 'P0115',
      titleTurkish: 'Motor Soğutma Suyu Sıcaklık Sensörü (ECT) Arızası',
      plainSummaryTurkish:
          'Motor hararet müşüründen gelen sinyal ECU tarafından geçersiz sayılıyor.',
      systemTurkish: 'Motor Soğutma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Hararet göstergesi yanlış gösterebilir ve fan geç açabilir; yetkili serviste hemen kontrol ettirin.',
      commonCausesTurkish: [
        'Soğutma suyu sıcaklık sensörü (müşür) arızası',
        'Sensör soketinde antifriz/su oksitlenmesi',
      ],
      recommendedChecksTurkish: [
        'Canlı sensör ekranından su sıcaklığı (-40 °C veya +140 °C donmuş mu) kontrol edin.',
        'Müşür soketini ve tesisatını inceleyin.',
      ],
    ),
    'P0116': DtcKnowledgeEntry(
      code: 'P0116',
      titleTurkish: 'Motor Suyu Sıcaklık Sensörü Aralık / Performans Hatası',
      plainSummaryTurkish:
          'Motor suyu ısınma eğrisi beklenen termostat ve zaman profiliyle uyuşmuyor.',
      systemTurkish: 'Motor Soğutma Sistemi',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Harareti canlı sensörden takip ederek servise gidin.',
      commonCausesTurkish: ['Açık kalmış termostat', 'Hatalı okuyan hararet müşürü'],
      recommendedChecksTurkish: ['Sürüşte motor suyunun 85–95 °C aralığında sabitlenip sabitlenmediğini izleyin.'],
    ),
    'P0117': DtcKnowledgeEntry(
      code: 'P0117',
      titleTurkish: 'Motor Suyu Sıcaklık Sensörü Düşük Voltaj (Yüksek Isı)',
      plainSummaryTurkish: 'Hararet müşürü sinyali kısa devre nedeniyle aşırı düşük voltajda.',
      systemTurkish: 'Motor Soğutma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Gerçek hararet riskini dışlamak için soğutma suyunu kontrol edip servise başvurun.',
      commonCausesTurkish: ['Müşür içi kısa devre', 'Şaseye değen sensör kablosu'],
      recommendedChecksTurkish: ['Soğutma sıvısı seviyesini (motor soğukken) kontrol edin.'],
    ),
    'P0118': DtcKnowledgeEntry(
      code: 'P0118',
      titleTurkish: 'Motor Suyu Sıcaklık Sensörü Yüksek Voltaj (Açık Devre)',
      plainSummaryTurkish:
          'Hararet müşürü kablosu kopuk veya fişi çıkık olduğundan ECU -40 °C okuyor.',
      systemTurkish: 'Motor Soğutma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Radyatör fanı sürekli tam devir çalışabilir veya hararet takip edilemez; kontrol ettirin.',
      commonCausesTurkish: ['Çıkmış müşür soketi', 'Kopuk kablo veya arızalı müşür'],
      recommendedChecksTurkish: ['Termostat gövdesi üzerindeki müşür soketini kontrol edin.'],
    ),
    'P0120': DtcKnowledgeEntry(
      code: 'P0120',
      titleTurkish: 'Gaz Kelebeği / Pedal Konum Sensörü (TPS) A Devre Hatası',
      plainSummaryTurkish: 'Gaz kelebeği konum sensöründen ECUya düzenli sinyal gitmiyor.',
      systemTurkish: 'Gaz Kelebeği ve Elektronik Gaz Kontrolü',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Araç gaz yemeyebilir veya devir sabitleyebilir; yetkili servise çekici veya kontrollü şekilde ulaştırın.',
      commonCausesTurkish: ['Gaz kelebeği potansiyometresi aşınması', 'Soket temassızlığı'],
      recommendedChecksTurkish: ['Kontak açık motor kapalıyken gaz pedalına basınca % açıklık değişimini izleyin.'],
    ),
    'P0121': DtcKnowledgeEntry(
      code: 'P0121',
      titleTurkish: 'Gaz Kelebeği Konum Sensörü Performans Uyumsuzluğu',
      plainSummaryTurkish: 'Gaz kelebeği açıklık yüzdesi motor yükü ve MAF verisiyle uyuşmuyor.',
      systemTurkish: 'Gaz Kelebeği ve Elektronik Gaz Kontrolü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Rölanti bozukluğu yapabilir; en kısa sürede adaptasyon/temizlik yaptırın.',
      commonCausesTurkish: ['Kurum bağlamış gaz kelebeği', 'Adaptasyon bozulması'],
      recommendedChecksTurkish: ['Gaz kelebeği temizliği ve ECU adaptasyonu kontrolü yaptırın.'],
    ),
    'P0128': DtcKnowledgeEntry(
      code: 'P0128',
      titleTurkish: 'Motor Soğutma Suyu Termostat Altı Düşük Sıcaklık',
      plainSummaryTurkish:
          'Motor çalışma süresi içinde ideal ısınma sıcaklığına (termostat eşiğine) ulaşamıyor.',
      systemTurkish: 'Motor Soğutma Sistemi',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Acil durma gerektirmez ancak yakıt tüketimi ve motor aşınması artar; servis randevusu alın.',
      commonCausesTurkish: [
        'Açık konumda takılı kalmış termostat',
        'Düşük gösteren soğutma suyu sıcaklık sensörü',
      ],
      recommendedChecksTurkish: [
        'Şehir içi ve uzun yolda motor suyu sıcaklığının 75 °C altında kalıp kalmadığını kontrol edin.',
      ],
    ),
    'P0130': DtcKnowledgeEntry(
      code: 'P0130',
      titleTurkish: 'Oksijen (Lambda) Sensörü 1. Banka 1. Sensör Devre Hatası',
      plainSummaryTurkish:
          'Katalizör önündeki birinci oksijen sensörü hava-yakıt karışımını okuyamıyor.',
      systemTurkish: 'Oksijen (Lambda) ve Karışım Kontrolü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yakıt tüketimi artabilir; kısa sürede serviste kontrol ettirin.',
      commonCausesTurkish: [
        'Ömrünü doldurmuş ön lambda sensörü',
        'Egzoz manifoldunda sensör öncesi hava/egzoz kaçağı',
        'Sensör kablosunun egzoza değip erimesi',
      ],
      recommendedChecksTurkish: [
        'Canlı veride O2 Banka 1 Sensör 1 voltajının 0.1V – 0.9V arası dalgalanıp dalgalanmadığına bakın.',
      ],
      lpgContextNoteTurkish:
          'LPG sisteminde ayarsız zengin/fakir karışım uzun vadede ön lambda sensörünü zehirleyebilir veya tepkisini yavaşlatabilir.',
    ),
    'P0133': DtcKnowledgeEntry(
      code: 'P0133',
      titleTurkish: 'Oksijen Sensörü (B1S1) Yavaş Tepki Vermesi',
      plainSummaryTurkish:
          'Ön lambda sensörü fakir-zengin geçişlerine olması gerekenden yavaş tepki veriyor.',
      systemTurkish: 'Oksijen (Lambda) ve Karışım Kontrolü',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yola devam edilebilir; muayene ve yakıt tasarrufu için değişim planlayın.',
      commonCausesTurkish: ['Yaşlanmış O2 sensörü', 'Egzoz kaçağı veya yakıt katkısı kirlenmesi'],
      recommendedChecksTurkish: ['Sensör değişim geçmişini ve egzoz bağlantılarını kontrol edin.'],
    ),
    'P0134': DtcKnowledgeEntry(
      code: 'P0134',
      titleTurkish: 'Oksijen Sensörü (B1S1) Hiç Aktivite Algılanmadı',
      plainSummaryTurkish:
          'Ön oksijen sensöründen gelen sinyal sabit kalıyor, hiç değişim okunmuyor.',
      systemTurkish: 'Oksijen (Lambda) ve Karışım Kontrolü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Motor kapalı döngü karışım ayarı yapamaz; serviste baktırın.',
      commonCausesTurkish: ['Kopuk sinyal kablosu', 'Arızalı ısıtıcı veya lambda elemanı'],
      recommendedChecksTurkish: ['Sensör soketini ve canlı voltaj tepkisini inceleyin.'],
    ),
    'P0135': DtcKnowledgeEntry(
      code: 'P0135',
      titleTurkish: 'Oksijen Sensörü Isıtıcı Devresi Arızası (B1S1)',
      plainSummaryTurkish:
          'Soğuk çalıştırmada ön lambda sensörünü hızlı ısıtan rezistans devresi çalışmıyor.',
      systemTurkish: 'Oksijen (Lambda) ve Karışım Kontrolü',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Güvenli şekilde yetkili servise kadar sürülebilir; ilk birkaç dakika yakıt tüketimi biraz artabilir.',
      commonCausesTurkish: [
        'Sensör içindeki ısıtıcı rezistans telinin yanması',
        'Sensör ısıtıcı sigortasının atması veya sokette oksitlenme',
      ],
      recommendedChecksTurkish: [
        'O2 sensörü soketindeki ısıtıcı uçlarında multimetre ile direnç (genelde 4–12 Ohm) kontrolü yaptırın.',
        'Motor bölmesi sigorta kutusundaki O2 ısıtıcı sigortasını kontrol edin.',
      ],
      lpgContextNoteTurkish:
          'Eski nesil benzinli/LPGli araçlarda egzoz yoğuşma suyu veya yaşlanma sebebiyle en sık görülen zararsız sensör arızalarındandır.',
    ),
    'P0136': DtcKnowledgeEntry(
      code: 'P0136',
      titleTurkish: 'Arka Oksijen Sensörü (B1S2) Devre Arızası',
      plainSummaryTurkish:
          'Katalitik konvertör sonrasındaki arka oksijen sensörü sinyal hatası veriyor.',
      systemTurkish: 'Oksijen (Lambda) ve Emisyon İzleme',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Performansı genellikle etkilemez; uygun zamanda kontrol ettirin.',
      commonCausesTurkish: ['Arka O2 sensörü kablosu alt darbesi', 'Arızalı arka sensör'],
      recommendedChecksTurkish: ['Araç altı egzoz sensör kablosunu fiziki hasar açısından inceleyin.'],
    ),
    'P0141': DtcKnowledgeEntry(
      code: 'P0141',
      titleTurkish: 'Arka Oksijen Sensörü Isıtıcı Devresi Arızası (B1S2)',
      plainSummaryTurkish:
          'Katalizör sonrası ikinci lambda sensörünün ısıtıcı devresi açık/kısa devre.',
      systemTurkish: 'Oksijen (Lambda) ve Emisyon İzleme',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Acil arıza değildir; emisyon muayenesi öncesi giderilmesi gerekir.',
      commonCausesTurkish: ['Yanmış sensör ısıtıcısı', 'Alt şasi soketinde su/tuz korozyonu'],
      recommendedChecksTurkish: ['Arka lambda sensörü soketini ve ısıtıcı direncini kontrol ettirin.'],
    ),
    'P0170': DtcKnowledgeEntry(
      code: 'P0170',
      titleTurkish: 'Yakıt Düzeltmesi (Fuel Trim) Arızası — Banka 1',
      plainSummaryTurkish:
          'ECU uzun süreli yakıt karışım düzeltme sınırlarının dışına çıktığını saptadı.',
      systemTurkish: 'Hava-Yakıt Karışımı ve LPG Kalibrasyonu',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'LPG kalibrasyonu veya hava/vakum kaçağı kontrolü yaptırın.',
      commonCausesTurkish: [
        'Bozulmuş LPG harita/kalibrasyon ayarı',
        'Vakum veya emme kaçağı',
        'MAF / O2 sensörü hatalı okuması',
      ],
      recommendedChecksTurkish: [
        'STFT ve LTFT değerlerini hem benzinde hem LPGde ayrı ayrı karşılaştırın.',
      ],
      lpgContextNoteTurkish:
          'LPG sistemli araçlarda en sık kalibrasyon kayması kaynaklı görülür; aracı 2 gün sadece benzinde kullanıp LTFT sıfırlanıyor mu test edin.',
    ),
    'P0171': DtcKnowledgeEntry(
      code: 'P0171',
      titleTurkish: 'Sistem Çok Fakir (Banka 1) — Fazla Hava veya Az Yakıt',
      plainSummaryTurkish:
          'Silindirlere giren havaya oranla yakıt yetersiz kalıyor; ECU yakıtı %20+ artırmaya çalışıyor.',
      systemTurkish: 'Hava-Yakıt Karışımı ve LPG Kalibrasyonu',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Uzun süre fakir karışımda sürmek sübap/katalizör ısı riski doğurur; yüksek devir yapmadan servise/LPG ustasına gidin.',
      commonCausesTurkish: [
        'Hatalı LPG regülatör basıncı veya fakir kalmış LPG kalibrasyon ayarı',
        'Emme manifoldu, PCV valfi veya vakum hortumlarında hava kaçağı',
        'Kirli/zayıf MAF sensörü veya yakıt pompası basınç düşüklüğü',
        'Tıkanmaya başlayan benzin veya LPG enjektörleri',
      ],
      recommendedChecksTurkish: [
        'Canlı STFT + LTFT toplamını kontrol edin (normal araçta ±%10, LPGli araçta ±%12 içinde olmalı).',
        'LPGli araçta sorun sadece LPGde mi yoksa benzinde de mi oluşuyor ayırt etmek için sadece benzinde 30 km sürüş yapın.',
        'Hava emiş hortumlarını ve kelepçeleri kontrol ettirin.',
      ],
      lpgContextNoteTurkish:
          'Türkiyedeki LPG dönüşümlü araçlarda #1 numaralı arıza kodudur! Benzinde yakıt düzeltmeleri normalse motor parçası değiştirmeden önce mutlaka LPG basınç ve yol ayarı yaptırın.',
    ),
    'P0172': DtcKnowledgeEntry(
      code: 'P0172',
      titleTurkish: 'Sistem Çok Zengin (Banka 1) — Aşırı Yakıt veya Az Hava',
      plainSummaryTurkish:
          'Motor yanma odasına gereğinden fazla yakıt giriyor; ECU enjeksiyonu kısmaya çalışıyor.',
      systemTurkish: 'Hava-Yakıt Karışımı ve LPG Kalibrasyonu',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yakıt sarfiyatı artar ve katalizör aşırı ısınabilir; yakın sürede baktırın.',
      commonCausesTurkish: [
        'LPG enjektörünün kaçırması veya regülatör vakum diyaframı yırtığı (LPG + Benzin karışması)',
        'Aşırı tıkalı hava filtresi',
        'Sızdıran (işeyen) benzin enjektörü veya yüksek yakıt basıncı',
        'Takılı kalmış EVAP kanister valfi',
      ],
      recommendedChecksTurkish: [
        'Hava filtresini kontrol edin.',
        'LPGli araçta sabah geç çalışma ve egzozda çiğ yakıt kokusu varsa LPG regülatör vakum hortumunu ve enjektör sızdırmazlığını test ettirin.',
        'LTFT değerinin -%15 altına inip inmediğine bakın.',
      ],
      lpgContextNoteTurkish:
          'LPG regülatörü diyaframı delindiğinde vakum hortumundan manifolda ekstra gaz sızar ve benzinde çalışırken bile P0172 zengin karışım hatası verir!',
    ),
    'P0174': DtcKnowledgeEntry(
      code: 'P0174',
      titleTurkish: 'Sistem Çok Fakir (Banka 2)',
      plainSummaryTurkish: 'V6/V8 motorların ikinci silindir bankasında yakıt karışımı çok fakir.',
      systemTurkish: 'Hava-Yakıt Karışımı',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'Yüksek devirden kaçınarak vakum/LPG ayarı yaptırın.',
      commonCausesTurkish: ['Emme vakum kaçağı', 'LPG enjektör ayarsızlığı'],
      recommendedChecksTurkish: ['Banka 1 ve Banka 2 LTFT değerlerini karşılaştırın.'],
    ),
    'P0175': DtcKnowledgeEntry(
      code: 'P0175',
      titleTurkish: 'Sistem Çok Zengin (Banka 2)',
      plainSummaryTurkish: 'V6/V8 motorların ikinci silindir bankasında yakıt fazla geliyor.',
      systemTurkish: 'Hava-Yakıt Karışımı',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'En kısa sürede enjektör ve sensör kontrolü yaptırın.',
      commonCausesTurkish: ['Enjektör sızıntısı', 'Zengin LPG ayarı'],
      recommendedChecksTurkish: ['Hava filtresi ve yakıt düzeltmelerini kontrol edin.'],
    ),
    'P0190': DtcKnowledgeEntry(
      code: 'P0190',
      titleTurkish: 'Yakıt Rayı (Rail) Basınç Sensörü Devre Arızası',
      plainSummaryTurkish: 'Yüksek basınç yakıt hattındaki rail sensöründe elektriksel kopukluk veya kısa devre.',
      systemTurkish: 'Yakıt Besleme ve Yüksek Basınç Hattı',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Motor çalışmayabilir veya stop edebilir; yetkili servise kontrol ettirin.',
      commonCausesTurkish: ['Rail sensörü soket temassızlığı', 'Arızalı basınç sensörü'],
      recommendedChecksTurkish: ['Rail üzerindeki sensör fişini ve kablolarını inceleyin.'],
    ),
    'P0191': DtcKnowledgeEntry(
      code: 'P0191',
      titleTurkish: 'Yakıt Rayı Basınç Sensörü Aralık / Performans',
      plainSummaryTurkish: 'Rail sensörü değerleri rölanti ve gaz yükü arasında mantıksız sıçrama yapıyor.',
      systemTurkish: 'Yakıt Besleme ve Yüksek Basınç Hattı',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Çalışma düzensizliği ve stop riski nedeniyle yetkili servise başvurun.',
      commonCausesTurkish: ['Basınç regülatörü arızası', 'Mazot filtresi tıkanıklığı', 'Rail sensörü sapması'],
      recommendedChecksTurkish: ['Canlı sensörden rail basıncı (bar) dalgalanmasını inceleyin.'],
    ),
    'P0200': DtcKnowledgeEntry(
      code: 'P0200',
      titleTurkish: 'Enjektör Kontrol Devresi Arızası',
      plainSummaryTurkish: 'Bir veya daha fazla yakıt enjektörünün elektriksel sürücü hattında kopukluk/kısa devre.',
      systemTurkish: 'Yakıt Enjeksiyon Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Silindir teklemesi ve katalizör/DPF hasarı riski nedeniyle aracı zorlamayın.',
      commonCausesTurkish: ['Enjektör soket arızası', 'LPG ECU enjektör kesme kablolarında soğuk lehim/temassızlık', 'Bozuk enjektör bobini'],
      recommendedChecksTurkish: ['Tüm enjektör soketlerini ve varsa LPG enjektör simülatör tesisatını kontrol edin.'],
      lpgContextNoteTurkish:
          'LPG dönüşümünde aracın orijinal enjektör tesisatına seri bağlanan kesici kablolardaki oksitlenme bu hatayı sıkça yapar!',
    ),
    'P0201': DtcKnowledgeEntry(
      code: 'P0201',
      titleTurkish: '1. Silindir Enjektör Devresi Arızası',
      plainSummaryTurkish: '1. silindire ait enjektör bobini veya tesisatı açık/kısa devre gösteriyor.',
      systemTurkish: 'Yakıt Enjeksiyon Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Motor tekleyerek sarsıntılı çalışır; sürüşe devam etmeyip servise başvurun.',
      commonCausesTurkish: ['1. silindir enjektör arızası', 'Soket/kablo hasarı veya LPG kesici kablo temassızlığı'],
      recommendedChecksTurkish: ['1. silindir enjektör direncini (Ohm) ölçtürün.'],
    ),
    'P0202': DtcKnowledgeEntry(
      code: 'P0202',
      titleTurkish: '2. Silindir Enjektör Devresi Arızası',
      plainSummaryTurkish: '2. silindire ait enjektör bobini veya tesisatında elektrik hatası var.',
      systemTurkish: 'Yakıt Enjeksiyon Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Silindir devre dışı kalır; servise kadar zorlamadan ulaştırın.',
      commonCausesTurkish: ['2. silindir enjektör bobini', 'Tesisat / LPG kesici kablosu'],
      recommendedChecksTurkish: ['2. silindir enjektör soketi ve bobin direncini ölçtürün.'],
    ),
    'P0203': DtcKnowledgeEntry(
      code: 'P0203',
      titleTurkish: '3. Silindir Enjektör Devresi Arızası',
      plainSummaryTurkish: '3. silindire ait enjektör bobini veya tesisatında elektrik hatası var.',
      systemTurkish: 'Yakıt Enjeksiyon Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Motor sarsıntısı nedeniyle serviste kontrol gerekir.',
      commonCausesTurkish: ['3. silindir enjektör arızası', 'Soket temassızlığı'],
      recommendedChecksTurkish: ['3. silindir enjektör soketi ve kablo sürekliliğini kontrol edin.'],
    ),
    'P0204': DtcKnowledgeEntry(
      code: 'P0204',
      titleTurkish: '4. Silindir Enjektör Devresi Arızası',
      plainSummaryTurkish: '4. silindire ait enjektör bobini veya tesisatında elektrik hatası var.',
      systemTurkish: 'Yakıt Enjeksiyon Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Motor teklediği için zorlamadan servis kontrolü alın.',
      commonCausesTurkish: ['4. silindir enjektör arızası', 'Soket temassızlığı'],
      recommendedChecksTurkish: ['4. silindir enjektör bağlantısını kontrol edin.'],
    ),
    'P0234': DtcKnowledgeEntry(
      code: 'P0234',
      titleTurkish: 'Turbo Şarj Aşırı Basınç (Overboost) Durumu',
      plainSummaryTurkish:
          'Turbo basıncı ECU tarafından belirlenen güvenli üst sınırı aşıyor; araç koruma moduna geçebilir.',
      systemTurkish: 'Turbo ve Takviye Basınç Kontrolü',
      severity: DtcSeverity.critical,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Yüksek devir ve ani gaza basmadan kaçınarak yetkili servise gidin; aşırı basınç motor/turbo hasarı verebilir.',
      commonCausesTurkish: [
        'Değişken geometrili (VNT) turbo kanatçıklarının kurumdan sıkışması',
        'N75 turbo selenoid valfi veya vakum hortumu arızası',
        'Wastegate aktüatörünün takılı kalması',
      ],
      recommendedChecksTurkish: [
        'N75 valfi ve turbo aktüatörünün el/vakum pompasıyla rahat hareket ettiğini kontrol ettirin.',
        'Canlı sürüşte MAP (emme basıncı) tepe değerini izleyin.',
      ],
    ),
    'P0299': DtcKnowledgeEntry(
      code: 'P0299',
      titleTurkish: 'Turbo Şarj Düşük Basınç (Underboost)',
      plainSummaryTurkish:
          'Turbo istenen takviye basıncını üretemiyor; özellikle yokuşta ve sollamada çekiş zayıflar.',
      systemTurkish: 'Turbo ve Takviye Basınç Kontrolü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Acil durma gerekmez ama ani sollama performansınız düşer; yetkili servise kontrol ettirin.',
      commonCausesTurkish: [
        'İntercooler veya turbo basınç hortumunda yarık, çatlak ya da çıkmış kelepçe',
        'Turbo vakum elektrovalfi (N75) veya vakum hortumu kaçağı',
        'Aşınmış turbo palleri veya açık kalmış EGR / wastegate',
        'Tıkanmış DPF nedeniyle egzoz geri basıncının turboyu döndürememesi',
      ],
      recommendedChecksTurkish: [
        'İntercooler giriş-çıkış kalın hortumlarında yağ terlemesi/yağ kaçak izi (yırtık belirtisi) olup olmadığını gözle kontrol edin.',
        'Turbo vakum hortumlarında sertleşme veya çatlak arayın.',
        'Tıkalı DPF (P1400/P2002) eşlik ediyorsa önce egzoz karşı basıncını çözdürün.',
      ],
      dieselContextNoteTurkish:
          'Dizel araçlarda P1400/P0401 kodlarıyla birlikte geldiğinde çoğunlukla EGR/DPF kaynaklı hava akış direnci veya patlak intercooler hortumu söz konusudur.',
    ),
    'P0300': DtcKnowledgeEntry(
      code: 'P0300',
      titleTurkish: 'Rastgele / Çoklu Silindir Tekleme (Misfire) Algılandı',
      plainSummaryTurkish:
          'Birden fazla silindirde ateşleme veya yanma kesintisi yaşanıyor; motor titrer ve çekişten düşer.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Motor arıza lambası yanıp sönüyorsa yanmamış yakıt katalizörü eritebilir; hemen hız düşürün veya güvenli yerde durun.',
      commonCausesTurkish: [
        'Aşınmış bujiler veya zayıflamış ateşleme bobinleri',
        'LPG enjektöründe debi dengesizliği veya fakir/zengin kalibrasyon',
        'Düşük yakıt basıncı veya kirli benzin',
        'Subap yanması / kompresyon düşüklüğü veya emme vakum kaçağı',
      ],
      recommendedChecksTurkish: [
        'LPGli araçta sadece benzine alarak titremenin geçip geçmediğini test edin.',
        'Buji ve ateşleme bobini ömrünü kontrol edin.',
        'Sorun hem benzinde hem LPGde sürüyorsa silindir kompresyon testi yaptırın.',
      ],
      lpgContextNoteTurkish:
          'LPG yüksek ateşleme voltajı ister; normalde idare eden eski buji/bobin veya ayarsız LPG enjektörü P0300 ile kendini belli eder.',
    ),
    'P0301': DtcKnowledgeEntry(
      code: 'P0301',
      titleTurkish: '1. Silindirde Tekleme (Misfire) Algılandı',
      plainSummaryTurkish: '1 numaralı silindirde düzenli yanma gerçekleşmiyor.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Lamba yanıp sönüyorsa sürmeyin; katalizör hasarını önlemek için servis kontrolü alın.',
      commonCausesTurkish: ['1. silindir buji veya ateşleme bobini arızası', '1. silindir benzin/LPG enjektör arızası', 'Kompresyon kaçağı'],
      recommendedChecksTurkish: ['1. silindir bobinini 2. silindirle yer değiştirip hatanın P0302ye geçip geçmediğine baktırarak gereksiz masrafı önleyin.'],
      lpgContextNoteTurkish: 'LPGde tekleyip benzinde düzeliyorsa sorun LPG enjektörü veya gaz tesisatındadır.',
    ),
    'P0302': DtcKnowledgeEntry(
      code: 'P0302',
      titleTurkish: '2. Silindirde Tekleme (Misfire) Algılandı',
      plainSummaryTurkish: '2 numaralı silindirde ateşleme veya yakıt yanma kesintisi var.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Titreme yüksekse aracı zorlamadan yetkili servise ulaştırın.',
      commonCausesTurkish: ['2. silindir buji/bobin arızası', '2. silindir enjektörü', 'Silindir kompresyon düşüklüğü'],
      recommendedChecksTurkish: ['Buji ve bobin yer değiştirme testi ile kesin parça tespiti yaptırın.'],
      lpgContextNoteTurkish: 'Benzine aldığınızda düzeliyorsa LPG enjektör nozul/bobin kontrolü yaptırın.',
    ),
    'P0303': DtcKnowledgeEntry(
      code: 'P0303',
      titleTurkish: '3. Silindirde Tekleme (Misfire) Algılandı',
      plainSummaryTurkish: '3 numaralı silindirde düzenli yanma gerçekleşmiyor.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Motor lambası flaşör gibi yanıp sönüyorsa yakıtı/katalizörü korumak için stop edin.',
      commonCausesTurkish: ['3. silindir buji/bobin arızası', '3. silindir enjektörü', 'Supap/kompresyon sorunu'],
      recommendedChecksTurkish: ['3. silindir buji, bobin ve enjektör grubunu kontrol ettirin.'],
    ),
    'P0304': DtcKnowledgeEntry(
      code: 'P0304',
      titleTurkish: '4. Silindirde Tekleme (Misfire) Algılandı',
      plainSummaryTurkish: '4 numaralı silindirde ateşleme veya yanma kesintisi oluştu.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Sarsıntılı çalışmada aracı zorlamadan yetkili servise çekin.',
      commonCausesTurkish: ['4. silindir buji/bobin arızası', '4. silindir enjektör tıkanması', 'Kompresyon sorunu'],
      recommendedChecksTurkish: ['Bobin takas testi ve buji kontrolü yaptırın.'],
    ),
    'P0325': DtcKnowledgeEntry(
      code: 'P0325',
      titleTurkish: 'Vuruntu (Knock) Sensörü 1 Devre Arızası',
      plainSummaryTurkish: 'Motor bloğundaki vuruntu algılama sensöründen ECUya sinyal gelmiyor.',
      systemTurkish: 'Ateşleme ve Avans Kontrolü',
      severity: DtcSeverity.moderate,
      canDriveSafely: true,
      drivingAdviceTurkish: 'ECU koruması nedeniyle avansı kısar ve çekiş düşer; sert gaza basmadan servise gidin.',
      commonCausesTurkish: ['Arızalı vuruntu sensörü veya soket kablosu', 'Sensör sıkma torkunun bozulması'],
      recommendedChecksTurkish: ['Motor bloğu üzerindeki vuruntu sensörü kablosunu inceleyin.'],
    ),
    'P0335': DtcKnowledgeEntry(
      code: 'P0335',
      titleTurkish: 'Krank Mili Konum Sensörü (CKP) Devre Arızası',
      plainSummaryTurkish:
          'Motorun devrini ve pistonların tam yerini bildiren ana krank sensörü okuma yapamıyor.',
      systemTurkish: 'Zamanlama ve Devir Algılama',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Araç seyir halinde aniden stop edebilir veya marş alıp hiç çalışmayabilir; güvenli yerde durup çekici talep edin.',
      commonCausesTurkish: [
        'Bozulmuş krank pozisyon sensörü (ısındığında kesme sık görülür)',
        'Sensör ucu metal çapağı kirlenmesi veya volant dişlisi hasarı',
        'Kablo tesisatında sürtünme/kopukluk',
      ],
      recommendedChecksTurkish: [
        'Marş basarken canlı devir (RPM) ekranında 200–300 RPM görünüp görünmediğine bakın; 0 RPM kalıyorsa sensör sinyal vermiyordur.',
      ],
    ),
    'P0340': DtcKnowledgeEntry(
      code: 'P0340',
      titleTurkish: 'Eksantrik (Kam) Mili Konum Sensörü Arızası',
      plainSummaryTurkish:
          'Üst eksantrik milinin konumunu okuyan sensör arızalı veya krank sinyaliyle senkronu kaçık.',
      systemTurkish: 'Zamanlama ve Devir Algılama',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish:
          'Triger sentesi atlamış olma ihtimaline karşı motoru yüksek devirde zorlamadan servise baktırın.',
      commonCausesTurkish: [
        'Eksantrik konum sensörü arızası',
        'Triger kayışı/zinciri esnemesi veya sente kaçıklığı',
        'VVT yağ kontrol selenoidi arızası',
      ],
      recommendedChecksTurkish: [
        'Sensör soketi ve 5V/12V beslemesini kontrol ettirin.',
        'Motor soğukken zincir sesi veya geç çalışma varsa triger sentesini doğrulatın.',
      ],
    ),
    'P0351': DtcKnowledgeEntry(
      code: 'P0351',
      titleTurkish: 'Ateşleme Bobini A (1. Silindir) Birincil/İkincil Devre Hatası',
      plainSummaryTurkish: '1. silindir ateşleme bobinine giden tetik veya geri bildirim devresinde arıza var.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Tekleme nedeniyle sürüşe devam etmeyin.',
      commonCausesTurkish: ['Yanmış kalem/blok bobin', 'Bobin soketinde pin gevşemesi'],
      recommendedChecksTurkish: ['Bobin değişiminden önce soket tırnağını ve kablo demetini kontrol edin.'],
    ),
    'P0352': DtcKnowledgeEntry(
      code: 'P0352',
      titleTurkish: 'Ateşleme Bobini B (2. Silindir) Devre Hatası',
      plainSummaryTurkish: '2. silindir ateşleme bobini devresinde elektriksel hata saptandı.',
      systemTurkish: 'Ateşleme ve Yanma Sistemi',
      severity: DtcSeverity.critical,
      canDriveSafely: false,
      drivingAdviceTurkish: 'Tekleme sebebiyle kısa mesafe dışında kullanmayın.',
      commonCausesTurkish: ['2. bobin arızası', 'Soket temassızlığı'],
      recommendedChecksTurkish: ['Bobin besleme sigortasını ve soketini kontrol edin.'],
    ),
    'P0380': DtcKnowledgeEntry(
      code: 'P0380',
      titleTurkish: 'Kızdırma (Isıtma) Bujisi / Röle Devresi Arızası',
      plainSummaryTurkish:
          'Dizel motorun soğuk çalıştırma ısıtma bujilerinden biri veya kızdırma rölesi çalışmıyor.',
      systemTurkish: 'Dizel Ön Isıtma Sistemi',
      severity: DtcSeverity.advisory,
      canDriveSafely: true,
      drivingAdviceTurkish:
          'Yolda bırakmaz ve sürüş güvenliğini tehdit etmez; ancak soğuk havalarda zor çalışma ve bazı araçlarda DPF rejenerasyon engeli yapabilir.',
      commonCausesTurkish: [
        '1 veya daha fazla yanmış kızdırma bujisi',
        'Kızdırma bujisi zaman/kontrol rölesi arızası',
      ],
      recommendedChecksTurkish: [
        'Hangi kızdırma bujisinin açık devre olduğunu multimetre ile tek tek ölçtürün.',
      ],
      dieselContextNoteTurkish:
          'Birçok modern Euro 5/6 dizel araç kızdırma bujisi arızasında otomatik DPF temizliğini (rejenerasyonu) durdurabilir; kış öncesi giderilmesi önerilir.',
    ),
  };
}
