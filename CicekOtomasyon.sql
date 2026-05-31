-- =========================================================================
-- 1. VERİTABANI VE TABLOLARIN SIFIRDAN TEMİZ OLUŞTURULMASI (FİZİKSEL TASARIM)
-- =========================================================================
DROP DATABASE IF EXISTS melek_cicekcilik;
CREATE DATABASE melek_cicekcilik;
USE melek_cicekcilik;

-- Müşteriler Tablosu
CREATE TABLE cicek_musteriler (
    musteri_id VARCHAR(64) NOT NULL,
    musteri_ad VARCHAR(64) NOT NULL,
    musteri_soyad VARCHAR(64) NOT NULL,
    musteri_tel VARCHAR(25) NOT NULL,
    musteri_mail VARCHAR(250) NOT NULL,
    musteri_adres VARCHAR(250) NOT NULL,
    PRIMARY KEY (musteri_id)
);

-- Çiçekler/Aranjmanlar Tablosu
CREATE TABLE cicek_urunler (
    cicek_id VARCHAR(64) NOT NULL,
    cicek_adi VARCHAR(250) NOT NULL,
    kategori VARCHAR(250) NOT NULL,
    birim_fiyat FLOAT NOT NULL,
    stok_miktari INT NOT NULL,
    birimi VARCHAR(16) NOT NULL,
    detay VARCHAR(250) NOT NULL,
    PRIMARY KEY (cicek_id)
);

-- Siparişler Tablosu
CREATE TABLE cicek_siparisler (
    siparis_id VARCHAR(64) NOT NULL,
    musteri_id VARCHAR(64) NOT NULL,
    cicek_id VARCHAR(64) NOT NULL,
    siparis_tarihi DATETIME NOT NULL,
    toplam_fiyat FLOAT NOT NULL,
    PRIMARY KEY (siparis_id),
    FOREIGN KEY (musteri_id) REFERENCES cicek_musteriler(musteri_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (cicek_id) REFERENCES cicek_urunler(cicek_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Ödemeler Tablosu
CREATE TABLE cicek_odemeler (
    odeme_id VARCHAR(64) NOT NULL,
    musteri_id VARCHAR(64) NOT NULL,
    odeme_tarihi DATETIME NOT NULL,
    odeme_tutari FLOAT NOT NULL,
    odeme_turu VARCHAR(25) NOT NULL,
    aciklama VARCHAR(250) NOT NULL,
    PRIMARY KEY (odeme_id),
    FOREIGN KEY (musteri_id) REFERENCES cicek_musteriler(musteri_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- =========================================================================
-- 2. KULLANICI TANIMLI FONKSİYONLAR (USER DEFINED FUNCTIONS)
-- =========================================================================
DELIMITER $$

-- Fonksiyon 1: Girilen net fiyata %20 KDV ekler
CREATE FUNCTION fn_CicekKdvHesapla(fiyat FLOAT) 
RETURNS FLOAT
DETERMINISTIC
BEGIN
    RETURN fiyat * 1.20;
END $$

-- Fonksiyon 2: Müşterinin bakiye durumunu hesaplayıp durum metni döner
CREATE FUNCTION fn_MusteriBakiyeDurumu(p_id VARCHAR(64)) 
RETURNS VARCHAR(50)
DETERMINISTIC
BEGIN
    DECLARE v_toplam_borc FLOAT DEFAULT 0;
    DECLARE v_toplam_odeme FLOAT DEFAULT 0;
    DECLARE v_net_bakiye FLOAT DEFAULT 0;
    
    SELECT IFNULL(SUM(toplam_fiyat), 0) INTO v_toplam_borc FROM cicek_siparisler WHERE musteri_id = p_id;
    SELECT IFNULL(SUM(odeme_tutari), 0) INTO v_toplam_odeme FROM cicek_odemeler WHERE musteri_id = p_id;
    
    SET v_net_bakiye = v_toplam_borc - v_toplam_odeme;
    
    IF v_net_bakiye > 0 THEN
        RETURN 'Borçlu Cari Bakiyesi Var';
    ELSE
        RETURN 'Hesap Dengede / Ödemeler Tamam';
    END IF;
END $$
DELIMITER ;

-- =========================================================================
-- 3. TETİKLEYİCİLER (TRIGGERS - İŞ VE MİMARİ KISITLAR)
-- =========================================================================
DELIMITER //

-- Trigger 1: Sipariş girilmeden önce stok kontrolü yapar, ürün yoksa satışı engeller
CREATE TRIGGER tg_cicek_stok_kontrol
BEFORE INSERT ON cicek_siparisler FOR EACH ROW
BEGIN
    DECLARE v_mevcut_stok INT;
    DECLARE v_hata_mesaji VARCHAR(250);
    
    SELECT stok_miktari INTO v_mevcut_stok FROM cicek_urunler WHERE cicek_id = NEW.cicek_id;
    
    IF (v_mevcut_stok < 1) THEN
        SET v_hata_mesaji = CONCAT('İşlem İptal Edildi: Seçilen ürüne ait mağazada yeterli stok bulunmamaktadır!');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_hata_mesaji;
    END IF;
END; //

-- Trigger 2: Satış gerçekleştiğinde ilgili çiçeğin stokunu otomatik olarak 1 azaltır
CREATE TRIGGER tg_cicek_stok_azalt
AFTER INSERT ON cicek_siparisler FOR EACH ROW
BEGIN
    UPDATE cicek_urunler 
    SET stok_miktari = stok_miktari - 1 
    WHERE cicek_id = NEW.cicek_id;
END; //
DELIMITER ;

-- =========================================================================
-- 4. SAKLI YORDAMLAR (STORED PROCEDURES - TAM SENKRONİZE C.R.U.D.)
-- =========================================================================
DELIMITER $$

-- --- MÜŞTERİ PROCEDURES ---
CREATE PROCEDURE abc_MusterilerHepsi()
BEGIN
    SELECT musteri_id AS ID, musteri_ad AS Ad, musteri_soyad AS Soyad, 
           musteri_tel AS Telefon, musteri_mail AS Mail, musteri_adres AS Adres 
    FROM cicek_musteriler;
END $$

CREATE PROCEDURE abc_MusteriEkle(
    IN p_id VARCHAR(64), IN p_ad VARCHAR(64), IN p_soy VARCHAR(64), 
    IN p_tel VARCHAR(25), IN p_mail VARCHAR(250), IN p_adr VARCHAR(250)
)
BEGIN
    INSERT INTO cicek_musteriler VALUES (p_id, p_ad, p_soy, p_tel, p_mail, p_adr);
END $$

CREATE PROCEDURE abc_MusteriGuncelle(
    IN p_id VARCHAR(64), IN p_ad VARCHAR(64), IN p_soy VARCHAR(64), 
    IN p_tel VARCHAR(25), IN p_mail VARCHAR(250), IN p_adr VARCHAR(250)
)
BEGIN
    UPDATE cicek_musteriler 
    SET musteri_ad = p_ad, musteri_soyad = p_soy, musteri_tel = p_tel, 
        musteri_mail = p_mail, musteri_adres = p_adr 
    WHERE musteri_id = p_id;
END $$

CREATE PROCEDURE abc_MusteriSil(IN p_id VARCHAR(64))
BEGIN
    DELETE FROM cicek_musteriler WHERE musteri_id = p_id;
END $$


-- --- ÜRÜN/ÇİÇEK PROCEDURES ---
CREATE PROCEDURE abc_UrunlerHepsi()
BEGIN
    SELECT cicek_id AS ID, cicek_adi AS `Çiçek Adı`, kategori AS Kategori, 
           birim_fiyat AS `Birim Fiyat`, stok_miktari AS `Stok Miktarı`, 
           birimi AS Birimi, detay AS Detay 
    FROM cicek_urunler;
END $$

CREATE PROCEDURE abc_UrunEkle(
    IN p_id VARCHAR(64), IN p_ad VARCHAR(250), IN p_kat VARCHAR(250), 
    IN p_fiyat FLOAT, IN p_stok INT, IN p_birim VARCHAR(16), IN p_detay VARCHAR(250)
)
BEGIN
    INSERT INTO cicek_urunler VALUES (p_id, p_ad, p_kat, p_fiyat, p_stok, p_birim, p_detay);
END $$

CREATE PROCEDURE abc_UrunGuncelle(
    IN p_id VARCHAR(64), IN p_ad VARCHAR(250), IN p_kat VARCHAR(250), 
    IN p_fiyat FLOAT, IN p_stok INT, IN p_birim VARCHAR(16), IN p_detay VARCHAR(250)
)
BEGIN
    UPDATE cicek_urunler 
    SET cicek_adi = p_ad, kategori = p_kat, birim_fiyat = p_fiyat, 
        stok_miktari = p_stok, birimi = p_birim, detay = p_detay 
    WHERE cicek_id = p_id;
END $$

CREATE PROCEDURE abc_UrunSil(IN p_id VARCHAR(64))
BEGIN
    DELETE FROM cicek_urunler WHERE cicek_id = p_id;
END $$


-- --- SİPARİŞ PROCEDURES (DÜZENLENEN KISIM) ---
CREATE PROCEDURE abc_SatisDetay()
BEGIN
    -- JavaScript arayüzündeki 'Satış Tutar' kolon eşleşme hatasını engellemek için alias'lar korundu
    SELECT s.siparis_id AS `Sipariş ID`, m.musteri_id AS `Müşteri ID`, u.cicek_id AS `Çiçek ID`,
           CONCAT(m.musteri_ad, ' ', m.musteri_soyad) AS `Müşteri Ad Soyad`,
           u.cicek_adi AS `Satılan Ürün`, u.kategori AS `Kategori`,
           u.birim_fiyat AS `Birim Fiyat`, s.toplam_fiyat AS `Satış Tutar`,
           s.siparis_tarihi AS `Sipariş Tarihi`
    FROM cicek_musteriler m 
    INNER JOIN cicek_siparisler s ON m.musteri_id = s.musteri_id
    INNER JOIN cicek_urunler u ON s.cicek_id = u.cicek_id;
END $$

CREATE PROCEDURE abc_SatisEkle(
    IN p_sid VARCHAR(64), IN p_mid VARCHAR(64), IN p_uid VARCHAR(64), 
    IN p_tarih DATETIME, IN p_fiyat FLOAT
)
BEGIN
    INSERT INTO cicek_siparisler VALUES (p_sid, p_mid, p_uid, p_tarih, p_fiyat);
END $$

CREATE PROCEDURE abc_SatisSil(IN p_id VARCHAR(64))
BEGIN
    DELETE FROM cicek_siparisler WHERE siparis_id = p_id;
END $$


-- --- ÖDEME PROCEDURES ---
CREATE PROCEDURE abc_OdemeDetay()
BEGIN
    SELECT o.odeme_id AS `Ödeme ID`, m.musteri_id AS `Müşteri ID`,
           CONCAT(m.musteri_ad, ' ', m.musteri_soyad) AS `Müşteri Ad Soyad`,
           o.odeme_tarihi AS `Ödeme Tarihi`, o.odeme_tutari AS `Alınan Tutar`,
           o.odeme_turu AS `Ödeme Türü`, o.aciklama AS `Açıklama`
    FROM cicek_musteriler m 
    INNER JOIN cicek_odemeler o ON m.musteri_id = o.musteri_id;
END $$

CREATE PROCEDURE abc_OdemeEkle(
    IN p_oid VARCHAR(64), IN p_mid VARCHAR(64), IN p_tarih DATETIME, 
    IN p_tutar FLOAT, IN p_tur VARCHAR(25), IN p_aciklama VARCHAR(250)
)
BEGIN
    INSERT INTO cicek_odemeler VALUES (p_oid, p_mid, p_tarih, p_tutar, p_tur, p_aciklama);
END $$

DELIMITER ;
