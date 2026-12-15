import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/core/utils/pdf_generator.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/acara_detail_page.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/dashboard_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/profile/controllers/pengaturan_wo_controller.dart';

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
      // Non-zlib stream (e.g., font/image)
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

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late KlienController klienCtrl;
  late VendorController vendorCtrl;
  late PaketVendorController paketVendorCtrl;
  late ItemController itemCtrl;
  late PengaturanWoController woCtrl;
  late AcaraController acaraCtrl;

  Future<void> pumpControllers() async {
    Get.testMode = true;
    Get.reset();
    await DbHelper.instance.initInMemoryForTest();

    klienCtrl = Get.put(KlienController());
    vendorCtrl = Get.put(VendorController());
    paketVendorCtrl = Get.put(PaketVendorController());
    itemCtrl = Get.put(ItemController());
    woCtrl = Get.put(PengaturanWoController());
    acaraCtrl = Get.put(AcaraController());

    await Future.wait([
      klienCtrl.loadKlienList(),
      vendorCtrl.loadVendorList(),
      paketVendorCtrl.loadPaketVendorList(),
      itemCtrl.loadItemList(),
      woCtrl.loadSettings(),
    ]);
    await acaraCtrl.syncLegacyPrices();
  }

  group('Unified Service Save, Local Override & PDF V2 Tests', () {
    setUp(() async {
      await pumpControllers();
    });

    tearDown(() {
      Get.reset();
    });

    test(
      'Custom Category + Custom Vendor + Custom Paket + multiple items auto-saves to Master DB and preserves waktuAcara',
      () async {
        final klienId = klienCtrl.klienList.first.id!;
        final acaraId = await acaraCtrl.createAcara(
          klienId,
          '2026-12-20',
          waktuAcara: '08.00 - 14.00 WIB',
          tempatAcara: 'Gedung Mulia',
        );
        await acaraCtrl.loadAcaraDetail(acaraId);

        final ok = await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          kategori: 'Photobooth',
          customVendorName: 'SnapFun Studio',
          customPaketName: 'Unlimited 3 Hours',
          hargaCollab: 2500000,
          hargaPublish: 3500000,
          kuantitas: 1,
          satuan: 'Paket',
          catatanItem: 'Include custom frame',
          draftItems: const [
            UnifiedDraftItem(itemName: 'Unlimited Print 4R'),
            UnifiedDraftItem(itemName: 'Softcopy QR Google Drive'),
          ],
        );

        expect(ok, isTrue);

        // 1. Verify Master Data controllers reloaded immediately
        expect(vendorCtrl.allCategories, contains('Photobooth'));
        final newVendor = vendorCtrl.vendorList.firstWhereOrNull(
          (v) => v.namaVendor == 'SnapFun Studio' && v.kategori == 'Photobooth',
        );
        expect(newVendor, isNotNull);

        final newPaket = paketVendorCtrl.paketVendorList.firstWhereOrNull(
          (p) =>
              p.vendorId == newVendor!.id &&
              p.namaPaketVendor == 'Unlimited 3 Hours',
        );
        expect(newPaket, isNotNull);
        expect(newPaket!.hargaCollab, 2500000);
        expect(newPaket.hargaPublish, 3500000);

        // Master items created with 0/0/0 prices and linked in paket_vendor_detail
        final joinedMasterItems = await DbHelper.instance
            .getPaketVendorItemsJoined(newPaket.id!);
        expect(joinedMasterItems.length, 2);
        for (final row in joinedMasterItems) {
          expect(row['harga_dasar'], 0);
          expect(row['harga_collab'], 0);
          expect(row['harga_publish'], 0);
        }

        // 2. Verify acara_detail_item parent + child rows and calculations
        expect(acaraCtrl.currentDetailItems.length, 3);
        final parent = acaraCtrl.currentDetailItems.firstWhere(
          (d) => d.isPaketParent,
        );
        expect(parent.paketVendorRefId, newPaket.id);
        expect(parent.hargaCollab, 2500000);
        expect(parent.hargaPublish, 3500000);
        expect(parent.satuan, 'Paket');
        expect(parent.catatanItem, 'Include custom frame');

        final children = acaraCtrl.currentDetailItems
            .where((d) => !d.isPaketParent)
            .toList();
        expect(children.length, 2);
        expect(children.every((c) => c.hargaCollab == 0 && c.hargaPublish == 0), isTrue);

        expect(acaraCtrl.totalCollab.value, 2500000);
        expect(acaraCtrl.totalPublish.value, 3500000);

        // 3. Verify waktuAcara was NOT wiped during _recalculateAll / updateMargin
        await acaraCtrl.updateMargin(acaraId, 10, 'persentase');
        final refreshedAcara = await DbHelper.instance.getAcaraById(acaraId);
        expect(refreshedAcara?.waktuAcara, '08.00 - 14.00 WIB');
        expect(acaraCtrl.hargaJualDeal.value, 2750000);
        expect(acaraCtrl.diskonBerkahNPT.value, 750000);
      },
    );

    test(
      'Vendor deduplication matches case-insensitively on (nama_vendor, kategori)',
      () async {
        final klienId = klienCtrl.klienList.first.id!;
        final acaraId = await acaraCtrl.createAcara(klienId, '2026-12-22');
        await acaraCtrl.loadAcaraDetail(acaraId);

        // Seeded 'Berkah Catering' exists under 'Catering'
        final existingCateringVendor = vendorCtrl.vendorList.firstWhere(
          (v) => v.namaVendor == 'Berkah Catering' && v.kategori == 'Catering',
        );
        final initialVendorCount = vendorCtrl.vendorList.length;

        // Same name + same category (different casing/whitespace) -> reuses vendor
        await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          kategori: '  catering ',
          customVendorName: ' berkah catering ',
          customPaketName: 'Buffet Hemat',
          hargaCollab: 50000,
          hargaPublish: 65000,
          kuantitas: 300,
          satuan: 'Pax',
        );
        expect(vendorCtrl.vendorList.length, initialVendorCount);
        final createdPaket1 = paketVendorCtrl.paketVendorList.firstWhere(
          (p) => p.namaPaketVendor == 'Buffet Hemat',
        );
        expect(createdPaket1.vendorId, existingCateringVendor.id);

        // Same vendor brand under a DIFFERENT category -> creates separate vendor
        await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          kategori: 'Decoration',
          customVendorName: 'Berkah Catering',
          customPaketName: 'Dekor Buffet VIP',
          hargaCollab: 3000000,
          hargaPublish: 4500000,
        );
        expect(vendorCtrl.vendorList.length, initialVendorCount + 1);
        final createdPaket2 = paketVendorCtrl.paketVendorList.firstWhere(
          (p) => p.namaPaketVendor == 'Dekor Buffet VIP',
        );
        expect(createdPaket2.vendorId, isNot(existingCateringVendor.id));
      },
    );

    test(
      'Existing Paket override does NOT mutate Master DB, supports dropped items & event-only extra items, and blocks duplicate PaketVendor',
      () async {
        final klienId = klienCtrl.klienList.first.id!;
        final acaraId = await acaraCtrl.createAcara(klienId, '2026-12-25');
        final vendor = vendorCtrl.vendorList.first;
        final existingItems = itemCtrl.itemList
            .where((i) => i.vendorId == vendor.id)
            .toList();
        final itemA = existingItems.first;

        // Add a second item to this vendor and create a master PaketVendor
        final itemBId = await DbHelper.instance.insertItem(
          ItemModel(
            vendorId: vendor.id!,
            namaItem: 'Gubukan Sate 200 Porsi',
            hargaDasar: 0,
            hargaCollab: 0,
            hargaPublish: 0,
          ),
        );
        await itemCtrl.loadItemList();

        final masterPaketId = await paketVendorCtrl.addPaketVendor(
          PaketVendorModel(
            vendorId: vendor.id!,
            namaPaketVendor: 'Paket Gold Catering',
            hargaCollab: 20000000,
            hargaPublish: 26000000,
          ),
        );
        await DbHelper.instance.insertPaketVendorDetail({
          'paket_vendor_id': masterPaketId,
          'item_id': itemA.id!,
          'kuantitas': 1,
          'satuan': null,
        });
        await DbHelper.instance.insertPaketVendorDetail({
          'paket_vendor_id': masterPaketId,
          'item_id': itemBId,
          'kuantitas': 1,
          'satuan': null,
        });

        await acaraCtrl.loadAcaraDetail(acaraId);

        // Apply Existing Paket to Event, overriding prices, dropping itemB, and adding 1 custom extra item
        final saved = await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          existingVendorId: vendor.id,
          kategori: vendor.kategori,
          existingPaketVendorId: masterPaketId,
          hargaCollab: 18500000,
          hargaPublish: 24000000,
          kuantitas: 1,
          draftItems: [
            UnifiedDraftItem(
              existingItemId: itemA.id,
              itemName: itemA.namaItem,
            ),
            const UnifiedDraftItem(itemName: 'Bonus Ice Cream Corner'),
          ],
        );
        expect(saved, isTrue);

        // 1. Master PaketVendor price & template items MUST NOT be overwritten
        final masterPaketAfter = paketVendorCtrl.paketVendorList.firstWhere(
          (p) => p.id == masterPaketId,
        );
        expect(masterPaketAfter.hargaCollab, 20000000);
        expect(masterPaketAfter.hargaPublish, 26000000);

        final masterTemplateDetails = await DbHelper.instance
            .getPaketVendorDetails(masterPaketId);
        expect(masterTemplateDetails.length, 2);
        expect(
          masterTemplateDetails.map((d) => d['item_id']).toSet(),
          {itemA.id, itemBId},
        );

        // 2. Bonus item exists in master_item (0/0/0) for display lookup, NOT in paket_vendor_detail
        final bonusMasterItem = itemCtrl.itemList.firstWhereOrNull(
          (i) => i.namaItem == 'Bonus Ice Cream Corner',
        );
        expect(bonusMasterItem, isNotNull);
        expect(bonusMasterItem!.hargaCollab, 0);
        expect(bonusMasterItem.hargaPublish, 0);

        // 3. Event has parent (overridden price) + 2 child items (itemA + bonusMasterItem; itemB omitted)
        expect(acaraCtrl.totalCollab.value, 18500000);
        expect(acaraCtrl.totalPublish.value, 24000000);
        final eventChildIds = acaraCtrl.currentDetailItems
            .where((d) => !d.isPaketParent)
            .map((d) => d.itemId)
            .toSet();
        expect(eventChildIds, {itemA.id, bonusMasterItem.id});

        // 4. Attempting to add the same existing PaketVendor twice is blocked
        final duplicateSave = await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          existingVendorId: vendor.id,
          kategori: vendor.kategori,
          existingPaketVendorId: masterPaketId,
          hargaCollab: 20000000,
          hargaPublish: 26000000,
        );
        expect(duplicateSave, isFalse);
        expect(acaraCtrl.currentDetailItems.length, 3);
      },
    );

    test(
      'Allows 0 child items (parent row only) and PDF V2 renders parent qtyText and accurate Rekap Internal collab totals',
      () async {
        final klien = klienCtrl.klienList.first;
        final acaraId = await acaraCtrl.createAcara(
          klien.id!,
          '2026-12-28',
          waktuAcara: '09.00 - 15.00 WIB',
        );
        await acaraCtrl.loadAcaraDetail(acaraId);

        // 1. Add Venue with 0 child items
        final okVenue = await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          kategori: 'Venue',
          customVendorName: 'Grand Ballroom Tegal',
          customPaketName: 'Sewa Gedung Full AC',
          hargaCollab: 10000000,
          hargaPublish: 12000000,
          kuantitas: 1,
          satuan: 'Hari',
          draftItems: const [],
        );
        expect(okVenue, isTrue);

        // 2. Add Catering per-pax with kuantitas = 500, satuan = Pax
        final okCatering = await acaraCtrl.saveUnifiedServiceToAcara(
          acaraId: acaraId,
          kategori: 'Catering',
          customVendorName: 'Rasa Nusantara',
          customPaketName: 'Buffet Gold',
          hargaCollab: 40000,
          hargaPublish: 55000,
          kuantitas: 500,
          satuan: 'Pax',
          draftItems: const [
            UnifiedDraftItem(itemName: 'Nasi Kebuli'),
            UnifiedDraftItem(itemName: ' Kambing Guling'),
          ],
        );
        expect(okCatering, isTrue);

        // Total Collab = 10,000,000 + (40,000 * 500 = 20,000,000) = 30,000,000
        // Total Publish = 12,000,000 + (55,000 * 500 = 27,500,000) = 39,500,000
        await acaraCtrl.updateMargin(acaraId, 10, 'persentase');
        expect(acaraCtrl.totalCollab.value, 30000000);
        expect(acaraCtrl.totalPublish.value, 39500000);
        expect(acaraCtrl.hargaJualDeal.value, 33000000);

        // Generate Rekap Internal PDF and verify parent qtyText & totalCollab * kuantitas
        final internalPdf = await PdfGenerator.generateInvoiceV2(
          acaraCtrl.currentAcara.value!,
          klien,
          acaraCtrl.currentDetailItems.toList(),
          acaraCtrl.currentTerminList.toList(),
          itemCtrl.itemList.toList(),
          totalPublish: acaraCtrl.totalPublish.value,
          hargaJualDeal: acaraCtrl.hargaJualDeal.value,
          diskonBerkahNPT: acaraCtrl.diskonBerkahNPT.value,
          isInternal: true,
          vendors: vendorCtrl.vendorList.toList(),
          paketVendors: paketVendorCtrl.paketVendorList.toList(),
          woSettings: woCtrl.settings.value,
        );

        final internalText = _joinPdfTextRuns(
          _extractPdfStreamText(internalPdf),
        );
        expect(internalText, contains('Qty'));
        expect(internalText, contains('Harga Beli'));
        expect(internalText, contains('Harga Jual'));
        expect(internalText, contains('1 Hari'));
        expect(internalText, contains('500 Pax'));
        expect(internalText, contains('Rp 30.000.000')); // Total Modal (Collab)
        expect(internalText, contains('Rp 3.000.000')); // + Margin WO (10%)
        expect(internalText, contains('Rp 33.000.000')); // = Harga Jual Deal

        // Generate Client Invoice PDF and verify 2-column Page 1 table (No. + Deskripsi, no Qty/per-vendor Harga) while summary & Page 2 remain intact
        final clientPdf = await PdfGenerator.generateInvoiceV2(
          acaraCtrl.currentAcara.value!,
          klien,
          acaraCtrl.currentDetailItems.toList(),
          acaraCtrl.currentTerminList.toList(),
          itemCtrl.itemList.toList(),
          totalPublish: acaraCtrl.totalPublish.value,
          hargaJualDeal: acaraCtrl.hargaJualDeal.value,
          diskonBerkahNPT: acaraCtrl.diskonBerkahNPT.value,
          isInternal: false,
          vendors: vendorCtrl.vendorList.toList(),
          paketVendors: paketVendorCtrl.paketVendorList.toList(),
          woSettings: woCtrl.settings.value,
        );

        final clientText = _joinPdfTextRuns(_extractPdfStreamText(clientPdf));
        expect(clientText, contains('No.'));
        expect(clientText, contains('Deskripsi'));
        expect(clientText, contains('1.'));
        expect(clientText, contains('2.'));
        expect(clientText, contains('Venue by Grand Ballroom Tegal'));
        expect(clientText, contains('Catering by Rasa Nusantara'));
        expect(clientText, isNot(contains('Qty')));
        expect(clientText, isNot(contains('Harga Beli')));
        expect(clientText, isNot(contains('Rp 12.000.000')));
        expect(clientText, isNot(contains('Rp 27.500.000')));
        // Summary totals & Page 2 rincian remain intact
        expect(clientText, contains('Total Harga Item:'));
        expect(clientText, contains('Rp 39.500.000'));
        expect(clientText, contains('Grand Total Harga:'));
        expect(clientText, contains('Rp 33.000.000'));
        expect(clientText, contains('RINCIAN'));
        expect(clientText, contains('Nasi Kebuli'));
      },
    );
  });

  group('Unified Service UI & Inline Edit Widget Tests', () {
    tearDown(() {
      Get.reset();
    });

    Future<void> pumpUntilDbIdle(WidgetTester tester) async {
      for (int i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    testWidgets(
      'AcaraDetailPage + button opens unified sheet, submits 4-tier custom service, and inline edit on Paket parent preserves isPaketParent & paketVendorRefId',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late int acaraId;
        await tester.runAsync(() async {
          await pumpControllers();
          final klienId = klienCtrl.klienList.first.id!;
          acaraId = await acaraCtrl.createAcara(klienId, '2026-12-30');
          await acaraCtrl.loadAcaraDetail(acaraId);

          await acaraCtrl.saveUnifiedServiceToAcara(
            acaraId: acaraId,
            kategori: 'Tent',
            customVendorName: 'Mega Tenda',
            customPaketName: 'Tenda Dekor VIP',
            hargaCollab: 40000,
            hargaPublish: 60000,
            kuantitas: 48,
            satuan: '6x8',
            draftItems: const [UnifiedDraftItem(itemName: 'Plafon Serut')],
          );
        });

        final parentBefore = acaraCtrl.currentDetailItems.firstWhere(
          (d) => d.isPaketParent,
        );
        expect(parentBefore.paketVendorRefId, isNotNull);

        await tester.pumpWidget(
          GetMaterialApp(
            initialRoute: '/placeholder',
            getPages: [
              GetPage(
                name: '/placeholder',
                page: () => const SizedBox.shrink(),
              ),
              GetPage(
                name: '/acara-detail',
                page: () => const AcaraDetailPage(),
              ),
            ],
          ),
        );

        // Navigate with acaraId argument and let sqflite_ffi isolate complete loadAcaraDetail
        Get.toNamed('/acara-detail', arguments: acaraId);
        await pumpUntilDbIdle(tester);

        expect(find.text('[Paket] Tenda Dekor VIP'), findsOneWidget);

        // 1. Tap inline edit icon on parent Paket card -> verify Tent dimensions & qty are visible and saving preserves parent flags
        await tester.tap(find.byTooltip('Edit Harga Inline'));
        await tester.pumpAndSettle();

        expect(find.text('Harga Meteran (Hitung Luas)'), findsOneWidget);
        final panjangField = find.widgetWithText(TextFormField, 'Panjang (m)');
        expect(panjangField, findsOneWidget);

        await tester.enterText(panjangField, '10');
        await tester.pump();

        await tester.tap(find.byIcon(Icons.save));
        await pumpUntilDbIdle(tester);

        final parentAfter = acaraCtrl.currentDetailItems.firstWhereOrNull(
          (d) => d.id == parentBefore.id,
        );
        expect(parentAfter, isNotNull);
        expect(parentAfter!.isPaketParent, isTrue);
        expect(parentAfter.paketVendorRefId, parentBefore.paketVendorRefId);
        expect(parentAfter.kuantitas, 80); // 10 x 8 = 80
        expect(parentAfter.satuan, '10x8');
        expect(acaraCtrl.totalPublish.value, 60000 * 80);

        // 2. Tap + FAB -> opens unified "Tambah Layanan / Paket" sheet directly (not old 3-option popup)
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        expect(find.text('Tambah Layanan / Paket'), findsOneWidget);
        expect(find.text('Tambah Paket WO'), findsNothing);
        expect(find.text('Tambah Item Satuan'), findsNothing);

        // 3. Exercise 4-tier Custom submission right through _UnifiedAddServiceSheet UI
        await tester.tap(find.byType(DropdownButtonFormField<String>).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('+ Custom (Input Manual)').last);
        await tester.pumpAndSettle();

        // Category is Custom -> Vendor & Paket automatically switch to single TextFields
        await tester.enterText(
          find.widgetWithText(TextField, 'Nama Kategori Baru'),
          'Lighting',
        );
        await tester.pump();
        await tester.enterText(
          find.widgetWithText(TextField, '2. Nama Vendor Baru'),
          'Glow Light Pro',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '3. Nama Paket Baru'),
          'Stage Lighting Full',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Nama Item Rincian 1'),
          'Moving Head 4 Unit',
        );

        // Append 2nd dynamic item field using '+'
        final addRowBtn = find.byTooltip('Tambah Baris Item');
        await tester.ensureVisible(addRowBtn);
        await tester.pumpAndSettle();
        await tester.tap(addRowBtn);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Nama Item Rincian 2'),
          'Par LED 12 Unit',
        );

        final beliField = find.widgetWithText(
          TextField,
          'Harga Beli Paket / Modal (Collab)',
        );
        await tester.ensureVisible(beliField);
        await tester.pumpAndSettle();
        await tester.enterText(beliField, '3000000');

        final jualField = find.widgetWithText(
          TextField,
          'Harga Jual Paket / Pasaran (Publish)',
        );
        await tester.ensureVisible(jualField);
        await tester.pumpAndSettle();
        await tester.enterText(jualField, '4500000');

        final submitBtn = find.widgetWithText(ElevatedButton, 'Simpan Layanan');
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await pumpUntilDbIdle(tester);

        // BottomSheet closed & Master Data + Event items updated immediately
        expect(find.text('Tambah Layanan / Paket'), findsNothing);
        expect(vendorCtrl.allCategories, contains('Lighting'));
        expect(
          acaraCtrl.currentDetailItems.any(
            (d) => d.isPaketParent && d.hargaPublish == 4500000,
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'DashboardPage summary cards do not pixel overflow on narrow screens or large text scale',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(240, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.runAsync(() async {
          await pumpControllers();
        });

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: const DashboardPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Total Acara'), findsOneWidget);
        expect(find.text('Lunas'), findsOneWidget);
        expect(find.text('Belum Lunas'), findsOneWidget);
      },
    );
  });
}
