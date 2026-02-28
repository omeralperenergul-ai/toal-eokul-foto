import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:archive/archive.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const TOALApp());
}

class TOALApp extends StatelessWidget {
  const TOALApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TÖAL e-Okul Foto',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const AnaSayfa(),
    );
  }
}

// ==================== 1. ANA SAYFA ====================
class AnaSayfa extends StatefulWidget {
  const AnaSayfa({Key? key}) : super(key: key);

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> with SingleTickerProviderStateMixin {
  bool _yanipSonuyor = true;
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
    
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _girisYap() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const SiniflarSayfasi(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _girisYap,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: 0.8,
              colors: [
                Colors.white.withOpacity(0.15),
                Colors.black,
                Colors.black,
              ],
              stops: const [0.0, 0.3, 1.0],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'TÖAL e-Okul Foto',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        blurRadius: 10,
                        color: Colors.white.withOpacity(0.8),
                        offset: const Offset(0, 0),
                      ),
                      Shadow(
                        blurRadius: 20,
                        color: Colors.white.withOpacity(0.4),
                        offset: const Offset(0, 0),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 60),
                AnimatedBuilder(
                  animation: _opacityAnimation,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _opacityAnimation.value,
                      child: Text(
                        'Programı Kullanmak İçin Ekrana Dokunun',
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 20,
                          fontStyle: FontStyle.italic,
                          color: Colors.white.withOpacity(0.9),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== VERİ MODELİ ====================
class OgrenciFoto {
  final String id;
  final String isim;
  final String dosyaYolu;
  final DateTime cekimTarihi;

  OgrenciFoto({
    required this.id,
    required this.isim,
    required this.dosyaYolu,
    required this.cekimTarihi,
  });
}

class Sinif {
  final String id;
  final String isim;
  final List<OgrenciFoto> fotograflar;

  Sinif({
    required this.id,
    required this.isim,
    this.fotograflar = const [],
  });
}

// ==================== 2. SINIFLAR SAYFASI ====================
class SiniflarSayfasi extends StatefulWidget {
  const SiniflarSayfasi({Key? key}) : super(key: key);

  @override
  State<SiniflarSayfasi> createState() => _SiniflarSayfasiState();
}

class _SiniflarSayfasiState extends State<SiniflarSayfasi> {
  List<Sinif> siniflar = [];
  final TextEditingController _sinifAdiController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _siniflariYukle();
  }

  Future<void> _siniflariYukle() async {
    final directory = await getApplicationDocumentsDirectory();
    final siniflarDir = Directory('${directory.path}/siniflar');
    
    if (await siniflarDir.exists()) {
      final klasorler = siniflarDir.listSync();
      List<Sinif> yuklenenSiniflar = [];
      
      for (var i = 0; i < klasorler.length; i++) {
        if (klasorler[i] is Directory) {
          final sinifKlasoru = klasorler[i] as Directory;
          final sinifAdi = path.basename(sinifKlasoru.path);
          
          final fotograflar = <OgrenciFoto>[];
          final fotoDosyalari = sinifKlasoru.listSync().whereType<File>();
          
          for (var foto in fotoDosyalari) {
            if (foto.path.endsWith('.jpg') || foto.path.endsWith('.png')) {
              final isim = path.basenameWithoutExtension(foto.path);
              fotograflar.add(OgrenciFoto(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                isim: isim,
                dosyaYolu: foto.path,
                cekimTarihi: DateTime.now(),
              ));
            }
          }
          
          fotograflar.sort((a, b) => a.isim.compareTo(b.isim));
          
          yuklenenSiniflar.add(Sinif(
            id: (i + 1).toString(),
            isim: sinifAdi,
            fotograflar: fotograflar,
          ));
        }
      }
      
      setState(() {
        siniflar = yuklenenSiniflar;
      });
    }
  }

  Future<void> _sinifEkle() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          'Yeni Sınıf Ekle',
          style: TextStyle(color: Colors.white, fontFamily: 'serif', fontStyle: FontStyle.italic),
        ),
        content: TextField(
          controller: _sinifAdiController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Sınıf adı (örn: 9-A)',
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () async {
              if (_sinifAdiController.text.isNotEmpty) {
                final directory = await getApplicationDocumentsDirectory();
                final yeniSinifDir = Directory('${directory.path}/siniflar/${_sinifAdiController.text}');
                await yeniSinifDir.create(recursive: true);
                
                setState(() {
                  siniflar.add(Sinif(
                    id: (siniflar.length + 1).toString(),
                    isim: _sinifAdiController.text,
                  ));
                });
                
                _sinifAdiController.clear();
                Navigator.pop(context);
              }
            },
            child: const Text('Ekle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _sinifSil(Sinif sinif) async {
    final directory = await getApplicationDocumentsDirectory();
    final sinifDir = Directory('${directory.path}/siniflar/${sinif.isim}');
    
    if (await sinifDir.exists()) {
      await sinifDir.delete(recursive: true);
    }
    
    setState(() {
      siniflar.removeWhere((s) => s.id == sinif.id);
      for (var i = 0; i < siniflar.length; i++) {
        siniflar[i] = Sinif(
          id: (i + 1).toString(),
          isim: siniflar[i].isim,
          fotograflar: siniflar[i].fotograflar,
        );
      }
    });
  }

  Future<void> _sinifPaylas(Sinif sinif) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final sinifDir = Directory('${directory.path}/siniflar/${sinif.isim}');
      
      if (!await sinifDir.exists()) return;
      
      final archive = Archive();
      final dosyalar = sinifDir.listSync().whereType<File>();
      
      for (var dosya in dosyalar) {
        final bytes = await dosya.readAsBytes();
        final arsivDosyasi = ArchiveFile(
          path.basename(dosya.path),
          bytes.length,
          bytes,
        );
        archive.addFile(arsivDosyasi);
      }
      
      final zipEncoder = ZipEncoder();
      final zipDosya = File('${directory.path}/${sinif.isim}.zip');
      await zipDosya.writeAsBytes(zipEncoder.encode(archive)!);
      
      await Share.shareFiles([zipDosya.path], text: '${sinif.isim} Fotoğrafları');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paylaşım hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'SINIFLAR',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
            color: Colors.white,
            shadows: [
              Shadow(
                blurRadius: 5,
                color: Colors.white.withOpacity(0.5),
                offset: const Offset(0, 0),
              ),
            ],
          ),
        ),
      ),
      body: siniflar.isEmpty
          ? Center(
              child: Text(
                'Henüz sınıf eklenmemiş.\nYeni sınıf eklemek için + butonuna basın.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: siniflar.length,
              itemBuilder: (context, index) {
                final sinif = siniflar[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Text(
                      '${index + 1}.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    title: Text(
                      sinif.isim,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontFamily: 'serif',
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red, size: 28),
                          onPressed: () => _sinifSilOnay(sinif),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          icon: const Icon(Icons.upload, color: Colors.yellow, size: 28),
                          onPressed: () => _sinifPaylas(sinif),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OzelSinifSayfasi(sinif: sinif),
                        ),
                      ).then((_) => _siniflariYukle());
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _sinifEkle,
        backgroundColor: Colors.white,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  void _sinifSilOnay(Sinif sinif) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          'Sınıfı Sil',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          '${sinif.isim} sınıfını ve içindeki tüm fotoğrafları silmek istediğinize emin misiniz?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _sinifSil(sinif);
            },
            child: const Text('Sil', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// ==================== 3. ÖZEL SINIF SAYFASI ====================
class OzelSinifSayfasi extends StatefulWidget {
  final Sinif sinif;

  const OzelSinifSayfasi({Key? key, required this.sinif}) : super(key: key);

  @override
  State<OzelSinifSayfasi> createState() => _OzelSinifSayfasiState();
}

class _OzelSinifSayfasiState extends State<OzelSinifSayfasi> {
  List<OgrenciFoto> fotograflar = [];
  late Sinif guncelSinif;

  @override
  void initState() {
    super.initState();
    guncelSinif = widget.sinif;
    _fotograflariYukle();
  }

  Future<void> _fotograflariYukle() async {
    final directory = await getApplicationDocumentsDirectory();
    final sinifDir = Directory('${directory.path}/siniflar/${widget.sinif.isim}');
    
    if (await sinifDir.exists()) {
      final yeniFotograflar = <OgrenciFoto>[];
      final dosyalar = sinifDir.listSync().whereType<File>();
      
      for (var dosya in dosyalar) {
        if (dosya.path.endsWith('.jpg') || dosya.path.endsWith('.png')) {
          final isim = path.basenameWithoutExtension(dosya.path);
          yeniFotograflar.add(OgrenciFoto(
            id: DateTime.now().millisecondsSinceEpoch.toString() + isim,
            isim: isim,
            dosyaYolu: dosya.path,
            cekimTarihi: DateTime.now(),
          ));
        }
      }
      
      yeniFotograflar.sort((a, b) => a.isim.compareTo(b.isim));
      
      setState(() {
        fotograflar = yeniFotograflar;
        guncelSinif = Sinif(
          id: widget.sinif.id,
          isim: widget.sinif.isim,
          fotograflar: yeniFotograflar,
        );
      });
    }
  }

  Future<void> _fotografSil(OgrenciFoto foto) async {
    final file = File(foto.dosyaYolu);
    if (await file.exists()) {
      await file.delete();
    }
    await _fotograflariYukle();
  }

  Future<void> _fotografPaylas(OgrenciFoto foto) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final zipDosya = File('${directory.path}/${foto.isim}.zip');
      
      final archive = Archive();
      final bytes = await File(foto.dosyaYolu).readAsBytes();
      final arsivDosyasi = ArchiveFile('${foto.isim}.jpg', bytes.length, bytes);
      archive.addFile(arsivDosyasi);
      
      final zipEncoder = ZipEncoder();
      await zipDosya.writeAsBytes(zipEncoder.encode(archive)!);
      
      await Share.shareFiles([zipDosya.path], text: foto.isim);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paylaşım hatası: $e')),
      );
    }
  }

  void _fotografGoster(OgrenciFoto foto) {
    showDialog(
      context: context,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.zero,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.black87,
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.file(
                  File(foto.dosyaYolu),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _fotografSilOnay(OgrenciFoto foto) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        content: const Text(
          'Bu fotoğrafı silmek istediğinizden emin misiniz?',
          style: TextStyle(color: Colors.white, fontSize: 16),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              _fotografSil(foto);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Evet'),
          ),
          const SizedBox(width: 20),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: Colors.grey[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Geri Dön'),
          ),
        ],
      ),
    );
  }

  Future<void> _kameraAc() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kamera bulunamadı')),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KameraSayfasi(
          sinifIsmi: widget.sinif.isim,
          kamera: cameras.first,
        ),
      ),
    ).then((yeniFotoCekildi) {
      if (yeniFotoCekildi == true) {
        _fotograflariYukle();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.sinif.isim,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'serif',
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: fotograflar.isEmpty
                ? Center(
                    child: Text(
                      'Henüz fotoğraf eklenmemiş.\nKamera butonunu kullanarak fotoğraf ekleyin.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      childAspectRatio: 0.7,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: fotograflar.length,
                    itemBuilder: (context, index) {
                      final foto = fotograflar[index];
                      return Column(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _fotografGoster(foto),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.white24),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Image.file(
                                    File(foto.dosyaYolu),
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            foto.isim,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: () => _fotografSilOnay(foto),
                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                  size: 18,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _fotografPaylas(foto),
                                child: const Icon(
                                  Icons.upload,
                                  color: Colors.yellow,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            child: GestureDetector(
              onTap: _kameraAc,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.black,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== 5-6. KAMERA VE KAYIT SAYFASI ====================
class KameraSayfasi extends StatefulWidget {
  final String sinifIsmi;
  final CameraDescription kamera;

  const KameraSayfasi({
    Key? key,
    required this.sinifIsmi,
    required this.kamera,
  }) : super(key: key);

  @override
  State<KameraSayfasi> createState() => _KameraSayfasiState();
}

class _KameraSayfasiState extends State<KameraSayfasi> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  bool _fotoCekildi = false;
  File? _cekilenFoto;
  Uint8List? _islenmisFoto;
  bool _isleniyor = false;
  
  final SelfieSegmenter _segmenter = SelfieSegmenter(
    mode: SegmenterMode.single,
    enableRawSizeMask: true,
  );

  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.kamera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _initializeControllerFuture = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    _segmenter.close();
    super.dispose();
  }

  Future<void> _fotografCek() async {
    try {
      await _initializeControllerFuture;
      final image = await _controller.takePicture();
      
      setState(() {
        _fotoCekildi = true;
        _isleniyor = true;
        _cekilenFoto = File(image.path);
      });
      
      await _arkaplanKaldirMLKit(File(image.path));
    } catch (e) {
      print('Fotoğraf çekme hatası: $e');
      setState(() => _isleniyor = false);
    }
  }

  Future<void> _arkaplanKaldirMLKit(File fotoDosyasi) async {
    try {
      final inputImage = InputImage.fromFile(fotoDosyasi);
      final mask = await _segmenter.processImage(inputImage);
      
      if (mask != null) {
        final islenmisFoto = await _maskeyiUygula(fotoDosyasi, mask);
        setState(() {
          _islenmisFoto = islenmisFoto;
          _isleniyor = false;
        });
      } else {
        final bytes = await fotoDosyasi.readAsBytes();
        setState(() {
          _islenmisFoto = bytes;
          _isleniyor = false;
        });
      }
    } catch (e) {
      print('ML Kit hatası: $e');
      final bytes = await fotoDosyasi.readAsBytes();
      setState(() {
        _islenmisFoto = bytes;
        _isleniyor = false;
      });
    }
  }

  Future<Uint8List> _maskeyiUygula(File orijinalFoto, SegmentationMask mask) async {
    try {
      final orijinalBytes = await orijinalFoto.readAsBytes();
      final orijinalImage = img.decodeImage(orijinalBytes);
      
      if (orijinalImage == null) return orijinalBytes;
      
      final genislik = mask.width;
      final yukseklik = mask.height;
      final maskConfidences = mask.confidences;
      
      final sonucImage = img.Image(width: genislik, height: yukseklik);
      img.fill(sonucImage, color: img.ColorRgb8(255, 255, 255));
      
      final yenidenBoyutlandirilmis = img.copyResize(
        orijinalImage,
        width: genislik,
        height: yukseklik,
      );
      
      for (int y = 0; y < yukseklik; y++) {
        for (int x = 0; x < genislik; x++) {
          final index = y * genislik + x;
          final confidence = maskConfidences[index];
          
          if (confidence > 0.5) {
            final piksel = yenidenBoyutlandirilmis.getPixel(x, y);
            sonucImage.setPixel(x, y, piksel);
          }
        }
      }
      
      return Uint8List.fromList(img.encodeJpg(sonucImage, quality: 95));
    } catch (e) {
      print('Maske uygulama hatası: $e');
      return await orijinalFoto.readAsBytes();
    }
  }

  void _geriDon() {
    if (_fotoCekildi) {
      setState(() {
        _fotoCekildi = false;
        _cekilenFoto = null;
        _islenmisFoto = null;
        _isleniyor = false;
      });
    } else {
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _fotoCekildi ? _fotoOnizleme() : _kameraGorunumu(),
    );
  }

  Widget _kameraGorunumu() {
    return FutureBuilder<void>(
      future: _initializeControllerFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(_controller),
              
              Center(
                child: Container(
                  width: 300,
                  height: 400,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Stack(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Container()),
                          Container(width: 1, color: Colors.white.withOpacity(0.5)),
                          Expanded(child: Container()),
                          Container(width: 1, color: Colors.white.withOpacity(0.5)),
                          Expanded(child: Container()),
                        ],
                      ),
                      Column(
                        children: [
                          Expanded(child: Container()),
                          Container(height: 1, color: Colors.white.withOpacity(0.5)),
                          Expanded(child: Container()),
                          Container(height: 1, color: Colors.white.withOpacity(0.5)),
                          Expanded(child: Container()),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              
              // YENİ BUTON DÜZENİ - ÇEK BUTONU ÜSTTE VE BÜYÜK
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    // BÜYÜK ÇEK BUTONU (90x90)
                    GestureDetector(
                      onTap: _fotografCek,
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 6,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.4),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.black,
                          size: 45,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 25),
                    
                    // KÜÇÜK GERİ DÖNÜŞ BUTONU (50x50) - SOL ALTA YASLI
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 30),
                        child: GestureDetector(
                          onTap: _geriDon,
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // ÇEK YAZISI
              Positioned(
                bottom: 15,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'FOTOĞRAF ÇEK',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          );
        } else {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }
      },
    );
  }

  Widget _fotoOnizleme() {
    if (_isleniyor) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text(
              'Arka plan kaldırılıyor...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      );
    }
    
    return FotoKayitSayfasi(
      fotoBytes: _islenmisFoto!,
      sinifIsmi: widget.sinifIsmi,
      onIptal: () {
        setState(() {
          _fotoCekildi = false;
          _cekilenFoto = null;
          _islenmisFoto = null;
          _isleniyor = false;
        });
      },
    );
  }
}

class FotoKayitSayfasi extends StatefulWidget {
  final Uint8List fotoBytes;
  final String sinifIsmi;
  final VoidCallback onIptal;

  const FotoKayitSayfasi({
    Key? key,
    required this.fotoBytes,
    required this.sinifIsmi,
    required this.onIptal,
  }) : super(key: key);

  @override
  State<FotoKayitSayfasi> createState() => _FotoKayitSayfasiState();
}

class _FotoKayitSayfasiState extends State<FotoKayitSayfasi> {
  final TextEditingController _isimController = TextEditingController();

  Future<void> _kaydet() async {
    if (_isimController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen öğrenci ismi girin')),
      );
      return;
    }

    try {
      final directory = await getApplicationDocumentsDirectory();
      final sinifDir = Directory('${directory.path}/siniflar/${widget.sinifIsmi}');
      
      if (!await sinifDir.exists()) {
        await sinifDir.create(recursive: true);
      }
      
      final dosyaAdi = '${_isimController.text}.jpg';
      final dosyaYolu = '${sinifDir.path}/$dosyaAdi';
      
      final file = File(dosyaYolu);
      await file.writeAsBytes(widget.fotoBytes);
      
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kayıt hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  widget.fotoBytes,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: TextField(
                      controller: _isimController,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Öğrenci İsmi',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _kaydet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'KAYDET',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(width: 16),
                      
                      Expanded(
                        child: GestureDetector(
                          onTap: widget.onIptal,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'İPTAL',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}