const express = require('express');
const cors = require('cors');
const path = require('path');
const db = require('./db_config');

const app = express();
app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname)));

app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'index.html'));
});

// =========================================================================
// MÜŞTERİ API UÇ NOKTALARI
// =========================================================================
app.get('/api/musteriler', async (req, res) => {
    try {
        const [rows] = await db.query('CALL abc_MusterilerHepsi()');
        res.json(rows[0]);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/musteriler', async (req, res) => {
    try {
        const { ad, soyad, telefon, mail, adres } = req.body;
        if (!ad || !soyad || !telefon) {
            return res.status(400).json({ error: "İş Kuralı İhlali: Ad, Soyad ve Telefon alanları zorunludur!" });
        }
        const id = 'cust_' + Math.random().toString(36).substr(2, 9);
        await db.query('CALL abc_MusteriEkle(?, ?, ?, ?, ?, ?)', [id, ad, soyad, telefon, mail, adres]);
        res.json({ success: true });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

// MÜŞTERİ GÜNCELLEME ROTASI (YENİ)
app.put('/api/musteriler/:id', async (req, res) => {
    try {
        const { ad, soyad, telefon, mail, adres } = req.body;
        await db.query('CALL abc_MusteriGuncelle(?, ?, ?, ?, ?, ?)', [req.params.id, ad, soyad, telefon, mail, adres]);
        res.json({ success: true });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.delete('/api/musteriler/:id', async (req, res) => {
    try {
        await db.query('CALL abc_MusteriSil(?)', [req.params.id]);
        res.json({ success: true });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

// =========================================================================
// ÜRÜN / ÇIÇEK API UÇ NOKTALARI (STOK GÜNCELLEME DAHİL)
// =========================================================================
app.get('/api/urunler', async (req, res) => {
    try {
        const [rows] = await db.query('CALL abc_UrunlerHepsi()');
        res.json(rows[0]);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/urunler', async (req, res) => {
    try {
        const { ad, kategori, fiyat, stok, birim, detay } = req.body;
        const id = 'urn_' + Math.random().toString(36).substr(2, 9);
        await db.query('CALL abc_UrunEkle(?, ?, ?, ?, ?, ?, ?)', [id, ad, kategori, parseFloat(fiyat), parseInt(stok), birim, detay]);
        res.json({ success: true });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

// ÜRÜN/STOK GÜNCELLEME ROTASI (YENİ)
app.put('/api/urunler/:id', async (req, res) => {
    try {
        const { ad, kategori, fiyat, stok, birim, detay } = req.body;
        await db.query('CALL abc_UrunGuncelle(?, ?, ?, ?, ?, ?, ?)', [req.params.id, ad, kategori, parseFloat(fiyat), parseInt(stok), birim, detay]);
        res.json({ success: true });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

// =========================================================================
// SİPARİŞ / SATIŞ API UÇ NOKTALARI (TRIGGER KONTROLLÜ)
// =========================================================================
app.get('/api/siparisler', async (req, res) => {
    try {
        const [rows] = await db.query('CALL abc_SatisDetay()');
        res.json(rows[0]);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/siparisler', async (req, res) => {
    try {
        const { musteriId, cicekId, fiyat } = req.body;
        const sid = 'sip_' + Math.random().toString(36).substr(2, 9);
        const tarih = new Date().toISOString().slice(0, 19).replace('T', ' ');
        await db.query('CALL abc_SatisEkle(?, ?, ?, ?, ?)', [sid, musteriId, cicekId, tarih, parseFloat(fiyat)]);
        res.json({ success: true });
    } catch (err) { 
        res.status(400).json({ error: err.message }); 
    }
});

// =========================================================================
// ÖDEME / TAHSİLAT API UÇ NOKTALARI
// =========================================================================
app.get('/api/odemeler', async (req, res) => {
    try {
        const [rows] = await db.query('CALL abc_OdemeDetay()');
        res.json(rows[0]);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/odemeler', async (req, res) => {
    try {
        const { musteriId, tutar, tur, aciklama } = req.body;
        const oid = 'pay_' + Math.random().toString(36).substr(2, 9);
        const tarih = new Date().toISOString().slice(0, 19).replace('T', ' ');
        await db.query('CALL abc_OdemeEkle(?, ?, ?, ?, ?, ?)', [oid, musteriId, tarih, parseFloat(tutar), tur, aciklama]);
        res.json({ success: true });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

const PORT = 3000;
app.listen(PORT, () => console.log(`Melek Çiçekçilik Otomasyonu http://localhost:${PORT} üzerinde aktif!`));