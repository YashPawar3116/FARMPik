import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/crop_catalog.dart';
import '../data/maharashtra_locations.dart';

const _blue = Color(0xFF1769AA);
const _blueDark = Color(0xFF104B7C);
const _bluePale = Color(0xFFEAF5FF);
const _ink = Color(0xFF19364D);
const _muted = Color(0xFF637C8F);
const _card = Color(0xFFFFFFFF);

const _statusFilters = [
  'All',
  'Drafts',
  'Published',
  'Offers Received',
  'Partially Fulfilled',
  'Fulfilled',
  'Expired / Cancelled',
];

const _purchasePurposes = [
  'Wholesale',
  'Retail',
  'Processing',
  'Export',
  'Restaurant / Food business',
  'Other',
];

const _units = ['kg', 'quintal', 'tonne'];
const _grades = ['Any', 'A', 'B', 'C'];
const _sizes = ['Any', 'Small', 'Medium', 'Large'];
const _freshness = ['Any', 'Freshly harvested', 'Stored'];
const _priceTypes = [
  'Fixed price',
  'Maximum price',
  'Negotiable',
  'Invite offers',
];
const _deliveryPreferences = ['Buyer pickup', 'Seller delivery', 'Either'];

enum _RequirementStatus {
  draft,
  published,
  partiallyFulfilled,
  fulfilled,
  cancelled,
}

String _statusLabel(_RequirementStatus status) => switch (status) {
  _RequirementStatus.draft => 'Draft',
  _RequirementStatus.published => 'Published',
  _RequirementStatus.partiallyFulfilled => 'Partially Fulfilled',
  _RequirementStatus.fulfilled => 'Fulfilled',
  _RequirementStatus.cancelled => 'Cancelled',
};

class _OfferPreview {
  const _OfferPreview({
    required this.quantity,
    required this.price,
    this.status = 'Pending',
  });

  final String quantity;
  final String price;
  final String status;

  _OfferPreview copyWith({String? status}) => _OfferPreview(
    quantity: quantity,
    price: price,
    status: status ?? this.status,
  );
}

class _RequirementItem {
  const _RequirementItem({
    required this.crop,
    required this.variety,
    required this.quantity,
    required this.unit,
    required this.minimumQuantity,
    required this.partial,
    required this.grade,
    required this.size,
    required this.freshness,
    required this.instructions,
    required this.priceType,
    required this.price,
    required this.priceUnit,
    required this.deliveryAddress,
    required this.deliveryDate,
    this.offers = const [],
  });

  final String crop;
  final String variety;
  final String quantity;
  final String unit;
  final String minimumQuantity;
  final bool partial;
  final String grade;
  final String size;
  final String freshness;
  final String instructions;
  final String priceType;
  final String price;
  final String priceUnit;
  final String deliveryAddress;
  final DateTime? deliveryDate;
  final List<_OfferPreview> offers;

  int get offerCount => offers.length;

  _RequirementItem withOffer(_OfferPreview offer) => _RequirementItem(
    crop: crop,
    variety: variety,
    quantity: quantity,
    unit: unit,
    minimumQuantity: minimumQuantity,
    partial: partial,
    grade: grade,
    size: size,
    freshness: freshness,
    instructions: instructions,
    priceType: priceType,
    price: price,
    priceUnit: priceUnit,
    deliveryAddress: deliveryAddress,
    deliveryDate: deliveryDate,
    offers: [...offers, offer],
  );

  _RequirementItem updateOffer(int index, String status) => _RequirementItem(
    crop: crop,
    variety: variety,
    quantity: quantity,
    unit: unit,
    minimumQuantity: minimumQuantity,
    partial: partial,
    grade: grade,
    size: size,
    freshness: freshness,
    instructions: instructions,
    priceType: priceType,
    price: price,
    priceUnit: priceUnit,
    deliveryAddress: deliveryAddress,
    deliveryDate: deliveryDate,
    offers: [
      for (var i = 0; i < offers.length; i++)
        if (i == index) offers[i].copyWith(status: status) else offers[i],
    ],
  );
}

class _BuyerRequirement {
  const _BuyerRequirement({
    required this.id,
    required this.title,
    required this.purpose,
    required this.items,
    required this.deliveryAddress,
    required this.district,
    required this.pinCode,
    required this.deliveryDate,
    required this.deliveryPreference,
    required this.transport,
    required this.sameDelivery,
    required this.visibility,
    required this.selectedFarmers,
    required this.offerDeadline,
    required this.message,
    required this.attachmentName,
    required this.status,
  });

  final String id;
  final String title;
  final String purpose;
  final List<_RequirementItem> items;
  final String deliveryAddress;
  final String district;
  final String pinCode;
  final DateTime deliveryDate;
  final String deliveryPreference;
  final String transport;
  final bool sameDelivery;
  final String visibility;
  final List<String> selectedFarmers;
  final DateTime offerDeadline;
  final String message;
  final String? attachmentName;
  final _RequirementStatus status;

  int get offerCount => items.fold(0, (total, item) => total + item.offerCount);

  _BuyerRequirement copyWith({
    List<_RequirementItem>? items,
    _RequirementStatus? status,
  }) => _BuyerRequirement(
    id: id,
    title: title,
    purpose: purpose,
    items: items ?? this.items,
    deliveryAddress: deliveryAddress,
    district: district,
    pinCode: pinCode,
    deliveryDate: deliveryDate,
    deliveryPreference: deliveryPreference,
    transport: transport,
    sameDelivery: sameDelivery,
    visibility: visibility,
    selectedFarmers: selectedFarmers,
    offerDeadline: offerDeadline,
    message: message,
    attachmentName: attachmentName,
    status: status ?? this.status,
  );
}

class BuyerRequirementsScreen extends StatefulWidget {
  const BuyerRequirementsScreen({super.key});

  @override
  State<BuyerRequirementsScreen> createState() =>
      _BuyerRequirementsScreenState();
}

class _BuyerRequirementsScreenState extends State<BuyerRequirementsScreen> {
  final List<_BuyerRequirement> _requirements = [];
  String _filter = 'All';
  int _nextId = 1;

  List<_BuyerRequirement> get _visibleRequirements => _requirements
      .where((requirement) {
        final expired =
            (requirement.status == _RequirementStatus.published ||
                requirement.status == _RequirementStatus.partiallyFulfilled) &&
            requirement.offerDeadline.isBefore(DateTime.now());
        return switch (_filter) {
          'Drafts' => requirement.status == _RequirementStatus.draft,
          'Published' =>
            requirement.status == _RequirementStatus.published && !expired,
          'Offers Received' => requirement.offerCount > 0,
          'Partially Fulfilled' =>
            requirement.status == _RequirementStatus.partiallyFulfilled,
          'Fulfilled' => requirement.status == _RequirementStatus.fulfilled,
          'Expired / Cancelled' =>
            expired || requirement.status == _RequirementStatus.cancelled,
          _ => true,
        };
      })
      .toList(growable: false);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F8FC),
    appBar: AppBar(
      backgroundColor: _blueDark,
      foregroundColor: Colors.white,
      title: const Text(
        'Find Buyers',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      elevation: 0,
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 24),
              children: [
                _hero(),
                const SizedBox(height: 13),
                _sessionNotice(),
                const SizedBox(height: 13),
                FilledButton.icon(
                  key: const ValueKey('create-buyer-requirement'),
                  onPressed: _createRequirement,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create Requirement'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
                const SizedBox(height: 21),
                const Text(
                  'Buyer requirements',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _statusFilters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 7),
                    itemBuilder: (context, index) {
                      final filter = _statusFilters[index];
                      return ChoiceChip(
                        label: Text(filter),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                        selectedColor: _blue,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: _filter == filter ? Colors.white : _blueDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(
                          color: _filter == filter
                              ? _blue
                              : const Color(0xFFD4E5F3),
                        ),
                        showCheckmark: false,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (_visibleRequirements.isEmpty)
                  _emptyState()
                else
                  for (final requirement in _visibleRequirements)
                    _requirementCard(requirement),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _hero() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF1769AA), Color(0xFF43A1D8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x25104B7C),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: const Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Find the right produce',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Share what you need with farmers and review offers in one place.',
                style: TextStyle(
                  color: Color(0xFFEAF5FF),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 12),
        CircleAvatar(
          radius: 25,
          backgroundColor: Color(0x33FFFFFF),
          child: Icon(Icons.storefront_outlined, color: Colors.white, size: 28),
        ),
      ],
    ),
  );

  Widget _sessionNotice() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E7),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFEAD59B)),
    ),
    child: const Row(
      children: [
        Icon(Icons.info_outline_rounded, color: Color(0xFF8A6818), size: 19),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'UI preview: requirements and offers stay only while this page is open; they are not published online.',
            style: TextStyle(
              color: Color(0xFF705919),
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _emptyState() => Container(
    padding: const EdgeInsets.fromLTRB(20, 27, 20, 25),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD9E8F3)),
    ),
    child: Column(
      children: [
        const Icon(Icons.inventory_2_outlined, color: _blue, size: 36),
        const SizedBox(height: 8),
        Text(
          _filter == 'All' ? 'No requirements yet' : 'Nothing in $_filter',
          style: const TextStyle(
            color: _ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Create a requirement to describe the crops and quantities you need.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );

  Widget _requirementCard(_BuyerRequirement requirement) {
    final expired =
        (requirement.status == _RequirementStatus.published ||
            requirement.status == _RequirementStatus.partiallyFulfilled) &&
        requirement.offerDeadline.isBefore(DateTime.now());
    final status = expired ? 'Expired' : _statusLabel(requirement.status);
    final statusColor = expired
        ? const Color(0xFF946321)
        : requirement.status == _RequirementStatus.published
        ? const Color(0xFF207348)
        : _blueDark;
    return Card(
      color: _card,
      margin: const EdgeInsets.only(bottom: 11),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFFD9E8F3)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    requirement.title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${requirement.id}  ·  ${requirement.items.length} crop${requirement.items.length == 1 ? '' : 's'}',
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 9),
            for (final item in requirement.items.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${item.crop}: ${item.quantity} ${item.unit}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (requirement.items.length > 3)
              Text(
                '+${requirement.items.length - 3} more crops',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            const SizedBox(height: 7),
            Row(
              children: [
                const Icon(Icons.forum_outlined, color: _blue, size: 16),
                const SizedBox(width: 5),
                Text(
                  '${requirement.offerCount} offers',
                  style: const TextStyle(
                    color: _blueDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.schedule_rounded, color: _muted, size: 15),
                const SizedBox(width: 4),
                Text(
                  'Offers by ${_formatDate(requirement.offerDeadline)}',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
            const Divider(height: 18),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () => _showDetails(requirement),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('View details'),
                ),
                if (requirement.status == _RequirementStatus.draft)
                  TextButton.icon(
                    onPressed: () => _editRequirement(requirement),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit'),
                  ),
                if (requirement.offerCount > 0)
                  TextButton.icon(
                    onPressed: () => _showDetails(requirement),
                    icon: const Icon(Icons.compare_arrows_rounded, size: 17),
                    label: const Text('Review offers'),
                  ),
                if (requirement.status == _RequirementStatus.published ||
                    requirement.status == _RequirementStatus.partiallyFulfilled)
                  TextButton.icon(
                    onPressed: () => _cancelRequirement(requirement),
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('Cancel'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createRequirement() async {
    final result = await Navigator.of(context).push<_BuyerRequirement>(
      MaterialPageRoute<_BuyerRequirement>(
        builder: (_) => const _RequirementEditorScreen(),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _filter = 'All';
        _requirements.insert(0, _withId(result));
      });
    }
  }

  _BuyerRequirement _withId(_BuyerRequirement requirement) => _BuyerRequirement(
    id: 'REQ-${DateTime.now().year}-${(_nextId++).toString().padLeft(4, '0')}',
    title: requirement.title,
    purpose: requirement.purpose,
    items: requirement.items,
    deliveryAddress: requirement.deliveryAddress,
    district: requirement.district,
    pinCode: requirement.pinCode,
    deliveryDate: requirement.deliveryDate,
    deliveryPreference: requirement.deliveryPreference,
    transport: requirement.transport,
    sameDelivery: requirement.sameDelivery,
    visibility: requirement.visibility,
    selectedFarmers: requirement.selectedFarmers,
    offerDeadline: requirement.offerDeadline,
    message: requirement.message,
    attachmentName: requirement.attachmentName,
    status: requirement.status,
  );

  Future<void> _editRequirement(_BuyerRequirement requirement) async {
    final result = await Navigator.of(context).push<_BuyerRequirement>(
      MaterialPageRoute<_BuyerRequirement>(
        builder: (_) => _RequirementEditorScreen(initial: requirement),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _filter = 'All';
      final index = _requirements.indexWhere(
        (item) => item.id == requirement.id,
      );
      if (index >= 0) {
        _requirements[index] = result.copyWith(status: result.status);
      }
    });
  }

  Future<void> _cancelRequirement(_BuyerRequirement requirement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel requirement?'),
        content: const Text('Farmers will no longer be able to respond to it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel requirement'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() {
        final index = _requirements.indexWhere(
          (item) => item.id == requirement.id,
        );
        if (index >= 0) {
          _requirements[index] = requirement.copyWith(
            status: _RequirementStatus.cancelled,
          );
        }
      });
    }
  }

  Future<void> _showDetails(_BuyerRequirement requirement) async {
    final updated = await showModalBottomSheet<_BuyerRequirement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFFF6FAFD),
      builder: (_) => _RequirementDetailsSheet(requirement: requirement),
    );
    if (updated != null && mounted) {
      setState(() {
        _filter = 'All';
        final index = _requirements.indexWhere((item) => item.id == updated.id);
        if (index >= 0) _requirements[index] = updated;
      });
    }
  }
}

class _CropForm {
  _CropForm()
    : variety = TextEditingController(),
      quantity = TextEditingController(),
      minimum = TextEditingController(),
      instructions = TextEditingController(),
      price = TextEditingController(),
      deliveryAddress = TextEditingController();

  _CropForm.fromItem(_RequirementItem item)
    : crop = cropCatalog
          .where((option) => option.name == item.crop)
          .firstOrNull,
      variety = TextEditingController(text: item.variety),
      quantity = TextEditingController(text: item.quantity),
      minimum = TextEditingController(text: item.minimumQuantity),
      instructions = TextEditingController(text: item.instructions),
      price = TextEditingController(text: item.price),
      deliveryAddress = TextEditingController(text: item.deliveryAddress),
      unit = item.unit,
      partial = item.partial,
      grade = item.grade,
      size = item.size,
      freshness = item.freshness,
      priceType = item.priceType,
      priceUnit = item.priceUnit,
      deliveryDate = item.deliveryDate,
      offers = List.of(item.offers);

  CropOption? crop;
  final TextEditingController variety;
  final TextEditingController quantity;
  final TextEditingController minimum;
  final TextEditingController instructions;
  final TextEditingController price;
  final TextEditingController deliveryAddress;
  String unit = 'quintal';
  bool partial = false;
  String grade = 'Any';
  String size = 'Any';
  String freshness = 'Any';
  String priceType = 'Invite offers';
  String priceUnit = 'quintal';
  DateTime? deliveryDate;
  List<_OfferPreview> offers = [];

  void dispose() {
    variety.dispose();
    quantity.dispose();
    minimum.dispose();
    instructions.dispose();
    price.dispose();
    deliveryAddress.dispose();
  }

  _RequirementItem toItem({required String address, required DateTime date}) =>
      _RequirementItem(
        crop: crop!.name,
        variety: variety.text.trim(),
        quantity: quantity.text.trim(),
        unit: unit,
        minimumQuantity: minimum.text.trim(),
        partial: partial,
        grade: grade,
        size: size,
        freshness: freshness,
        instructions: instructions.text.trim(),
        priceType: priceType,
        price: price.text.trim(),
        priceUnit: priceUnit,
        deliveryAddress: address,
        deliveryDate: deliveryDate ?? date,
        offers: offers,
      );
}

class _RequirementEditorScreen extends StatefulWidget {
  const _RequirementEditorScreen({this.initial});

  final _BuyerRequirement? initial;

  @override
  State<_RequirementEditorScreen> createState() =>
      _RequirementEditorScreenState();
}

class _RequirementEditorScreenState extends State<_RequirementEditorScreen> {
  final _title = TextEditingController();
  final _address = TextEditingController();
  final _pin = TextEditingController();
  final _transport = TextEditingController();
  final _message = TextEditingController();
  final _farmerSearch = TextEditingController();
  late final List<_CropForm> _items;
  late String _purpose;
  late String _type;
  late String? _district;
  late String _deliveryPreference;
  late String _visibility;
  late bool _sameDelivery;
  late DateTime? _deliveryDate;
  late DateTime _offerDeadline;
  late String? _attachmentName;
  int _step = 0;
  final Set<String> _selectedFarmers = {};

  static const _steps = [
    'Basics',
    'Crops',
    'Quality',
    'Price',
    'Delivery',
    'Farmers',
    'Deadline',
    'Preview',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _items = initial == null
        ? [_CropForm()]
        : initial.items.map(_CropForm.fromItem).toList();
    _purpose = initial?.purpose ?? _purchasePurposes.first;
    _type = _items.length > 1 ? 'Multiple crops' : 'Single crop';
    _district = initial?.district;
    _deliveryPreference = initial?.deliveryPreference ?? 'Either';
    _visibility = initial?.visibility ?? 'All eligible farmers';
    _sameDelivery = initial?.sameDelivery ?? true;
    _deliveryDate = initial?.deliveryDate;
    _offerDeadline =
        initial?.offerDeadline ?? DateTime.now().add(const Duration(days: 7));
    _attachmentName = initial?.attachmentName;
    _title.text = initial?.title ?? '';
    _address.text = initial?.deliveryAddress ?? '';
    _pin.text = initial?.pinCode ?? '';
    _transport.text = initial?.transport ?? '';
    _message.text = initial?.message ?? '';
    _selectedFarmers.addAll(initial?.selectedFarmers ?? const []);
  }

  @override
  void dispose() {
    _title.dispose();
    _address.dispose();
    _pin.dispose();
    _transport.dispose();
    _message.dispose();
    _farmerSearch.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F8FC),
    appBar: AppBar(
      backgroundColor: _blueDark,
      foregroundColor: Colors.white,
      title: Text(widget.initial == null ? 'Create requirement' : 'Edit draft'),
      elevation: 0,
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          _stepHeader(),
          Expanded(
            child: ListView(
              key: const ValueKey('requirement-editor-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
              children: [
                if (_step < 7) _previewBanner(),
                if (_step < 7) const SizedBox(height: 13),
                _stepContent(),
              ],
            ),
          ),
          _footer(),
        ],
      ),
    ),
  );

  Widget _stepHeader() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Step ${_step + 1} of ${_steps.length} · ${_steps[_step]}',
          style: const TextStyle(
            color: _blueDark,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (_step + 1) / _steps.length,
            minHeight: 6,
            color: _blue,
            backgroundColor: _bluePale,
          ),
        ),
      ],
    ),
  );

  Widget _previewBanner() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E7),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: const Color(0xFFEAD59B)),
    ),
    child: const Text(
      'UI preview only · your draft is kept in this session',
      style: TextStyle(color: Color(0xFF705919), fontSize: 11),
    ),
  );

  Widget _stepContent() => switch (_step) {
    0 => _basicsStep(),
    1 => _cropsStep(),
    2 => _qualityStep(),
    3 => _priceStep(),
    4 => _deliveryStep(),
    5 => _audienceStep(),
    6 => _deadlineStep(),
    _ => _previewStep(),
  };

  Widget _basicsStep() => _sectionCard(
    title: 'What do you need?',
    subtitle: 'A title is optional; we can suggest one from your first crop.',
    children: [
      _textField(
        controller: _title,
        label: 'Requirement title (optional)',
        hint: _suggestedTitle,
      ),
      const SizedBox(height: 13),
      _label('Purchase purpose'),
      const SizedBox(height: 7),
      Wrap(
        spacing: 7,
        runSpacing: 4,
        children: _purchasePurposes
            .map(
              (purpose) => _choice(
                purpose,
                selected: _purpose == purpose,
                onTap: () => setState(() => _purpose = purpose),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 16),
      _label('Requirement type'),
      const SizedBox(height: 7),
      Row(
        children: [
          Expanded(
            child: _selectCard(
              title: 'Single crop',
              subtitle: 'One crop item',
              icon: Icons.eco_outlined,
              selected: _type == 'Single crop',
              onTap: () => _setType('Single crop'),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: _selectCard(
              title: 'Multiple crops',
              subtitle: 'Separate specs per crop',
              icon: Icons.category_outlined,
              selected: _type == 'Multiple crops',
              onTap: () => _setType('Multiple crops'),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _cropsStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _sectionCard(
        title: 'Select your crops',
        subtitle: 'Set a separate quantity and unit for each crop.',
        children: [
          for (var index = 0; index < _items.length; index++)
            _cropQuantityCard(index, _items[index]),
          if (_type == 'Multiple crops')
            OutlinedButton.icon(
              key: const ValueKey('add-another-crop'),
              onPressed: () => setState(() => _items.add(_CropForm())),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Add another crop'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,
                minimumSize: const Size.fromHeight(46),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _cropQuantityCard(int index, _CropForm item) => Container(
    margin: const EdgeInsets.only(bottom: 11),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FBFE),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFD8E8F4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Crop ${index + 1}',
                style: const TextStyle(
                  color: _blueDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (_items.length > 1)
              IconButton(
                tooltip: 'Remove crop',
                onPressed: () => setState(() {
                  _items.removeAt(index).dispose();
                }),
                icon: const Icon(Icons.delete_outline_rounded, color: _muted),
              ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final crop = await _chooseCrop();
            if (crop != null && mounted) setState(() => item.crop = crop);
          },
          icon: const Icon(Icons.search_rounded),
          label: Text(item.crop?.name ?? 'Search and select a crop'),
          style: OutlinedButton.styleFrom(
            foregroundColor: item.crop == null ? _muted : _blueDark,
            alignment: Alignment.centerLeft,
            minimumSize: const Size.fromHeight(46),
          ),
        ),
        const SizedBox(height: 9),
        _textField(
          controller: item.variety,
          label: 'Variety (optional)',
          hint: 'e.g. Red onion',
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _textField(
                controller: item.quantity,
                label: 'Required quantity',
                hint: 'Enter amount',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _dropdown(
                label: 'Unit',
                value: item.unit,
                options: _units,
                onChanged: (value) => setState(() => item.unit = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        _textField(
          controller: item.minimum,
          label: 'Minimum acceptable quantity (optional)',
          hint: 'Leave blank if not applicable',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        Material(
          color: Colors.transparent,
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: _blue,
            title: const Text(
              'Accept partial quantities',
              style: TextStyle(color: _ink, fontSize: 13),
            ),
            value: item.partial,
            onChanged: (value) => setState(() => item.partial = value),
          ),
        ),
      ],
    ),
  );

  Widget _qualityStep() => _sectionCard(
    title: 'Quality preferences',
    subtitle: 'Choose only what matters for each crop.',
    children: [
      for (var index = 0; index < _items.length; index++)
        if (_items[index].crop != null)
          _cropSettingsCard(index, 'Quality · ${_items[index].crop!.name}', [
            _selectionRow(
              'Grade',
              _grades,
              _items[index].grade,
              (value) => _items[index].grade = value,
            ),
            _selectionRow(
              'Size',
              _sizes,
              _items[index].size,
              (value) => _items[index].size = value,
            ),
            _selectionRow(
              'Freshness',
              _freshness,
              _items[index].freshness,
              (value) => _items[index].freshness = value,
            ),
            _textField(
              controller: _items[index].instructions,
              label: 'Additional instructions (optional)',
              hint: 'Handling or quality notes for this crop',
              maxLines: 2,
            ),
          ]),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _pickImage,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: Text(_attachmentName ?? 'Add a reference image (optional)'),
        style: OutlinedButton.styleFrom(
          foregroundColor: _blue,
          minimumSize: const Size.fromHeight(45),
        ),
      ),
    ],
  );

  Widget _priceStep() => _sectionCard(
    title: 'Price preference',
    subtitle: 'Set a price for each crop or invite farmers to make offers.',
    children: [
      for (var index = 0; index < _items.length; index++)
        if (_items[index].crop != null)
          _cropSettingsCard(index, 'Price · ${_items[index].crop!.name}', [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _priceTypes
                  .map(
                    (type) => _choice(
                      type,
                      selected: _items[index].priceType == type,
                      onTap: () =>
                          setState(() => _items[index].priceType = type),
                    ),
                  )
                  .toList(),
            ),
            if (_items[index].priceType == 'Fixed price' ||
                _items[index].priceType == 'Maximum price') ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _textField(
                      controller: _items[index].price,
                      label: '₹ Price',
                      hint: 'Enter amount',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _dropdown(
                      label: 'Per unit',
                      value: _items[index].priceUnit,
                      options: _units,
                      onChanged: (value) =>
                          setState(() => _items[index].priceUnit = value),
                    ),
                  ),
                ],
              ),
            ],
          ]),
    ],
  );

  Widget _deliveryStep() => _sectionCard(
    title: 'Delivery details',
    subtitle: 'Choose a destination and when you need the produce.',
    children: [
      _textField(
        controller: _address,
        label: 'Delivery address / town',
        hint: 'Enter address or town',
      ),
      const SizedBox(height: 10),
      _dropdown(
        label: 'District',
        value: _district,
        options: maharashtraDistricts,
        hint: 'Select district',
        onChanged: (value) => setState(() => _district = value),
      ),
      const SizedBox(height: 10),
      _textField(
        controller: _pin,
        label: 'PIN code',
        hint: '6-digit PIN code',
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 6,
      ),
      const SizedBox(height: 10),
      _dateTile(
        title: 'Required delivery date',
        value: _deliveryDate,
        onTap: () async {
          final date = await _pickDate(_deliveryDate);
          if (date != null) setState(() => _deliveryDate = date);
        },
      ),
      const SizedBox(height: 12),
      _label('Delivery preference'),
      Wrap(
        spacing: 6,
        children: _deliveryPreferences
            .map(
              (value) => _choice(
                value,
                selected: _deliveryPreference == value,
                onTap: () => setState(() => _deliveryPreference = value),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 5),
      _textField(
        controller: _transport,
        label: 'Transport arrangement (optional)',
        hint: 'Add a short preference',
      ),
      const Divider(height: 25),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        activeThumbColor: _blue,
        title: const Text(
          'Apply these delivery details to all crops',
          style: TextStyle(color: _ink, fontSize: 13),
        ),
        value: _sameDelivery,
        onChanged: (value) => setState(() => _sameDelivery = value),
      ),
      if (!_sameDelivery)
        for (var index = 0; index < _items.length; index++)
          if (_items[index].crop != null) ...[
            const SizedBox(height: 8),
            _cropSettingsCard(index, 'Delivery · ${_items[index].crop!.name}', [
              _textField(
                controller: _items[index].deliveryAddress,
                label: 'Different delivery location (optional)',
                hint: 'Leave blank to use the main address',
              ),
              const SizedBox(height: 8),
              _dateTile(
                title: 'Different delivery date (optional)',
                value: _items[index].deliveryDate,
                onTap: () async {
                  final date = await _pickDate(_items[index].deliveryDate);
                  if (date != null) {
                    setState(() => _items[index].deliveryDate = date);
                  }
                },
              ),
            ]),
          ],
    ],
  );

  Widget _audienceStep() => _sectionCard(
    title: 'Who can respond?',
    subtitle: 'Choose who should see this requirement.',
    children: [
      _selectCard(
        title: 'All eligible farmers',
        subtitle: 'Visible to farmers matching your crop and criteria.',
        icon: Icons.groups_2_outlined,
        selected: _visibility == 'All eligible farmers',
        onTap: () => setState(() => _visibility = 'All eligible farmers'),
      ),
      const SizedBox(height: 9),
      _selectCard(
        title: 'Selected farmers',
        subtitle: 'Invite farmers from the directory.',
        icon: Icons.person_search_outlined,
        selected: _visibility == 'Selected farmers',
        onTap: () => setState(() => _visibility = 'Selected farmers'),
      ),
      if (_visibility == 'Selected farmers') ...[
        const SizedBox(height: 12),
        _textField(
          controller: _farmerSearch,
          label: 'Search farmers',
          hint: 'Search by farmer or FPO name',
          prefixIcon: Icons.search_rounded,
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _dropdown(
                label: 'District filter',
                value: null,
                options: maharashtraDistricts,
                hint: 'Any district',
                onChanged: (_) => _showDirectoryNotice(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _dropdown(
                label: 'Crop filter',
                value: null,
                options: cropCatalog.map((crop) => crop.name).toList(),
                hint: 'Any crop',
                onChanged: (_) => _showDirectoryNotice(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _bluePale,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: _blue, size: 19),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'The farmer directory and invitation service are not connected in this UI preview. No sample farmers are shown.',
                  style: TextStyle(color: _blueDark, fontSize: 11, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        if (_selectedFarmers.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: _selectedFarmers
                .map(
                  (name) => InputChip(
                    label: Text(name),
                    onDeleted: () =>
                        setState(() => _selectedFarmers.remove(name)),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    ],
  );

  Widget _deadlineStep() => _sectionCard(
    title: 'Offer deadline',
    subtitle: 'Choose when farmers should stop sending offers.',
    children: [
      _dateTile(
        title: 'Last date and time to receive offers',
        value: _offerDeadline,
        showTime: true,
        onTap: _pickDeadline,
      ),
      const SizedBox(height: 13),
      _textField(
        controller: _message,
        label: 'Message for farmers (optional)',
        hint: 'Share any additional instructions',
        maxLines: 3,
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _pickImage,
        icon: const Icon(Icons.attach_file_rounded),
        label: Text(_attachmentName ?? 'Attach an image (optional)'),
        style: OutlinedButton.styleFrom(
          foregroundColor: _blue,
          minimumSize: const Size.fromHeight(45),
        ),
      ),
      if (_attachmentName != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _attachmentName = null),
            icon: const Icon(Icons.close, size: 16),
            label: Text('Remove $_attachmentName'),
          ),
        ),
    ],
  );

  Widget _previewStep() {
    final title = _title.text.trim().isEmpty
        ? _suggestedTitle
        : _title.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionCard(
          title: 'Review your requirement',
          subtitle: 'Check the details before saving or publishing.',
          children: [
            _previewRow('Title', title),
            _previewRow('Purpose', _purpose),
            _previewRow('Visibility', _visibility),
            _previewRow(
              'Delivery',
              '${_address.text.trim()}, ${_district ?? ''} ${_pin.text.trim()}',
            ),
            _previewRow(
              'Delivery date',
              _deliveryDate == null
                  ? 'Not selected'
                  : _formatDate(_deliveryDate!),
            ),
            _previewRow('Offer deadline', _formatDateTime(_offerDeadline)),
            const Divider(height: 20),
            for (var index = 0; index < _items.length; index++)
              _previewCrop(_items[index], index),
            if (_message.text.trim().isNotEmpty)
              _previewRow('Message', _message.text.trim()),
            if (_attachmentName != null)
              _previewRow('Attachment', _attachmentName!),
          ],
        ),
        const SizedBox(height: 11),
        const Text(
          'Preview only · publishing here changes the session UI and does not send this to farmers yet.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
        ),
      ],
    );
  }

  Widget _previewCrop(_CropForm item, int index) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F9FD),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFDCEAF4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.crop?.name ?? 'Crop ${index + 1}',
          style: const TextStyle(color: _blueDark, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 5),
        Text(
          '${item.quantity.text} ${item.unit} · Grade ${item.grade} · ${item.freshness}',
          style: const TextStyle(color: _ink, fontSize: 12),
        ),
        Text(
          '${item.priceType}${item.price.text.isNotEmpty ? ' · ₹${item.price.text}/${item.priceUnit}' : ''}',
          style: const TextStyle(color: _muted, fontSize: 11),
        ),
        Text(
          'Delivery: ${item.deliveryAddress.text.trim().isEmpty ? _address.text.trim() : item.deliveryAddress.text.trim()} · ${_formatDate(item.deliveryDate ?? _deliveryDate ?? DateTime.now())}',
          style: const TextStyle(color: _muted, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _previewRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value.trim().isEmpty ? '—' : value,
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _cropSettingsCard(int index, String title, List<Widget> children) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFE),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD8E8F4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _blueDark,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            ...children,
          ],
        ),
      );

  Widget _selectionRow(
    String label,
    List<String> options,
    String selected,
    ValueChanged<String> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          runSpacing: 3,
          children: options
              .map(
                (value) => _choice(
                  value,
                  selected: selected == value,
                  onTap: () => setState(() => onChanged(value)),
                ),
              )
              .toList(),
        ),
      ],
    ),
  );

  Widget _selectCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) => Material(
    color: selected ? _bluePale : Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _blue : const Color(0xFFD6E5F0),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? _blue : _muted),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? _blue : _muted,
              size: 19,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _choice(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    selectedColor: _blue,
    backgroundColor: Colors.white,
    showCheckmark: false,
    labelStyle: TextStyle(
      color: selected ? Colors.white : _blueDark,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    ),
    side: BorderSide(color: selected ? _blue : const Color(0xFFD6E5F0)),
  );

  Widget _footer() => Container(
    padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFDDE9F2))),
    ),
    child: _step == 7
        ? Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _step = 0),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blueDark,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _saveDraft,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Save draft'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Publish'),
                ),
              ),
            ],
          )
        : Row(
            children: [
              if (_step > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _step--),
                  child: const Text('Back'),
                ),
              const Spacer(),
              FilledButton.icon(
                key: const ValueKey('requirement-next'),
                onPressed: _continue,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Continue'),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(140, 46),
                ),
              ),
            ],
          ),
  );

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD8E8F4)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C104B7C),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: _muted, fontSize: 11, height: 1.4),
        ),
        const SizedBox(height: 13),
        ...children,
      ],
    ),
  );

  Widget _label(String text) => Text(
    text,
    style: const TextStyle(
      color: _blueDark,
      fontSize: 12,
      fontWeight: FontWeight.w800,
    ),
  );

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    int? maxLength,
  }) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    maxLines: maxLines,
    maxLength: maxLength,
    style: const TextStyle(color: _ink, fontSize: 13),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, color: _blue),
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
      labelStyle: const TextStyle(color: _muted, fontSize: 12),
      hintStyle: const TextStyle(color: _muted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD6E5F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD6E5F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
    ),
  );

  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String> onChanged,
    String? hint,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    menuMaxHeight: 360,
    style: const TextStyle(color: _ink, fontSize: 12),
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
      labelStyle: const TextStyle(color: _muted, fontSize: 11),
      contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD6E5F0)),
      ),
    ),
    hint: hint == null
        ? null
        : Text(hint, style: const TextStyle(color: _muted, fontSize: 11)),
    items: options
        .map((option) => DropdownMenuItem(value: option, child: Text(option)))
        .toList(),
    onChanged: (next) {
      if (next != null) onChanged(next);
    },
  );

  Widget _dateTile({
    required String title,
    required DateTime? value,
    required VoidCallback onTap,
    bool showTime = false,
  }) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(12),
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 11),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFD6E5F0)),
      ),
      tileColor: const Color(0xFFF8FBFE),
      leading: const Icon(Icons.calendar_month_outlined, color: _blue),
      title: Text(title, style: const TextStyle(color: _ink, fontSize: 12)),
      subtitle: Text(
        value == null
            ? 'Select date${showTime ? ' and time' : ''}'
            : showTime
            ? _formatDateTime(value)
            : _formatDate(value),
        style: TextStyle(
          color: value == null ? _muted : _blueDark,
          fontSize: 11,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: _muted),
    ),
  );

  String get _suggestedTitle {
    final crop = _items.firstOrNull?.crop?.name;
    return crop == null
        ? 'e.g. Fresh onion for wholesale'
        : '$crop requirement';
  }

  Future<CropOption?> _chooseCrop() async {
    final search = TextEditingController();
    final crop = await showModalBottomSheet<CropOption>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final matches = cropCatalog
              .where(
                (item) =>
                    item.name.toLowerCase().contains(
                      search.text.trim().toLowerCase(),
                    ) ||
                    item.category.toLowerCase().contains(
                      search.text.trim().toLowerCase(),
                    ),
              )
              .toList();
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.viewInsetsOf(context).bottom + 12,
              ),
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height * .72,
                child: Column(
                  children: [
                    const Text(
                      'Choose a crop',
                      style: TextStyle(
                        color: _blueDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: search,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search crop',
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (context, index) {
                          final item = matches[index];
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: _bluePale,
                              child: Icon(Icons.eco_outlined, color: _blue),
                            ),
                            title: Text(item.name),
                            subtitle: Text(item.category),
                            onTap: () => Navigator.pop(context, item),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    search.dispose();
    return crop;
  }

  Future<DateTime?> _pickDate(DateTime? current) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: _blue),
        ),
        child: child!,
      ),
    );
  }

  Future<void> _pickDeadline() async {
    final date = await _pickDate(_offerDeadline);
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_offerDeadline),
    );
    if (time == null || !mounted) return;
    setState(
      () => _offerDeadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
      );
      if (image != null && mounted) {
        setState(() => _attachmentName = image.name);
      }
    } on PlatformException {
      if (mounted) _showMessage('Could not open the image picker. Try again.');
    }
  }

  void _setType(String type) {
    if (type == 'Single crop' && _items.length > 1) {
      _showMessage('Remove extra crop items before switching to single crop.');
      return;
    }
    setState(() => _type = type);
  }

  void _showDirectoryNotice() => _showMessage(
    'Farmer directory filters will be connected when the backend is added.',
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _continue() {
    final error = _validateStep();
    if (error != null) {
      _showMessage(error);
      return;
    }
    setState(() => _step++);
  }

  String? _validateStep([int? step]) {
    switch (step ?? _step) {
      case 1:
        if (_items.any((item) => item.crop == null)) {
          return 'Select a crop for every crop item.';
        }
        for (final item in _items) {
          final amount = double.tryParse(item.quantity.text.trim());
          if (amount == null || !amount.isFinite || amount <= 0) {
            return 'Enter a valid required quantity for each crop.';
          }
          final minimum = item.minimum.text.trim();
          if (minimum.isNotEmpty) {
            final minAmount = double.tryParse(minimum);
            if (minAmount == null || minAmount <= 0 || minAmount > amount) {
              return 'Minimum quantity must be positive and no greater than the required amount.';
            }
          }
        }
      case 3:
        for (final item in _items) {
          if (item.priceType == 'Fixed price' ||
              item.priceType == 'Maximum price') {
            final price = double.tryParse(item.price.text.trim());
            if (price == null || !price.isFinite || price <= 0) {
              return 'Enter a valid price for each fixed or maximum price crop.';
            }
          }
        }
      case 4:
        if (_address.text.trim().isEmpty) {
          return 'Enter a delivery address or town.';
        }
        if (_district == null) return 'Select a delivery district.';
        if (!RegExp(r'^\d{6}$').hasMatch(_pin.text.trim())) {
          return 'Enter a valid 6-digit PIN code.';
        }
        if (_deliveryDate == null) return 'Select a required delivery date.';
      case 5:
        if (_visibility == 'Selected farmers' && _selectedFarmers.isEmpty) {
          return 'No farmer directory is connected yet. Choose all eligible farmers for this preview.';
        }
      case 6:
        if (!_offerDeadline.isAfter(DateTime.now())) {
          return 'Choose an offer deadline in the future.';
        }
    }
    return null;
  }

  void _saveDraft() => _finish(_RequirementStatus.draft);

  void _publish() {
    for (final step in [1, 3, 4, 5, 6]) {
      final error = _validateStep(step);
      if (error != null) {
        _showMessage(error);
        setState(() => _step = step);
        return;
      }
    }
    _finish(_RequirementStatus.published);
  }

  void _finish(_RequirementStatus status) {
    final address = _address.text.trim();
    final date = _deliveryDate ?? DateTime.now();
    final cropItems = _items
        .map((item) {
          final overrideAddress = _sameDelivery
              ? address
              : item.deliveryAddress.text.trim().isEmpty
              ? address
              : item.deliveryAddress.text.trim();
          return item.toItem(address: overrideAddress, date: date);
        })
        .toList(growable: false);
    final title = _title.text.trim().isEmpty
        ? '${cropItems.first.crop} requirement'
        : _title.text.trim();
    Navigator.pop(
      context,
      _BuyerRequirement(
        id: widget.initial?.id ?? '',
        title: title,
        purpose: _purpose,
        items: cropItems,
        deliveryAddress: address,
        district: _district!,
        pinCode: _pin.text.trim(),
        deliveryDate: date,
        deliveryPreference: _deliveryPreference,
        transport: _transport.text.trim(),
        sameDelivery: _sameDelivery,
        visibility: _visibility,
        selectedFarmers: _selectedFarmers.toList(),
        offerDeadline: _offerDeadline,
        message: _message.text.trim(),
        attachmentName: _attachmentName,
        status: status,
      ),
    );
  }
}

class _RequirementDetailsSheet extends StatefulWidget {
  const _RequirementDetailsSheet({required this.requirement});

  final _BuyerRequirement requirement;

  @override
  State<_RequirementDetailsSheet> createState() =>
      _RequirementDetailsSheetState();
}

class _RequirementDetailsSheetState extends State<_RequirementDetailsSheet> {
  late List<_RequirementItem> _items;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.requirement.items);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      minChildSize: .5,
      maxChildSize: .94,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(17, 4, 17, 20),
        children: [
          Text(
            widget.requirement.title,
            style: const TextStyle(
              color: _blueDark,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.requirement.id} · ${_statusLabel(widget.requirement.status)}',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 13),
          _detailsCard(
            title: 'Buyer',
            children: const [
              Text(
                'Buyer name is not connected',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                'Verification status unavailable in this UI preview',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
          for (var index = 0; index < _items.length; index++)
            _farmerCropCard(index, _items[index]),
          _detailsCard(
            title: 'Delivery & deadline',
            children: [
              Text(
                '${widget.requirement.deliveryAddress}, ${widget.requirement.district} ${widget.requirement.pinCode}',
                style: const TextStyle(color: _ink),
              ),
              const SizedBox(height: 5),
              Text(
                'Delivery by ${_formatDate(widget.requirement.deliveryDate)} · ${widget.requirement.deliveryPreference}',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 5),
              Text(
                'Offers by ${_formatDateTime(widget.requirement.offerDeadline)}',
                style: const TextStyle(
                  color: _blueDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.requirement.message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(widget.requirement.message),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Session preview · offers are not sent to or stored on a server.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 10),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              widget.requirement.copyWith(
                items: List.unmodifiable(_items),
                status: _fulfillmentStatus(),
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _blue,
              minimumSize: const Size.fromHeight(46),
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );

  Widget _farmerCropCard(int index, _RequirementItem item) => _detailsCard(
    title: '${item.crop}${item.variety.isEmpty ? '' : ' · ${item.variety}'}',
    children: [
      Text(
        'Required: ${item.quantity} ${item.unit}${item.minimumQuantity.isEmpty ? '' : ' · minimum ${item.minimumQuantity} ${item.unit}'}',
        style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 4),
      Text(
        'Grade ${item.grade} · ${item.size} · ${item.freshness}',
        style: const TextStyle(color: _muted, fontSize: 12),
      ),
      const SizedBox(height: 4),
      Text(
        '${item.priceType}${item.price.isEmpty ? '' : ' · ₹${item.price}/${item.priceUnit}'}',
        style: const TextStyle(color: _blueDark, fontSize: 12),
      ),
      if (item.deliveryAddress.isNotEmpty || item.deliveryDate != null) ...[
        const SizedBox(height: 4),
        Text(
          'Delivery: ${item.deliveryAddress.isEmpty ? widget.requirement.deliveryAddress : item.deliveryAddress}${item.deliveryDate == null ? '' : ' · ${_formatDate(item.deliveryDate!)}'}',
          style: const TextStyle(color: _muted, fontSize: 11),
        ),
      ],
      if (item.instructions.isNotEmpty) ...[
        const SizedBox(height: 5),
        Text(
          item.instructions,
          style: const TextStyle(color: _ink, fontSize: 12),
        ),
      ],
      if (item.offerCount > 0) ...[
        const SizedBox(height: 6),
        Text(
          '${item.offerCount} offer${item.offerCount == 1 ? '' : 's'} for this crop',
          style: const TextStyle(color: _blue, fontWeight: FontWeight.w700),
        ),
        for (var offerIndex = 0; offerIndex < item.offers.length; offerIndex++)
          _offerCard(index, offerIndex, item.offers[offerIndex]),
      ],
      if ((widget.requirement.status == _RequirementStatus.published ||
              widget.requirement.status ==
                  _RequirementStatus.partiallyFulfilled) &&
          !widget.requirement.offerDeadline.isBefore(DateTime.now())) ...[
        const SizedBox(height: 9),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _submitOffer(index),
            icon: const Icon(Icons.local_offer_outlined),
            label: Text('Submit offer for ${item.crop}'),
            style: FilledButton.styleFrom(backgroundColor: _blue),
          ),
        ),
      ],
    ],
  );

  Widget _detailsCard({
    required String title,
    required List<Widget> children,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFD8E8F4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _blueDark,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );

  Widget _offerCard(
    int itemIndex,
    int offerIndex,
    _OfferPreview offer,
  ) => Container(
    margin: const EdgeInsets.only(top: 7),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F9FD),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: const Color(0xFFDCEAF4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${offer.quantity} ${_items[itemIndex].unit} · ₹${offer.price}/${_items[itemIndex].priceUnit}',
          style: const TextStyle(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Farmer identity unavailable · ${offer.status}',
          style: const TextStyle(color: _muted, fontSize: 10),
        ),
        if (offer.status == 'Pending' &&
            widget.requirement.status != _RequirementStatus.cancelled)
          Wrap(
            spacing: 5,
            children: [
              TextButton(
                onPressed: () =>
                    _updateOffer(itemIndex, offerIndex, 'Accepted'),
                child: const Text('Accept'),
              ),
              TextButton(
                onPressed: () =>
                    _updateOffer(itemIndex, offerIndex, 'Declined'),
                child: const Text('Decline'),
              ),
            ],
          ),
      ],
    ),
  );

  void _updateOffer(int itemIndex, int offerIndex, String status) {
    if (status == 'Accepted') {
      final item = _items[itemIndex];
      final acceptedElsewhere = item.offers
          .asMap()
          .entries
          .where(
            (entry) =>
                entry.key != offerIndex && entry.value.status == 'Accepted',
          )
          .fold<double>(
            0,
            (total, entry) =>
                total + (double.tryParse(entry.value.quantity) ?? 0),
          );
      final selectedQuantity =
          double.tryParse(item.offers[offerIndex].quantity) ?? 0;
      final requested = double.tryParse(item.quantity) ?? double.infinity;
      if (acceptedElsewhere + selectedQuantity > requested) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Accepted offers cannot exceed the requested amount.',
            ),
          ),
        );
        return;
      }
    }
    setState(() {
      _items[itemIndex] = _items[itemIndex].updateOffer(offerIndex, status);
    });
  }

  Future<void> _submitOffer(int index) async {
    final quantity = TextEditingController();
    final price = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final submitted = await showDialog<_OfferPreview>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Offer for ${_items[index].crop}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Available quantity',
                ),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  if (amount == null || !amount.isFinite || amount <= 0) {
                    return 'Enter a valid quantity';
                  }
                  final requested = double.tryParse(_items[index].quantity);
                  if (requested != null && amount > requested) {
                    return 'Offer cannot exceed the requested quantity';
                  }
                  final minimum = double.tryParse(
                    _items[index].minimumQuantity,
                  );
                  if (minimum != null && amount < minimum) {
                    return 'Offer is below the minimum quantity';
                  }
                  if (requested != null &&
                      !_items[index].partial &&
                      amount < requested) {
                    return 'This requirement does not accept partial quantities';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Offer price per ${_items[index].priceUnit}',
                ),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  return amount == null || !amount.isFinite || amount <= 0
                      ? 'Enter a valid price'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(
                  context,
                  _OfferPreview(
                    quantity: quantity.text.trim(),
                    price: price.text.trim(),
                  ),
                );
              }
            },
            child: const Text('Send offer'),
          ),
        ],
      ),
    );
    quantity.dispose();
    price.dispose();
    if (submitted != null && mounted) {
      setState(() => _items[index] = _items[index].withOffer(submitted));
      final status = _fulfillmentStatus();
      Navigator.pop(
        context,
        widget.requirement.copyWith(
          items: List.unmodifiable(_items),
          status: status,
        ),
      );
    }
  }

  _RequirementStatus _fulfillmentStatus() {
    var anyAccepted = false;
    var allItemsFulfilled = true;
    for (final item in _items) {
      final accepted = item.offers
          .where((offer) => offer.status == 'Accepted')
          .fold<double>(
            0,
            (total, offer) => total + (double.tryParse(offer.quantity) ?? 0),
          );
      final required = double.tryParse(item.quantity) ?? double.infinity;
      if (accepted > 0) anyAccepted = true;
      if (accepted < required) allItemsFulfilled = false;
    }
    if (allItemsFulfilled && _items.isNotEmpty) {
      return _RequirementStatus.fulfilled;
    }
    return anyAccepted
        ? _RequirementStatus.partiallyFulfilled
        : widget.requirement.status;
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String _formatDateTime(DateTime date) =>
    '${_formatDate(date)} · ${date.hour % 12 == 0 ? 12 : date.hour % 12}:${date.minute.toString().padLeft(2, '0')} ${date.hour < 12 ? 'AM' : 'PM'}';
