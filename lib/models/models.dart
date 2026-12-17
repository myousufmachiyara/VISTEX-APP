import 'package:flutter/material.dart';

class VendorOption {
  final int id;
  final String name;
  VendorOption({required this.id, required this.name});
  factory VendorOption.fromJson(Map<String, dynamic> j) => VendorOption(id: j['id'], name: j['name']);
}

class PoOption {
  final int id;
  final String orderNo;
  final String status;
  final bool selectable;
  PoOption({required this.id, required this.orderNo, required this.status, required this.selectable});
  factory PoOption.fromJson(Map<String, dynamic> j) => PoOption(
        id: j['id'],
        orderNo: j['order_no'],
        status: j['status'],
        selectable: j['selectable'] ?? true,
      );
}

class ChallanLineItem {
  final int? purchaseOrderItemId;
  final int? productId;
  final String description;
  double expectedQty;
  double receivedQty;
  final bool graded;
  double qtyA = 0, qtyB = 0, qtyC = 0;
  double? packs;            // bags / packs counted at the gate
  final double? qtyPerPack; // from the PO, when it was ordered in packs
  final String unit;

  ChallanLineItem({
    this.purchaseOrderItemId,
    this.productId,
    required this.description,
    required this.expectedQty,
    this.receivedQty = 0,
    this.graded = false,
    this.qtyPerPack,
    this.unit = '',
  }) {
    if (graded) qtyA = receivedQty;
  }

  void setGrades({double? a, double? b, double? c}) {
    qtyA = a ?? qtyA; qtyB = b ?? qtyB; qtyC = c ?? qtyC;
    receivedQty = qtyA + qtyB + qtyC;
  }

  factory ChallanLineItem.fromJson(Map<String, dynamic> j) => ChallanLineItem(
        purchaseOrderItemId: j['purchase_order_item_id'],
        productId: j['product_id'],
        description: j['description'] ?? '',
        expectedQty: (j['expected'] as num).toDouble(),
        receivedQty: (j['expected'] as num).toDouble(), // default to full received
        graded: j['graded'] == true,
        qtyPerPack: j['qty_per_pack'] == null ? null : (j['qty_per_pack'] as num).toDouble(),
        unit: j['unit'] ?? '',
      )..packs = j['packs'] == null ? null : (j['packs'] as num).toDouble(); // bags pre-filled from the PO

  Map<String, String> toJson(int index) => {
      'items[$index][purchase_order_item_id]': purchaseOrderItemId?.toString() ?? '',
      'items[$index][product_id]': productId?.toString() ?? '',
      'items[$index][expected_qty]': expectedQty.toString(),
      'items[$index][received_qty]': receivedQty.toString(),
      if (packs != null) 'items[$index][packs]': packs.toString(),
      if (graded) ...{
        'items[$index][qty_a]': qtyA.toString(),
        'items[$index][qty_b]': qtyB.toString(),
        'items[$index][qty_c]': qtyC.toString(),
      },
    };
}

class ChallanSummary {
  final int id;
  final String challanNo;
  final String entryType;
  final String vendorName;
  final String? poOrderNo;
  final String receivedDate;
  final String status;
  final String statusLabel;
  final String? thumbnail;

  ChallanSummary({
    required this.id,
    required this.challanNo,
    required this.entryType,
    required this.vendorName,
    this.poOrderNo,
    required this.receivedDate,
    required this.status,
    required this.statusLabel,
    this.thumbnail,
  });

  factory ChallanSummary.fromJson(Map<String, dynamic> j) => ChallanSummary(
        id: j['id'],
        challanNo: j['challan_no'],
        entryType: j['entry_type'],
        vendorName: j['vendor_name'] ?? '',
        poOrderNo: j['po_order_no'],
        receivedDate: j['received_date'],
        status: j['status'],
        statusLabel: (j['status_label'] ?? j['status']).toString(),
        thumbnail: j['thumbnail'],
      );
}

class PoSummary {
  final int id;
  final String orderNo;
  final String type;
  final String status;
  final String vendorName;
  final String? totalAmount;

  PoSummary({
    required this.id,
    required this.orderNo,
    required this.type,
    required this.status,
    required this.vendorName,
    this.totalAmount,
  });

  factory PoSummary.fromJson(Map<String, dynamic> j) => PoSummary(
        id: j['id'],
        orderNo: j['order_no'],
        type: j['type'],
        status: j['status'],
        vendorName: j['vendor_name'] ?? '',
        totalAmount: j['total_amount']?.toString(),
      );
}

class PdcCheque {
  final int id;
  final int sequenceNo;
  final String amount;
  final String status;
  final String? chequeNo;
  final String? bankName;

  PdcCheque({
    required this.id,
    required this.sequenceNo,
    required this.amount,
    required this.status,
    this.chequeNo,
    this.bankName,
  });

  factory PdcCheque.fromJson(Map<String, dynamic> j) => PdcCheque(
        id: j['id'],
        sequenceNo: j['sequence_no'],
        amount: j['amount'].toString(),
        status: j['status'],
        chequeNo: j['cheque_no'],
        bankName: j['bank_name'],
      );
}

class PdcSummary {
  final int id;
  final String pdcNo;
  final String partyName;
  final String amount;
  final String pendingAmount;
  final String dueDate;

  PdcSummary({
    required this.id,
    required this.pdcNo,
    required this.partyName,
    required this.amount,
    required this.pendingAmount,
    required this.dueDate,
  });

  factory PdcSummary.fromJson(Map<String, dynamic> j) => PdcSummary(
        id: j['id'],
        pdcNo: j['pdc_no'],
        partyName: j['party_name'] ?? '',
        amount: j['amount'].toString(),
        pendingAmount: j['pending_amount'].toString(),
        dueDate: j['due_date'],
      );
}

class CategoryOption {
  final int id;
  final String name;
  final String code;
  final int openPoCount;
  final List<String> inchargeNames;
  CategoryOption({required this.id, required this.name, required this.code, required this.openPoCount, required this.inchargeNames});
  factory CategoryOption.fromJson(Map<String, dynamic> j) => CategoryOption(
        id: j['id'],
        name: j['name'],
        code: (j['code'] ?? '').toString(),
        openPoCount: (j['open_po_count'] ?? 0) as int,
        inchargeNames: List<String>.from(j['incharge_names'] ?? const []),
      );
  bool get isPurchasing => code == 'purchasing';
}

class PoCard {
  final int id;
  final String orderNo;
  final String type;
  final String status;
  final String orderDate;
  final bool selectable;
  final String? note;
  final String itemsSummary;
  final List<String> inchargeNames;
  PoCard({required this.id, required this.orderNo, required this.type, required this.status, required this.orderDate,
      required this.selectable, this.note, required this.inchargeNames, this.itemsSummary = ''});
  factory PoCard.fromJson(Map<String, dynamic> j) => PoCard(
        id: j['id'],
        orderNo: j['order_no'],
        type: j['type'],
        status: j['status'],
        orderDate: j['order_date'],
        selectable: j['selectable'] == true,
        note: j['note'],
        itemsSummary: j['items_summary'] ?? '',
        inchargeNames: List<String>.from(j['incharge_names'] ?? const []),
      );
}

class VendorPoGroup {
  final int vendorId;
  final String vendorName;
  final List<PoCard> pos;
  VendorPoGroup({required this.vendorId, required this.vendorName, required this.pos});
  factory VendorPoGroup.fromJson(Map<String, dynamic> j) => VendorPoGroup(
        vendorId: j['vendor_id'],
        vendorName: j['vendor_name'] ?? '',
        pos: (j['pos'] as List).map((e) => PoCard.fromJson(e)).toList(),
      );
}

/// Optional vehicle / driver details captured at the gate.
class TransportDetails {
  final String vehicleNo;
  final String driverName;
  final String driverContact;
  const TransportDetails({this.vehicleNo = '', this.driverName = '', this.driverContact = ''});

  factory TransportDetails.fromJson(Map<String, dynamic> j) => TransportDetails(
        vehicleNo: (j['vehicle_no'] ?? '').toString(),
        driverName: (j['driver_name'] ?? '').toString(),
        driverContact: (j['driver_contact'] ?? '').toString(),
      );

  bool get isEmpty => vehicleNo.trim().isEmpty && driverName.trim().isEmpty && driverContact.trim().isEmpty;

  // Always sent (even blank) so clearing a field on edit is saved.
  Map<String, String> toFields() => {
        'vehicle_no': vehicleNo.trim().toUpperCase(),
        'driver_name': driverName.trim(),
        'driver_contact': driverContact.trim(),
      };
}

class DirectItem {
  String name;
  double qty;
  String unit;
  double rate;
  DirectItem({required this.name, required this.qty, required this.unit, required this.rate});
  double get amount => qty * rate;
  Map<String, String> toFields(int i) => {
        'items[$i][description]': name,
        'items[$i][quantity]': qty.toString(),
        'items[$i][unit]': unit,
        'items[$i][unit_price]': rate.toString(),
      };
}

// ── Incharge inspection ─────────────────────────────────────────────

double _d(dynamic v) => v == null ? 0 : (v as num).toDouble();

Color challanStatusColor(String status) {
  switch (status) {
    case 'Accepted':
    case 'Processed':
      return const Color(0xFF2E7D32);
    case 'AcceptedWithObjection':
      return const Color(0xFFEF6C00);
    case 'AwaitingAmendment':
      return const Color(0xFF0277BD);
    case 'Rejected':
      return const Color(0xFFC62828);
    default:
      return const Color(0xFF546E7A);
  }
}

class PendingReview {
  final int id;
  final String challanNo;
  final String poOrderNo;
  final String poType;
  final String vendorName;
  final String categoryName;
  final String receivedDate;
  final String receivedBy;
  final bool hasObjection;
  final String? thumbnail;

  PendingReview({
    required this.id,
    required this.challanNo,
    required this.poOrderNo,
    required this.poType,
    required this.vendorName,
    required this.categoryName,
    required this.receivedDate,
    required this.receivedBy,
    required this.hasObjection,
    this.thumbnail,
  });

  factory PendingReview.fromJson(Map<String, dynamic> j) => PendingReview(
        id: j['id'],
        challanNo: j['challan_no'] ?? '',
        poOrderNo: j['po_order_no'] ?? '',
        poType: j['po_type'] ?? '',
        vendorName: j['vendor_name'] ?? '',
        categoryName: j['category_name'] ?? '',
        receivedDate: j['received_date'] ?? '',
        receivedBy: j['received_by'] ?? '',
        hasObjection: j['has_objection'] == true,
        thumbnail: j['thumbnail'],
      );
}

/// One PO line on the inspection screen. The incharge edits
/// acceptedQty / rejectedQty (and, for an amendment, newQuantity / newRate).
class ReviewLine {
  final int? purchaseOrderItemId;
  final String description;
  final String unit;
  final double orderedQty;
  final double alreadyReceived;
  final double outstanding;
  final double gateQty;
  final double rate;
  double acceptedQty;
  double rejectedQty;
  double? newQuantity;
  double? newRate;
  String note;
  // Processed fabric (Processing PO): accepted is counted as A / B / C quality
  bool graded;
  double? gatePacks;
  double gateA, gateB, gateC;
  double qtyA, qtyB, qtyC;

  ReviewLine({
    this.purchaseOrderItemId,
    required this.description,
    required this.unit,
    required this.orderedQty,
    required this.alreadyReceived,
    required this.outstanding,
    required this.gateQty,
    required this.rate,
    required this.acceptedQty,
    required this.rejectedQty,
    this.newQuantity,
    this.newRate,
    this.note = '',
    this.graded = false,
    this.gateA = 0, this.gateB = 0, this.gateC = 0,
    this.qtyA = 0, this.qtyB = 0, this.qtyC = 0,
  });

  factory ReviewLine.fromJson(Map<String, dynamic> j, {bool graded = false}) {
    final l = ReviewLine._fromJson(j);
    l.gatePacks = j['gate_packs'] == null ? null : (j['gate_packs'] as num).toDouble();
    if (graded) {
      l.graded = true;
      l.gateA = _d(j['gate_a']); l.gateB = _d(j['gate_b']); l.gateC = _d(j['gate_c']);
      final hasGrades = l.gateA + l.gateB + l.gateC > 0;
      l.qtyA = hasGrades ? l.gateA : l.gateQty;
      l.qtyB = hasGrades ? l.gateB : 0;
      l.qtyC = hasGrades ? l.gateC : 0;
      l.acceptedQty = l.qtyA + l.qtyB + l.qtyC;
    }
    return l;
  }

  void setGrades({double? a, double? b, double? c}) {
    qtyA = a ?? qtyA; qtyB = b ?? qtyB; qtyC = c ?? qtyC;
    acceptedQty = qtyA + qtyB + qtyC;
  }

  factory ReviewLine._fromJson(Map<String, dynamic> j) => ReviewLine(
        purchaseOrderItemId: j['purchase_order_item_id'],
        description: j['description'] ?? '',
        unit: j['unit'] ?? '',
        orderedQty: _d(j['ordered_qty']),
        alreadyReceived: _d(j['already_received']),
        outstanding: _d(j['outstanding']),
        gateQty: _d(j['gate_qty']),
        rate: _d(j['rate']),
        acceptedQty: _d(j['accepted_qty']),
        rejectedQty: _d(j['rejected_qty']),
      );

  bool get overOutstanding => acceptedQty > outstanding + 0.001;

  Map<String, dynamic> toJson() => {
        'purchase_order_item_id': purchaseOrderItemId,
        'accepted_qty': acceptedQty,
        'rejected_qty': rejectedQty,
        if (graded) ...{'qty_a': qtyA, 'qty_b': qtyB, 'qty_c': qtyC},
        if (newQuantity != null) 'new_quantity': newQuantity,
        if (newRate != null) 'new_rate': newRate,
        if (note.trim().isNotEmpty) 'note': note.trim(),
        'packs': gatePacks, // bags as confirmed by the inspector
      };
}

class ReviewData {
  final Map<String, dynamic> challan;
  final Map<String, dynamic> po;
  final List<ReviewLine> lines;
  final Map<String, String> decisions;
  final List<Map<String, dynamic>> yarnAtMill;

  ReviewData({required this.challan, required this.po, required this.lines, required this.decisions, required this.yarnAtMill, this.extra = const {}});

  bool get isWeaving => po['type'] == 'weaving';
  bool get isProcessing => po['type'] == 'processing';
  double get greigeInProcess => _d(extra['greige_in_process']);
  final Map<String, dynamic> extra;

  factory ReviewData.fromJson(Map<String, dynamic> j) => ReviewData(
        challan: Map<String, dynamic>.from(j['challan'] ?? {}),
        po: Map<String, dynamic>.from(j['po'] ?? {}),
        lines: ((j['lines'] as List?) ?? []).map((e) => ReviewLine.fromJson(Map<String, dynamic>.from(e), graded: j['po']?['type'] == 'processing')).toList(),
        extra: Map<String, dynamic>.from(j['processing'] ?? {}),
        decisions: Map<String, String>.from(j['decisions'] ?? {}),
        yarnAtMill: ((j['weaving']?['yarn_at_mill'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e)).toList(),
      );
}
