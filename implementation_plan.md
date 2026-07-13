# NPT Mobile — Wedding Organizer Utility App: Implementation Plan

## 1. Architecture & State Flow

The app follows a strict **3-layer offline architecture** with no context coupling between layers:

```mermaid
graph TD
    subgraph "Layer 1: Data"
        DB["SQLite Database (sqflite)"]
        M1["PaketModel"]
        M2["InvoiceModel"]
        M3["TamuModel"]
        DBH["DbHelper (Singleton)"]
    end

    subgraph "Layer 2: Logic"
        IC["InvoiceController (GetxController)"]
        TC["TamuController (GetxController)"]
    end

    subgraph "Layer 3: UI"
        HP["HomePage"]
        FIP["FormInvoicePage"]
        BTP["BukuTamuPage"]
    end

    subgraph "Utility"
        PDF["PdfGenerator"]
    end

    DB --> DBH
    DBH --> IC
    DBH --> TC
    M1 --> IC
    M2 --> IC
    M3 --> TC
    IC --> HP
    IC --> FIP
    IC --> PDF
    TC --> BTP
    PDF --> FIP
```

### How it works:
1. **Models** are plain Dart classes with `toMap()` / `fromMap()` factory constructors. They have zero dependencies on Flutter or GetX.
2. **DbHelper** is a singleton that owns the `sqflite` database instance. It exposes raw CRUD methods that accept and return Model objects. Controllers call DbHelper — DbHelper never calls controllers.
3. **GetX Controllers** hold `RxList` / `Rx` observable state. When a CRUD operation completes via DbHelper, the controller refreshes its observable list. The UI rebuilds reactively via `Obx()`.
4. **Views** use `Get.find<Controller>()` to access controllers. They never touch DbHelper directly.
5. **PdfGenerator** is a stateless utility class. It receives an `InvoiceModel` (and optionally a `PaketModel`) as function parameters and returns a `pw.Document`. No state, no side effects.

> [!IMPORTANT]
> **Key rule:** Data flows **downward** (DB → Controller → UI). User actions flow **upward** (UI calls Controller method → Controller calls DbHelper → DbHelper writes to SQLite → Controller refreshes Rx state → UI rebuilds).

---

## 2. Database Schema Reference

| Table | Columns | Notes |
|---|---|---|
| `master_paket` | `id` INTEGER PK AUTOINCREMENT, `nama_paket` TEXT, `harga_dasar` INTEGER, `deskripsi` TEXT | Seed data inserted on first launch |
| `acara_invoice` | `id` INTEGER PK AUTOINCREMENT, `nama_pengantin` TEXT, `tanggal_acara` TEXT (ISO 8601), `paket_id` INTEGER FK → master_paket.id, `total_biaya` INTEGER, `nominal_dp` INTEGER, `sisa_tagihan` INTEGER, `status_pembayaran` TEXT (`'belum_lunas'` / `'lunas'`) | `sisa_tagihan` is computed: `total_biaya - nominal_dp` |
| `buku_tamu` | `id` INTEGER PK AUTOINCREMENT, `acara_id` INTEGER FK → acara_invoice.id, `nama_tamu` TEXT, `waktu_kehadiran` TEXT (ISO 8601) | Timestamps auto-filled on insert |

---

## 3. Phase Breakdown

---

### Phase 1: Models & Database CRUD

**Goal:** Establish the data foundation. After this phase, all CRUD operations can be verified via unit-style print statements.

#### [MODIFY] [paket_model.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/models/paket_model.dart)
- Define `PaketModel` class with fields: `id`, `namaPaket`, `hargaDasar`, `deskripsi`
- Implement `PaketModel.fromMap(Map<String, dynamic>)` factory constructor
- Implement `Map<String, dynamic> toMap()` method
- Override `toString()` for debug logging

#### [MODIFY] [invoice_model.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/models/invoice_model.dart)
- Define `InvoiceModel` class with fields: `id`, `namaPengantin`, `tanggalAcara` (DateTime), `paketId`, `totalBiaya`, `nominalDp`, `sisaTagihan`, `statusPembayaran`
- `fromMap` / `toMap` with date serialization (ISO 8601 string ↔ DateTime)
- Computed getter: `bool get isLunas => statusPembayaran == 'lunas';`

#### [MODIFY] [tamu_model.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/models/tamu_model.dart)
- Define `TamuModel` class with fields: `id`, `acaraId`, `namaTamu`, `waktuKehadiran` (DateTime)
- `fromMap` / `toMap` with DateTime serialization

#### [MODIFY] [db_helper.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/database/db_helper.dart)
- Implement singleton pattern via `DbHelper._internal()` + `static final instance`
- `initDb()`: open database, create tables via `onCreate`, set version to 1
- Seed `master_paket` with default WO packages on first creation (3–4 sample rows)
- CRUD for `master_paket`: `getPaketList()`, `getPaketById(int id)`
- CRUD for `acara_invoice`: `insertInvoice()`, `getInvoiceList()`, `getInvoiceById()`, `updateInvoice()`, `deleteInvoice()`
- CRUD for `buku_tamu`: `insertTamu()`, `getTamuByAcaraId(int acaraId)`, `deleteTamu()`, `getTamuCount(int acaraId)`

---

### Phase 2: GetX Controllers & Core Logic

**Goal:** Wire up reactive state management. After this phase, controllers can be tested by calling their methods and observing Rx changes.

#### [MODIFY] [invoice_controller.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/controllers/invoice_controller.dart)
- Extend `GetxController`
- `RxList<InvoiceModel> invoiceList` — observable list of all invoices
- `RxList<PaketModel> paketList` — observable list of all packages
- `Rx<PaketModel?> selectedPaket` — currently selected package in form
- `onInit()`: call `loadPaketList()` and `loadInvoiceList()`
- `loadPaketList()`: fetch from DbHelper → assign to `paketList`
- `loadInvoiceList()`: fetch from DbHelper → assign to `invoiceList`
- `createInvoice(...)`: validate, compute `sisaTagihan = totalBiaya - nominalDp`, set `statusPembayaran`, call DbHelper insert, then reload list
- `updateInvoice(...)`: update existing record, reload list
- `deleteInvoice(int id)`: delete, reload list
- `getPaketById(int id)`: helper to resolve paket name for display

#### [MODIFY] [tamu_controller.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/controllers/tamu_controller.dart)
- Extend `GetxController`
- `RxList<TamuModel> tamuList` — observable list of guests for current event
- `RxInt currentAcaraId` — tracks which event's guest book is open
- `loadTamu(int acaraId)`: fetch from DbHelper by acaraId → assign to `tamuList`
- `addTamu(String nama, int acaraId)`: insert with `DateTime.now()` as `waktuKehadiran`, reload
- `deleteTamu(int id)`: remove guest, reload

#### [MODIFY] [main.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/main.dart)
- Initialize `DbHelper` in `main()` before `runApp` (await `DbHelper.instance.initDb()`)
- Register `InvoiceController` via `Get.put()` as a permanent binding so it survives navigation
- Add GetX route definitions (named routes) for `FormInvoicePage` and `BukuTamuPage`

---

### Phase 3: UI — Dashboard, Forms & Guest Book

**Goal:** Build all screens. After this phase, the app is fully functional end-to-end (minus PDF).

#### [MODIFY] [home_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/home_page.dart)
- Dashboard with two sections:
  - **Card summary** at top: total invoices count, total belum lunas, total lunas (read from `InvoiceController`)
  - **ListView** of all invoices, each as a `Card` showing: nama_pengantin, tanggal_acara, nama_paket, status_pembayaran (color-coded chip: red for belum_lunas, green for lunas)
- FAB → navigate to `FormInvoicePage` (create mode)
- Tap card → navigate to `FormInvoicePage` (edit/view mode, passing invoice id)
- Swipe-to-delete with confirmation dialog
- Each card has an icon button row: "Buku Tamu" icon → navigate to `BukuTamuPage`, "PDF" icon → generate & preview PDF

#### [MODIFY] [form_invoice_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/form_invoice_page.dart)
- Dual-mode form: **Create** (empty fields) and **Edit** (pre-filled from existing InvoiceModel)
- Form fields:
  - `nama_pengantin` — TextFormField with validation (required)
  - `tanggal_acara` — DatePicker trigger field
  - `paket_id` — DropdownButtonFormField populated from `InvoiceController.paketList`
  - `total_biaya` — auto-filled from selected paket's `harga_dasar`, but editable (for custom add-ons)
  - `nominal_dp` — TextFormField (number input), with validation (must not exceed total)
  - `sisa_tagihan` — auto-computed, displayed as read-only field
  - `status_pembayaran` — auto-set: if `sisa_tagihan == 0` → lunas, else belum_lunas. Also has a manual toggle switch.
- Save button → calls controller's `createInvoice()` or `updateInvoice()`, then `Get.back()`

#### [MODIFY] [buku_tamu_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/buku_tamu_page.dart)
- Receives `acaraId` and `namaPengantin` via `Get.arguments`
- Top section: event info header (nama pengantin, tanggal acara, guest count badge)
- Quick-add bar at top: `TextField` + "Tambah" button → calls `TamuController.addTamu()`
- `Obx` wrapped `ListView.builder` showing all guests:
  - Guest name + timestamp (formatted as "HH:mm, dd MMM yyyy")
  - Swipe-to-delete
- Lazy-init `TamuController` via `Get.put()` inside this page since it's scoped to event context

---

### Phase 4: PDF Generation Module

**Goal:** Generate a professional invoice PDF that can be previewed and shared/saved.

#### [MODIFY] [pdf_generator.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/utils/pdf_generator.dart)
- Pure utility class, all static methods
- `static Future<pw.Document> generateInvoice(InvoiceModel invoice, PaketModel paket)`:
  - Page size: A4
  - Layout structure:
    - **Header**: Company name "NPT Wedding Organizer", address placeholder, logo placeholder area
    - **Invoice details table**: Nomor Invoice (#INV-{id}), tanggal, nama pengantin
    - **Package breakdown table**: Nama paket, harga dasar, total biaya
    - **Payment summary**: Total Biaya, DP dibayar, Sisa Tagihan, Status (bold + colored)
    - **Footer**: "Terima kasih telah mempercayakan acara Anda kepada kami"
  - Use `pw.Table`, `pw.Container`, `pw.Column` from the `pdf` package
- Integrate with `printing` package for preview:
  - From `home_page.dart`, call `PdfGenerator.generateInvoice()` → pass to `Printing.layoutPdf()` for system print/share dialog
  - Or use `Printing.sharePdf()` for quick sharing

#### [MODIFY] [home_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/home_page.dart) (Phase 4 update)
- Wire up the PDF icon button on each invoice card to call `PdfGenerator` and open the print preview

---

## 4. Potential Technical Hurdles

### 4.1 SQLite Initialization Race Condition
| Risk | `Get.put(InvoiceController())` runs `onInit()` before `DbHelper.initDb()` completes |
|---|---|
| **Solution** | Make `main()` async. Await `DbHelper.instance.initDb()` **before** `runApp()`. This guarantees the DB is ready before any controller tries to query it. |

### 4.2 GetX Reactive List Not Rebuilding
| Risk | Mutating an `RxList` in-place (e.g., `.add()`, `.removeAt()`) sometimes doesn't trigger `Obx` rebuild if done incorrectly |
|---|---|
| **Solution** | Always **reassign** the entire list: `invoiceList.value = await dbHelper.getInvoiceList()` rather than manually adding/removing items. This guarantees a full reactive refresh. |

### 4.3 PDF Layout Precision
| Risk | The `pdf` package uses its own widget tree (`pw.Widget`), not Flutter widgets. Alignment, font sizing, and table column widths behave differently. |
|---|---|
| **Solution** | Use `pw.Table.fromTextArray()` for simple table layouts. For the header, use `pw.Row` with `pw.Expanded`. Test PDF output on A4 explicitly. Keep layout simple — no images in v1 to avoid asset-loading complexity. |

### 4.4 Date Serialization Mismatch
| Risk | SQLite stores dates as TEXT. Inconsistent formatting between `DateTime.toIso8601String()` and `DateTime.parse()` can cause crashes. |
|---|---|
| **Solution** | Standardize: always store as `DateTime.toIso8601String()` and always parse with `DateTime.parse()`. Handle this exclusively inside `fromMap()` / `toMap()` so the rest of the app only sees `DateTime` objects. |

### 4.5 Buku Tamu Page — Controller Lifecycle
| Risk | `TamuController` is scoped to a specific `acaraId`. If we use a global singleton, switching between events will show stale data. |
|---|---|
| **Solution** | Use `Get.put(TamuController(), tag: 'tamu_$acaraId')` or simply re-initialize the controller on each page visit. Call `loadTamu(acaraId)` in the page's `initState` or via the controller's `onInit`. When leaving the page, the controller is auto-disposed by GetX if not marked permanent. |

### 4.6 Large Guest List Performance
| Risk | On a busy wedding day, 300+ guests could be added. `ListView.builder` handles this fine, but re-querying the DB on every insert is wasteful. |
|---|---|
| **Solution** | After `insertTamu()`, optimistically add to the local `RxList` immediately, then do a background full-reload for consistency. For v1, a simple full-reload after each insert is acceptable and simpler to maintain. |

---

## 5. Verification Plan

### Automated / Dev Verification
- After Phase 1: Call each DbHelper CRUD method from `main()` with debug prints to verify insert/read/update/delete work correctly
- After Phase 2: Verify controller Rx state updates by adding temporary `ever()` listeners that print to console
- After Phase 3: Full manual walkthrough — create invoice, edit, delete, add guests, verify data persists across app restart
- After Phase 4: Generate PDF, verify layout in print preview, test share/save

### Manual Verification
- Run the app on Android emulator or physical device
- Create 2–3 test invoices with different paket selections
- Verify `sisa_tagihan` auto-computes correctly
- Open Buku Tamu, add 5+ guests, verify timestamp accuracy
- Generate PDF and verify all data renders correctly on A4 layout
- Kill and restart app — verify all data persists (SQLite)

---

## 6. Execution Order Summary

| Phase | Focus | Files Modified | Estimated Effort |
|---|---|---|---|
| **Phase 1** | Models + DB | `paket_model.dart`, `invoice_model.dart`, `tamu_model.dart`, `db_helper.dart` | Foundation |
| **Phase 2** | Controllers | `invoice_controller.dart`, `tamu_controller.dart`, `main.dart` | Logic layer |
| **Phase 3** | UI Screens | `home_page.dart`, `form_invoice_page.dart`, `buku_tamu_page.dart` | Visual layer |
| **Phase 4** | PDF | `pdf_generator.dart`, `home_page.dart` (wiring) | Output module |
