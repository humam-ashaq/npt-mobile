# NPT Mobile — Mini ERP Pivot: Implementation Plan

## 0. What We're Replacing

The current MVP has 3 flat tables (`master_paket`, `acara_invoice`, `buku_tamu`) and 2 controllers. The pivot replaces this **entirely** with a normalized 7-table relational schema, 5 domain controllers, and a multi-tab UI architecture.

> [!CAUTION]
> This is a **destructive migration**. The old database schema is incompatible with the new one. We will bump the SQLite database version from `1` to `2` and use `onUpgrade` to `DROP` all old tables and recreate from scratch. Any test data from the MVP will be lost. This is acceptable for a development pivot.

---

## 1. Architecture & Relational State Flow

```mermaid
graph TD
    subgraph "Layer 1: SQLite (7 Tables)"
        MK["master_klien"]
        MV["master_vendor"]
        MI["master_item"]
        A["acara"]
        ADI["acara_detail_item"]
        RT["riwayat_termin"]
        BT["buku_tamu"]
    end

    subgraph "Layer 2: GetX Controllers"
        KC["KlienController"]
        VC["VendorController"]
        IC["ItemController"]
        AC["AcaraController"]
        TC["TamuController"]
    end

    subgraph "Layer 3: UI Views"
        DP["DashboardPage (Home)"]
        KP["KlienPage (Master)"]
        VP["VendorPage (Master)"]
        IP["ItemPage (Master)"]
        AP["AcaraFormPage"]
        AD["AcaraDetailPage (Items + Termin)"]
        BP["BukuTamuPage"]
    end

    MK --> KC
    MV --> VC
    MI --> IC
    MV --> IC
    A --> AC
    ADI --> AC
    RT --> AC
    BT --> TC
    KC --> DP & AP
    VC --> VP
    IC --> AP & AD
    AC --> DP & AP & AD
    TC --> BP
```

### Cross-Controller Reactive Communication

The critical design question: **When a `riwayat_termin` row is inserted, how does `acara.status_lunas` automatically update?**

**Answer: Single-owner recalculation within `AcaraController`.**

The `AcaraController` owns all logic for `acara`, `acara_detail_item`, and `riwayat_termin`. The flow is:

1. `AcaraController.addTermin(acaraId, nominal, keterangan)` is called from the UI.
2. Inside this method, after `DbHelper.insertTermin()`, the controller calls `_recalculateStatus(acaraId)`.
3. `_recalculateStatus` runs:
   - `SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = ?` → `totalDibayar`
   - `SELECT total_biaya FROM acara WHERE id = ?` → `totalBiaya`
   - If `totalDibayar >= totalBiaya` → update `status_lunas = 1` in `acara`
   - Else → `status_lunas = 0`
4. After recalculation, `loadAcaraList()` refreshes the `RxList`, and all `Obx()` widgets on the Dashboard and Detail pages rebuild automatically.

> [!IMPORTANT]
> **No inter-controller coupling.** `AcaraController` does NOT call `KlienController` or `ItemController`. If the Dashboard needs to display the client name alongside an event, it will resolve it by either (a) performing a SQL `JOIN` inside `DbHelper`, or (b) looking up from `KlienController.klienList` which is loaded globally. Option (a) is preferred for the list view. Option (b) is acceptable for forms/dropdowns.

### Data Flow Rules

| Principle | Implementation |
|---|---|
| Data flows DOWN (DB → Controller → UI) | Controllers fetch from `DbHelper`, UI reads from `RxList` via `Obx()` |
| Actions flow UP (UI → Controller → DB) | UI calls controller method → controller writes to SQLite → controller reloads `RxList` |
| No context coupling | Controllers never reference `BuildContext`. Views never access `DbHelper` directly. |
| FK resolution | `DbHelper` provides `JOIN`-based query methods for list views. Controllers provide ID-lookup helpers for forms. |

---

## 2. Normalized Database Schema (v2)

| # | Table | Columns | Relationships |
|---|---|---|---|
| 1 | `master_klien` | `id` PK, `nama_pria` TEXT, `nama_wanita` TEXT, `kontak` TEXT | Parent of `acara` |
| 2 | `master_vendor` | `id` PK, `nama_vendor` TEXT, `kategori` TEXT | Parent of `master_item` |
| 3 | `master_item` | `id` PK, `vendor_id` FK→master_vendor, `nama_item` TEXT, `harga_dasar` INTEGER | Child of vendor, used in `acara_detail_item` |
| 4 | `acara` | `id` PK, `klien_id` FK→master_klien, `tanggal_acara` TEXT, `total_biaya` INTEGER (computed), `status_lunas` INTEGER (0/1) | Core event entity |
| 5 | `acara_detail_item` | `id` PK, `acara_id` FK→acara, `item_id` FK→master_item, `harga_deal` INTEGER | M:N junction (event ↔ items) |
| 6 | `riwayat_termin` | `id` PK, `acara_id` FK→acara, `nominal` INTEGER, `tanggal_bayar` TEXT, `keterangan` TEXT | Sequential installments |
| 7 | `buku_tamu` | `id` PK, `acara_id` FK→acara, `nama_tamu` TEXT, `waktu_hadir` TEXT (NULL = belum hadir) | Pre-loaded guests, check-in via tap |

### FK Enforcement & Cascade Strategy

```sql
-- Must be executed on every connection
PRAGMA foreign_keys = ON;
```

| Parent Table | Child Table | On Delete Strategy | Reasoning |
|---|---|---|---|
| `master_vendor` | `master_item` | `RESTRICT` | Cannot delete a vendor that has items. User must reassign/delete items first. |
| `master_item` | `acara_detail_item` | `RESTRICT` | Cannot delete an item currently assigned to an active event. Preserves invoice integrity. |
| `master_klien` | `acara` | `RESTRICT` | Cannot delete a client with existing events. |
| `acara` | `acara_detail_item` | `CASCADE` | Deleting an event removes all its item assignments. |
| `acara` | `riwayat_termin` | `CASCADE` | Deleting an event removes all its payment history. |
| `acara` | `buku_tamu` | `CASCADE` | Deleting an event removes its guest list. |

---

## 3. Phase Breakdown

---

### Phase 1: Database Migration & New Models

**Goal:** Replace the entire data layer. After this phase, `DbHelper` is fully rewritten and all 7 models exist with complete serialization.

#### [MODIFY] [db_helper.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/database/db_helper.dart) — Complete Rewrite
- Bump database version from `1` to `2`
- Add `onUpgrade` callback: `DROP TABLE IF EXISTS` for all old tables, then call `_onCreateV2(db)`
- Enable `PRAGMA foreign_keys = ON` via `onConfigure` callback
- `_onCreateV2`: Create all 7 tables with FK constraints and `ON DELETE` clauses
- Seed `master_vendor` and `master_item` with sample WO vendor/item data
- Implement full CRUD methods for all 7 tables
- Add JOIN query: `getAcaraListWithKlien()` — returns acara rows enriched with client names
- Add aggregation query: `getTotalDibayar(int acaraId)` — `SUM(nominal)` from `riwayat_termin`
- Add search query: `searchTamu(int acaraId, String query)` — `WHERE nama_tamu LIKE ?`

#### [DELETE] [paket_model.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/models/paket_model.dart) — Replaced by `master_item` + `master_vendor`
#### [DELETE] [invoice_model.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/models/invoice_model.dart) — Replaced by `acara` + `acara_detail_item` + `riwayat_termin`

#### [NEW] `lib/models/klien_model.dart`
- Fields: `id`, `namaPria`, `namaWanita`, `kontak`
- `fromMap()`, `toMap()`, `toString()`
- Computed getter: `String get displayName => '$namaPria & $namaWanita'`

#### [NEW] `lib/models/vendor_model.dart`
- Fields: `id`, `namaVendor`, `kategori`
- `fromMap()`, `toMap()`

#### [NEW] `lib/models/item_model.dart`
- Fields: `id`, `vendorId`, `namaItem`, `hargaDasar`
- `fromMap()`, `toMap()`

#### [NEW] `lib/models/acara_model.dart`
- Fields: `id`, `klienId`, `tanggalAcara` (DateTime), `totalBiaya`, `statusLunas` (bool mapped from int)
- `fromMap()`, `toMap()`
- Computed getter: `bool get isLunas => statusLunas`

#### [NEW] `lib/models/acara_detail_item_model.dart`
- Fields: `id`, `acaraId`, `itemId`, `hargaDeal`
- `fromMap()`, `toMap()`

#### [NEW] `lib/models/termin_model.dart`
- Fields: `id`, `acaraId`, `nominal`, `tanggalBayar` (DateTime), `keterangan`
- `fromMap()`, `toMap()`

#### [MODIFY] [tamu_model.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/models/tamu_model.dart) — Schema Change
- Rename `waktuKehadiran` → `waktuHadir`
- Make `waktuHadir` **nullable** (`DateTime?`). `null` means the guest is pre-loaded but hasn't arrived yet.
- `fromMap` must handle `null` parsing for `waktu_hadir`

---

### Phase 2: Master Data Controllers & UI

**Goal:** Full CRUD management screens for Client, Vendor, and Item master data. After this phase, users can populate the system's reference data.

#### [NEW] `lib/controllers/klien_controller.dart`
- `RxList<KlienModel> klienList`
- CRUD: `loadKlienList()`, `addKlien(...)`, `updateKlien(...)`, `deleteKlien(id)` (catches FK violation if events exist)

#### [NEW] `lib/controllers/vendor_controller.dart`
- `RxList<VendorModel> vendorList`
- CRUD: `loadVendorList()`, `addVendor(...)`, `updateVendor(...)`, `deleteVendor(id)` (catches FK violation if items exist)

#### [NEW] `lib/controllers/item_controller.dart`
- `RxList<ItemModel> itemList`
- CRUD: `loadItemList()`, `addItem(...)`, `updateItem(...)`, `deleteItem(id)` (catches FK violation if assigned to events)
- Filter method: `getItemsByVendor(int vendorId)`

#### [DELETE] [invoice_controller.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/controllers/invoice_controller.dart) — Replaced by `AcaraController` in Phase 3

#### [NEW] `lib/views/master_data_page.dart` — Tab-based master data hub
- `DefaultTabController` with 3 tabs: **Klien**, **Vendor**, **Item**
- Each tab contains a `ListView` + FAB pattern
- FAB opens a bottom sheet or dialog form for Add/Edit
- Long-press or swipe for Delete with FK violation error handling (show `SnackBar` if RESTRICT blocks delete)

#### [MODIFY] [main.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/main.dart)
- Remove old `InvoiceController` injection
- Add `Get.put()` for `KlienController`, `VendorController`, `ItemController` (all permanent)
- Update route table: add `/master-data` route
- Temporarily point `/` to a new placeholder `HomePage` or directly to `master_data_page`

---

### Phase 3: Event, Detail Items & Termin Logic

**Goal:** The core ERP flow — create an event for a client, assign service items with negotiated prices, and record sequential installment payments. `total_biaya` is computed from the sum of `harga_deal` in `acara_detail_item`. `status_lunas` is derived from comparing total payments against `total_biaya`.

#### [NEW] `lib/controllers/acara_controller.dart`
- `RxList<Map<String, dynamic>> acaraListJoined` — enriched list from JOIN query (includes client name)
- `RxList<AcaraDetailItemModel> currentDetailItems` — items for the currently viewed event
- `RxList<TerminModel> currentTerminList` — payment records for the currently viewed event
- `Rx<int> totalDibayar` — sum of termin payments
- Methods:
  - `loadAcaraList()` — calls `DbHelper.getAcaraListWithKlien()`
  - `createAcara(klienId, tanggalAcara)` — inserts event with `total_biaya = 0, status_lunas = 0`
  - `addItemToAcara(acaraId, itemId, hargaDeal)` — inserts into `acara_detail_item`, then `_recalculateTotalBiaya(acaraId)`
  - `removeItemFromAcara(detailId, acaraId)` — deletes from `acara_detail_item`, then `_recalculateTotalBiaya(acaraId)`
  - `_recalculateTotalBiaya(acaraId)` — `SUM(harga_deal)` from `acara_detail_item` → update `acara.total_biaya`
  - `addTermin(acaraId, nominal, keterangan)` — inserts into `riwayat_termin` with `DateTime.now()`, then `_recalculateStatus(acaraId)`
  - `_recalculateStatus(acaraId)` — compare `SUM(riwayat_termin.nominal)` vs `acara.total_biaya` → update `status_lunas`
  - `deleteAcara(id)` — cascading delete handled by SQLite FK `ON DELETE CASCADE`

#### [NEW] `lib/views/dashboard_page.dart` — Replaces old `home_page.dart`
- Summary cards: Total Events, Lunas, Belum Lunas
- `ListView` of events showing: Client name (from JOIN), date, total_biaya, status badge
- Tap → navigate to `AcaraDetailPage`
- FAB → navigate to `AcaraFormPage`
- Bottom navigation or Drawer with: Dashboard, Master Data, (future settings)

#### [NEW] `lib/views/acara_form_page.dart` — Create/Edit Event
- Dropdown for selecting `KlienModel` from `KlienController.klienList`
- DatePicker for `tanggal_acara`
- Save creates an `acara` row with `total_biaya = 0`

#### [NEW] `lib/views/acara_detail_page.dart` — The Event Detail Hub
- **Header Section:** Client name, event date, total biaya, status badge
- **Tab 1 — Detail Item:** List of assigned service items with `harga_deal`. Add button opens a dialog/bottom sheet to pick from `ItemController.itemList` and enter a negotiated price. Swipe to remove.
- **Tab 2 — Riwayat Termin:** Sequential payment list (date, nominal, keterangan). Add button for new payment. Shows running total vs. total_biaya with a progress bar.
- **Tab 3 — Quick links:** Button to open Buku Tamu, Button to generate PDF

#### [DELETE] [home_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/home_page.dart) — Replaced by `dashboard_page.dart`
#### [DELETE] [form_invoice_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/form_invoice_page.dart) — Replaced by `acara_form_page.dart` + `acara_detail_page.dart`

#### [MODIFY] `lib/utils/pdf_generator.dart`
- Update `generateInvoice` signature to accept the new models: `AcaraModel`, `KlienModel`, `List<AcaraDetailItemModel>`, `List<TerminModel>`
- Update service table to render multiple items (one row per `acara_detail_item` with `nama_item` and `harga_deal`)
- Update payment summary to show a breakdown of all termin payments

#### [MODIFY] [main.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/main.dart)
- Add `Get.put(AcaraController(), permanent: true)`
- Update routes: `/`, `/master-data`, `/acara-form`, `/acara-detail`, `/buku-tamu`
- Set `initialRoute` to `/` pointing to `DashboardPage`

---

### Phase 4: High-Speed Guest Book (Search & Tap)

**Goal:** Redesign the guest book for wedding day speed. Replace the old "type-and-add" flow with a "pre-load + search + tap" pattern. Guests are added in advance. On the day, the operator searches a name and taps to check-in (sets `waktu_hadir = DateTime.now()`).

#### [MODIFY] [tamu_controller.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/controllers/tamu_controller.dart) — Major Rewrite
- `RxList<TamuModel> allTamuList` — full pre-loaded guest list for an event
- `RxList<TamuModel> filteredTamuList` — search-filtered subset (for display)
- `RxString searchQuery` — current search text, drives filtering
- `loadTamu(acaraId)` — fetches all guests for the event
- `filterTamu(String query)` — **in-memory filter** on `allTamuList` (no DB round-trip). Updates `filteredTamuList`.
- `addTamu(nama, acaraId)` — pre-load a guest with `waktu_hadir = null`
- `checkInTamu(int tamuId)` — sets `waktu_hadir = DateTime.now().toIso8601String()`. Updates DB, refreshes list.
- `uncheckInTamu(int tamuId)` — sets `waktu_hadir = null` (undo accidental check-in).
- `deleteTamu(id, acaraId)` — removes a guest from the pre-loaded list
- Computed stats: `int get totalHadir` / `int get totalBelumHadir`

#### [MODIFY] [buku_tamu_page.dart](file:///e:/HUMAM/Kerja/npt-mobile/npt_mobile/lib/views/buku_tamu_page.dart) — Major Rewrite
- **Header:** Event name, date, stats badges (Total / Hadir / Belum Hadir)
- **Search Bar:** Persistent `TextField` at the top. `onChanged` calls `TamuController.filterTamu()` — no debounce needed since filtering is purely in-memory.
- **Guest List:** `Obx()` wrapped `ListView.builder` bound to `filteredTamuList`.
  - Each tile shows: Guest name, status icon (✓ green if `waktuHadir != null`, ○ grey if null)
  - **Tap to check-in:** Single tap toggles check-in status. If `waktuHadir == null` → `checkInTamu()`. If already checked in → show confirmation to undo.
  - Timestamp displayed below name for checked-in guests.
- **Add Guest Button:** Opens a simple bottom sheet for adding new guests to the pre-loaded list (for walk-ins not on the original list).

---

## 4. Potential Technical Hurdles

### 4.1 SQLite Foreign Keys Are OFF by Default
| Risk | `sqflite` does not enable FK enforcement automatically. `RESTRICT` and `CASCADE` will silently do nothing. |
|---|---|
| **Solution** | Use the `onConfigure` callback in `openDatabase` to execute `PRAGMA foreign_keys = ON` on every connection. This is already supported by sqflite. |

### 4.2 RESTRICT Deletes — User Experience
| Risk | If a user tries to delete a Vendor that has Items, or an Item assigned to an event, the `DELETE` will throw a `DatabaseException` due to `RESTRICT`. A raw crash is unacceptable. |
|---|---|
| **Solution** | Wrap all delete operations in the controller with `try/catch`. Catch `DatabaseException` and show a user-friendly `Get.snackbar()` explaining why the delete was blocked (e.g., "Vendor ini masih memiliki item. Hapus item terlebih dahulu."). |

### 4.3 Cross-Controller Reactivity (Cascade Updates)
| Risk | When `AcaraController.addTermin()` updates `status_lunas`, the dashboard's `Obx` might not rebuild if the dashboard reads from a stale copy. |
|---|---|
| **Solution** | After any write that modifies `acara`, always call `loadAcaraList()` to re-fetch the full enriched list. Since the dashboard's `Obx` is bound to `acaraListJoined`, the reassignment (`acaraListJoined.value = ...`) triggers a full rebuild. No inter-controller event bus needed. |

### 4.4 Many-to-Many Junction Table — Preventing Duplicate Assignments
| Risk | A user might accidentally add the same `master_item` to an `acara` twice via the `acara_detail_item` junction table. |
|---|---|
| **Solution** | Add a `UNIQUE(acara_id, item_id)` constraint on `acara_detail_item`. The controller's `addItemToAcara()` should catch the constraint violation and show an error: "Item ini sudah ditambahkan ke acara ini." |

### 4.5 Guest Book Search Performance
| Risk | For large events (500+ guests), a DB query per keystroke is expensive and introduces latency. |
|---|---|
| **Solution** | Load the **entire guest list into memory once** (`allTamuList`). The `filterTamu()` method performs a case-insensitive `.contains()` on the in-memory `List<TamuModel>`. This gives instant, sub-millisecond results with zero DB overhead. The DB is only hit for write operations (check-in, add, delete). |

### 4.6 Database Migration Safety
| Risk | Users upgrading from the MVP (v1) to the ERP (v2) will lose all data since we `DROP` old tables. |
|---|---|
| **Solution** | This is **acceptable during development**. For production, if data migration is ever needed, we would add logic in `onUpgrade` to read old data, transform it, and insert into new tables before dropping old ones. For now, a clean slate is the correct approach. Document this clearly. |

### 4.7 Termin Overpayment
| Risk | A user records more termin payments than the `total_biaya`. E.g., `total_biaya = 50,000,000` but total termin = `55,000,000`. |
|---|---|
| **Solution** | In `AcaraController.addTermin()`, before inserting, check if `currentTotalDibayar + newNominal > totalBiaya`. If so, show a warning dialog: "Nominal melebihi sisa tagihan. Lanjutkan?" Allow the user to proceed (since overpayments/refunds are a real scenario), but still mark `status_lunas = 1` once total paid ≥ total biaya. |

---

## 5. File Inventory — Complete Map

### Files to DELETE (Old MVP)
| File | Reason |
|---|---|
| `models/paket_model.dart` | Replaced by `item_model.dart` + `vendor_model.dart` |
| `models/invoice_model.dart` | Replaced by `acara_model.dart` + `acara_detail_item_model.dart` + `termin_model.dart` |
| `controllers/invoice_controller.dart` | Replaced by `acara_controller.dart` |
| `views/home_page.dart` | Replaced by `dashboard_page.dart` |
| `views/form_invoice_page.dart` | Replaced by `acara_form_page.dart` + `acara_detail_page.dart` |

### Files to CREATE (New ERP)
| File | Phase |
|---|---|
| `models/klien_model.dart` | 1 |
| `models/vendor_model.dart` | 1 |
| `models/item_model.dart` | 1 |
| `models/acara_model.dart` | 1 |
| `models/acara_detail_item_model.dart` | 1 |
| `models/termin_model.dart` | 1 |
| `controllers/klien_controller.dart` | 2 |
| `controllers/vendor_controller.dart` | 2 |
| `controllers/item_controller.dart` | 2 |
| `views/master_data_page.dart` | 2 |
| `controllers/acara_controller.dart` | 3 |
| `views/dashboard_page.dart` | 3 |
| `views/acara_form_page.dart` | 3 |
| `views/acara_detail_page.dart` | 3 |

### Files to MODIFY (Existing, Rewritten)
| File | Phase |
|---|---|
| `database/db_helper.dart` | 1 (complete rewrite) |
| `models/tamu_model.dart` | 1 (nullable `waktuHadir`) |
| `controllers/tamu_controller.dart` | 4 (search & tap rewrite) |
| `views/buku_tamu_page.dart` | 4 (search & tap UI rewrite) |
| `utils/pdf_generator.dart` | 3 (multi-item, multi-termin layout) |
| `main.dart` | 2 & 3 (progressive route + controller updates) |

---

## 6. Execution Order Summary

| Phase | Focus | Key Files | Gate |
|---|---|---|---|
| **Phase 1** | DB Migration + 7 Models | `db_helper.dart` (rewrite), 6 new models, 1 modified model | Verify DB opens, tables created, seed data present |
| **Phase 2** | Master Data CRUD + UI | 3 new controllers, `master_data_page.dart`, `main.dart` | Add/Edit/Delete klien, vendor, item works end-to-end |
| **Phase 3** | Event + Items + Termin | `acara_controller.dart`, 3 new views, `pdf_generator.dart`, `main.dart` | Create event → assign items → pay termin → status auto-updates |
| **Phase 4** | High-Speed Guest Book | `tamu_controller.dart`, `buku_tamu_page.dart` | Pre-load guests → search → tap check-in → stats update |

> [!IMPORTANT]
> **Open Question:** For the Dashboard navigation pattern, do you prefer a **BottomNavigationBar** (Dashboard / Master Data / Settings) or a **Drawer** sidebar? This affects the `main.dart` scaffold structure in Phase 3.
