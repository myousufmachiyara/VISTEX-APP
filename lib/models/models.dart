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

  ChallanLineItem({
    this.purchaseOrderItemId,
    this.productId,
    required this.description,
    required this.expectedQty,
    this.receivedQty = 0,
  });

  factory ChallanLineItem.fromJson(Map<String, dynamic> j) => ChallanLineItem(
        purchaseOrderItemId: j['purchase_order_item_id'],
        productId: j['product_id'],
        description: j['description'] ?? '',
        expectedQty: (j['expected'] as num).toDouble(),
        receivedQty: (j['expected'] as num).toDouble(), // default to full received
      );

  Map<String, String> toJson(int index) => {
      'items[$index][purchase_order_item_id]': purchaseOrderItemId?.toString() ?? '',
      'items[$index][product_id]': productId?.toString() ?? '',
      'items[$index][expected_qty]': expectedQty.toString(),
      'items[$index][received_qty]': receivedQty.toString(),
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
  final String? thumbnail;

  ChallanSummary({
    required this.id,
    required this.challanNo,
    required this.entryType,
    required this.vendorName,
    this.poOrderNo,
    required this.receivedDate,
    required this.status,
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
  final List<String> inchargeNames;
  PoCard({required this.id, required this.orderNo, required this.type, required this.status, required this.orderDate,
      required this.selectable, this.note, required this.inchargeNames});
  factory PoCard.fromJson(Map<String, dynamic> j) => PoCard(
        id: j['id'],
        orderNo: j['order_no'],
        type: j['type'],
        status: j['status'],
        orderDate: j['order_date'],
        selectable: j['selectable'] == true,
        note: j['note'],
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