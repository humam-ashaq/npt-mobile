import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';

String _extractPdfStreamText(List<int> pdfBytes) {
  final raw = latin1.decode(pdfBytes);
  final buffer = StringBuffer();
  final streamPattern = RegExp(r'stream\r?\n([\s\S]*?)\r?\nendstream');
  for (final match in streamPattern.allMatches(raw)) {
    final chunk = latin1.encode(match.group(1)!);
    try {
      final decoded = zlib.decode(chunk);
      buffer.writeln(latin1.decode(decoded));
    } catch (_) {
      // Not zlib-compressed (e.g., font/image stream)
    }
  }
  return buffer.toString();
}

String _joinPdfTextRuns(String decodedPdfStreams) {
  final tokenPattern = RegExp(r'\[\(([^)]*)\)\]TJ');
  return tokenPattern
      .allMatches(decodedPdfStreams)
      .map((m) => m.group(1) ?? '')
      .join(' ');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Guest Model & Category Tests', () {
    test('Default category is Reguler when null or omitted', () {
      final guest = UsherTamuModel(
        idAcara: 1,
        nama: 'Ahmad',
        rombongan: 2,
        isHadir: true,
      );
      expect(guest.guestCategory, 'Reguler');

      // fromMap with missing guest_category
      final mapWithoutCategory = {
        'id': 1,
        'id_acara': 1,
        'nama': 'Ahmad',
        'rombongan': 2,
        'foto_path': null,
        'is_hadir': 1,
        'waktu_kehadiran': null,
      };
      final fromMapGuest = UsherTamuModel.fromMap(mapWithoutCategory);
      expect(fromMapGuest.guestCategory, 'Reguler');
    });

    test('Explicit category VIP and Nitip are preserved', () {
      final vipGuest = UsherTamuModel(
        idAcara: 1,
        nama: 'Budi (VIP)',
        rombongan: 3,
        isHadir: true,
        guestCategory: 'VIP',
      );
      expect(vipGuest.guestCategory, 'VIP');
      expect(vipGuest.toMap()['guest_category'], 'VIP');

      final nitipGuest = UsherTamuModel(
        idAcara: 1,
        nama: 'Citra (Titipan)',
        rombongan: 1,
        isHadir: true,
        guestCategory: 'Nitip',
      );
      expect(nitipGuest.guestCategory, 'Nitip');
      expect(nitipGuest.toMap()['guest_category'], 'Nitip');

      // Test fromMap for VIP and Nitip
      final vipFromMap = UsherTamuModel.fromMap(vipGuest.toMap());
      expect(vipFromMap.guestCategory, 'VIP');

      final nitipFromMap = UsherTamuModel.fromMap(nitipGuest.toMap());
      expect(nitipFromMap.guestCategory, 'Nitip');
    });

    test('totalHadir counts only attending Reguler and VIP guests (excludes Nitip)', () {
      final controller = UsherTamuController();
      controller.allTamuList.value = [
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu Reguler 1',
          rombongan: 2,
          isHadir: true,
          guestCategory: 'Reguler',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu VIP 1',
          rombongan: 4,
          isHadir: true,
          guestCategory: 'VIP',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu Nitip 1',
          rombongan: 3,
          isHadir: true,
          guestCategory: 'Nitip',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu Belum Hadir',
          rombongan: 5,
          isHadir: false,
          guestCategory: 'Reguler',
        ),
      ];

      expect(controller.totalHadir, 6);
    });

    test('Summary calculations for PDF exclude Nitip from physically attending total', () {
      final guestList = [
        UsherTamuModel(idAcara: 1, nama: 'Tamu 1', rombongan: 2, isHadir: true, guestCategory: 'Reguler'),
        UsherTamuModel(idAcara: 1, nama: 'Tamu 2', rombongan: 1, isHadir: true, guestCategory: 'Reguler'),
        UsherTamuModel(idAcara: 1, nama: 'Tamu 3', rombongan: 4, isHadir: true, guestCategory: 'VIP'),
        UsherTamuModel(idAcara: 1, nama: 'Tamu 4', rombongan: 1, isHadir: true, guestCategory: 'Nitip'),
        UsherTamuModel(idAcara: 1, nama: 'Tamu 5', rombongan: 2, isHadir: true, guestCategory: 'Nitip'),
        UsherTamuModel(idAcara: 1, nama: 'Tamu 6', rombongan: 3, isHadir: false, guestCategory: 'Reguler'),
      ];

      final summary = UsherTamuController.calculatePdfSummary(guestList);

      expect(summary.totalReguler, 3);
      expect(summary.totalVip, 1);
      expect(summary.totalNitip, 2);
      expect(summary.totalHadir, 7);
      expect(summary.totalAttendingGuests, 7);
    });

    test('PDF generation omits pax label and renders TOTAL cleanly on one line', () async {
      final acara = UsherAcaraModel(
        id: 1,
        namaKlien: 'Romeo & Juliet',
        tanggal: '2026-12-08',
        tempat: 'Ballroom Hotel',
        statusPdf: false,
      );
      final tamuList = [
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu Reguler',
          rombongan: 2,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 10, 0),
          guestCategory: 'Reguler',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu VIP',
          rombongan: 4,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 10, 5),
          guestCategory: 'VIP',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Tamu Nitip',
          rombongan: 2,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 10, 10),
          guestCategory: 'Nitip',
        ),
      ];

      final bytes = await UsherTamuController.buildGuestbookPdfBytes(
        acara: acara,
        tamuList: tamuList,
      );

      expect(bytes, isNotEmpty);
      expect(latin1.decode(bytes.take(5).toList()), '%PDF-');

      final rawStream = _extractPdfStreamText(bytes);
      final joinedText = _joinPdfTextRuns(rawStream);

      expect(joinedText.toLowerCase(), isNot(contains('pax')));
      expect(joinedText, contains('Total Hadir: 6'));
      expect(joinedText, contains('Foto'));
      // Verify "TOTAL" was emitted as a single unwrapped PDF text run
      expect(rawStream, contains('[(TOTAL)]TJ'));
      expect(rawStream, isNot(contains('[(TOT)]TJ')));
      expect(joinedText, contains('TOTAL 1 1 1 6'));
      // Verify category grouping order in generated PDF: VIP (10:05) -> Reguler (10:00) -> Nitip (10:10)
      final vipIdx = joinedText.indexOf('Tamu VIP');
      final regIdx = joinedText.indexOf('Tamu Reguler');
      final nitipIdx = joinedText.indexOf('Tamu Nitip');
      expect(vipIdx, greaterThan(-1));
      expect(regIdx, greaterThan(vipIdx));
      expect(nitipIdx, greaterThan(regIdx));
    });

    test('PDF generation omits Foto column when acara.usePhoto is false', () async {
      final acaraNoPhoto = UsherAcaraModel(
        id: 2,
        namaKlien: 'Adam & Hawa',
        tanggal: '2026-12-08',
        tempat: 'Gedung Serbaguna',
        statusPdf: false,
        usePhoto: false,
      );
      final tamuList = [
        UsherTamuModel(
          idAcara: 2,
          nama: 'Tamu VIP',
          rombongan: 3,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 9, 0),
          guestCategory: 'VIP',
        ),
        UsherTamuModel(
          idAcara: 2,
          nama: 'Tamu Reguler',
          rombongan: 2,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 9, 10),
          guestCategory: 'Reguler',
        ),
      ];

      final bytes = await UsherTamuController.buildGuestbookPdfBytes(
        acara: acaraNoPhoto,
        tamuList: tamuList,
      );

      final rawStream = _extractPdfStreamText(bytes);
      final joinedText = _joinPdfTextRuns(rawStream);
      expect(joinedText, isNot(contains('Foto')));
      expect(joinedText, contains('No Nama Tamu Jam Reguler VIP Titipan Romb.'));
      expect(joinedText, contains('TOTAL 1 1 0 5'));
    });

    test('UsherAcaraModel usePhoto defaults to true and persists false', () {
      final defaultEvent = UsherAcaraModel(
        namaKlien: 'A & B',
        tanggal: '2026-12-08',
        tempat: 'Venue',
        statusPdf: false,
      );
      expect(defaultEvent.usePhoto, isTrue);
      expect(defaultEvent.toMap()['use_photo'], 1);

      final legacyMap = {
        'id': 10,
        'nama_klien': 'Legacy',
        'tanggal': '2026-12-08',
        'tempat': 'Gedung',
        'status_pdf': 0,
      };
      expect(UsherAcaraModel.fromMap(legacyMap).usePhoto, isTrue);

      final noPhotoEvent = defaultEvent.copyWith(usePhoto: false);
      expect(noPhotoEvent.usePhoto, isFalse);
      expect(noPhotoEvent.toMap()['use_photo'], 0);
      expect(UsherAcaraModel.fromMap(noPhotoEvent.toMap()).usePhoto, isFalse);
    });

    test('sortGuestsForPdf groups VIP, then Reguler, then Nitip, sorted by arrival time within each', () {
      final guests = [
        UsherTamuModel(
          idAcara: 1,
          nama: 'Reguler Late',
          rombongan: 1,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 11, 0),
          guestCategory: 'Reguler',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Nitip Late',
          rombongan: 1,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 10, 30),
          guestCategory: 'Nitip',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'VIP Late',
          rombongan: 1,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 10, 45),
          guestCategory: 'VIP',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Reguler Null',
          rombongan: 1,
          isHadir: false,
          waktuKehadiran: null,
          guestCategory: 'Reguler',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'VIP Early',
          rombongan: 1,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 9, 15),
          guestCategory: 'VIP',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Nitip Early',
          rombongan: 1,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 8, 50),
          guestCategory: 'Nitip',
        ),
        UsherTamuModel(
          idAcara: 1,
          nama: 'Reguler Early',
          rombongan: 1,
          isHadir: true,
          waktuKehadiran: DateTime(2026, 12, 8, 8, 30),
          guestCategory: 'Reguler',
        ),
      ];

      final sorted = UsherTamuController.sortGuestsForPdf(guests);
      expect(
        sorted.map((g) => g.nama).toList(),
        [
          'VIP Early',
          'VIP Late',
          'Reguler Early',
          'Reguler Late',
          'Reguler Null',
          'Nitip Early',
          'Nitip Late',
        ],
      );
    });

    test('Printer settings default padding dots is 142', () {
      expect(UsherTamuController.defaultPaddingDots, 142);
      expect(UsherTamuController.keyTotalPaddingDots, 'printer_total_padding_dots');
    });
  });
}
