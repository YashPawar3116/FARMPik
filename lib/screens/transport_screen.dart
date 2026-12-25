import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/crop_catalog.dart';

const _transportBrown = Color(0xFF70452B);
const _transportDark = Color(0xFF4A2C1C);
const _transportOrange = Color(0xFFC17A43);
const _transportMuted = Color(0xFF715B4A);
const _transportPanel = Color(0xF9FFFDFC);

class TransportScreen extends StatefulWidget {
  const TransportScreen({super.key});

  @override
  State<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends State<TransportScreen> {
  final List<_TransportRequest> _requests = [];
  final List<_TransportVehicle> _vehicles = [];
  final List<_TransportQuote> _quotes = [];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9EBDD),
    body: Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: .25, sigmaY: .25),
          child: Image.asset(
            'assets/images/background3.png',
            fit: BoxFit.cover,
          ),
        ),
        const ColoredBox(color: Color(0x12FFFFFF)),
        SafeArea(
          child: Column(
            children: [
              _header(),
              Expanded(
                child: ListView(
                  key: const ValueKey('transport-scroll'),
                  padding: const EdgeInsets.fromLTRB(15, 5, 15, 20),
                  children: [
                    _hero(),
                    const SizedBox(height: 12),
                    const Card(color: Color(0xFFFFF4D4), child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Planning only • No bookings are sent, documents verified or trips tracked. Entries are local to this screen.',style: TextStyle(color: Color(0xFF674C20), fontWeight: FontWeight.w600)),
                    )),
                    const SizedBox(height: 12),
                    _requestsPanel(),
                    const SizedBox(height: 11),
                    _vehiclesPanel(),
                    const SizedBox(height: 11),
                    _tripsPanel(),
                    const SizedBox(height: 11),
                    _quotesPanel(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 2, 14, 0),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _transportBrown,
          ),
        ),
        const Expanded(
          child: Column(
            children: [
              Text(
                'FARMPiK',
                style: TextStyle(
                  color: _transportBrown,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                'Market Intelligence',
                style: TextStyle(
                  color: _transportDark,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.notifications_none_rounded, color: _transportBrown),
        const SizedBox(width: 10),
        const CircleAvatar(
          radius: 17,
          backgroundColor: Color(0xFFFFE1C5),
          child: Icon(Icons.person_outline_rounded, color: _transportDark),
        ),
      ],
    ),
  );

  Widget _hero() => SizedBox(
    height: 184,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFFFFF8F1)),
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.transparent, Colors.black, Colors.black],
              stops: [0, .48, 1],
            ).createShader(bounds),
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black,
                  Colors.black,
                  Colors.transparent,
                ],
                stops: [0, .16, .83, 1],
              ).createShader(bounds),
              child: Image.asset(
                'assets/images/logistic.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
              ),
            ),
          ),
          Align(
            alignment: const Alignment(-.92, -.48),
            child: Container(
              width: 185,
              padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFF8F1), Color(0x00FFF8F1)],
                ),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Logistics',
                    style: TextStyle(
                      color: _transportDark,
                      fontFamily: 'serif',
                      fontSize: 27,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 7),
                  SizedBox(
                    width: 58,
                    child: Divider(
                      color: _transportOrange,
                      thickness: 3,
                      height: 3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _requestsPanel() => _panel(
    title: 'Live Matched Requests',
    subtitle: 'Transport requests created from your own delivery details.',
    icon: Icons.local_shipping_outlined,
    action: _actionButton(
      label: 'Create request',
      icon: Icons.add_rounded,
      onPressed: _createRequest,
    ),
    child: _requests.isEmpty
        ? _emptyState(
            icon: Icons.route_outlined,
            title: 'No transport requests yet',
            message:
                'Create a request to add your pickup, destination and load.',
            action: TextButton.icon(
              onPressed: _createRequest,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create transport request'),
              style: TextButton.styleFrom(foregroundColor: _transportBrown),
            ),
          )
        : Column(
            children: [
              for (final request in _requests.reversed) _requestCard(request),
            ],
          ),
  );

  Widget _requestCard(_TransportRequest request) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF9F4),
      border: Border.all(color: const Color(0xFFE4CCB8)),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _iconTile(Icons.agriculture_outlined),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${request.crop} · ${request.quantity} ${request.unit}',
                style: const TextStyle(
                  color: _transportDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${request.origin} → ${request.destination}',
                style: const TextStyle(color: _transportMuted, fontSize: 11),
              ),
              const SizedBox(height: 3),
              Text(
                'Pickup requested ${_formatDate(request.pickupDate)} · Draft',
                style: const TextStyle(color: _transportMuted, fontSize: 10),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Remove request',
          onPressed: () => setState(() => _requests.remove(request)),
          icon: const Icon(
            Icons.close_rounded,
            color: _transportMuted,
            size: 19,
          ),
        ),
      ],
    ),
  );

  Widget _vehiclesPanel() => _panel(
    title: 'Vehicles & Compliance Documents',
    subtitle: 'Add your own vehicle and the document details you have.',
    icon: Icons.fire_truck_outlined,
    action: _actionButton(
      label: 'Add vehicle',
      icon: Icons.add_rounded,
      onPressed: _addVehicle,
    ),
    child: _vehicles.isEmpty
        ? _emptyState(
            icon: Icons.directions_car_filled_outlined,
            title: 'No vehicles added',
            message: 'Vehicle and compliance details will appear here after you add them.',
          )
        : Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final vehicle in _vehicles) _vehicleCard(vehicle)],
          ),
  );

  Widget _vehicleCard(_TransportVehicle vehicle) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF9F4),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE4CCB8)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.local_shipping_outlined, color: _transportBrown),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                vehicle.registration,
                style: const TextStyle(
                  color: _transportDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Remove vehicle',
              onPressed: () => setState(() => _vehicles.remove(vehicle)),
              icon: const Icon(Icons.delete_outline, color: _transportMuted),
            ),
          ],
        ),
        Text(
          '${vehicle.type} · ${vehicle.capacity} ${vehicle.unit}',
          style: const TextStyle(color: _transportMuted, fontSize: 12),
        ),
        const Divider(height: 14),
        _documentLine('RC details', vehicle.rcNumber),
        _documentLine('Insurance details', vehicle.insuranceNumber),
      ],
    ),
  );

  Widget _documentLine(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        const Icon(
          Icons.description_outlined,
          size: 15,
          color: _transportOrange,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: _transportMuted),
          ),
        ),
        Text(
          value == null || value.isEmpty ? 'Not provided' : value,
          style: const TextStyle(
            fontSize: 11,
            color: _transportDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _tripsPanel() => _panel(
    title: 'Trips & Delivery Tracking',
    subtitle: 'Follow confirmed transport when tracking is connected.',
    icon: Icons.location_searching_rounded,
    child: _emptyState(
      icon: Icons.timeline_rounded,
      title: 'No active trips',
      message: 'Tracking details will appear here when a transporter accepts a request.',
    ),
  );

  Widget _quotesPanel() => _panel(
    title: 'Compare Transport Options',
    subtitle: 'Add quotes you have received to compare them side by side.',
    icon: Icons.balance_outlined,
    action: _actionButton(
      label: 'Add quote',
      icon: Icons.add_rounded,
      onPressed: _addQuote,
    ),
    child: _quotes.isEmpty
        ? _emptyState(
            icon: Icons.compare_arrows_rounded,
            title: 'No transport quotes',
            message: 'Quotes entered by you will appear here. No provider prices are prefilled.',
            action: TextButton.icon(
              onPressed: _addQuote,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add a quote'),
              style: TextButton.styleFrom(foregroundColor: _transportBrown),
            ),
          )
        : Column(
            children: [for (final quote in _quotes.reversed) _quoteCard(quote)],
          ),
  );

  Widget _quoteCard(_TransportQuote quote) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF9F4),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE4CCB8)),
    ),
    child: Row(
      children: [
        _iconTile(Icons.local_shipping_outlined, size: 38),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                quote.provider,
                style: const TextStyle(
                  color: _transportDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '₹${quote.price} · quote entered by you',
                style: const TextStyle(color: _transportMuted, fontSize: 11),
              ),
            ],
          ),
        ),
        if (quote.phone.isNotEmpty) ...[
          IconButton(
            tooltip: 'Call provider',
            onPressed: () =>
                _launchContact(Uri(scheme: 'tel', path: quote.phone)),
            icon: const Icon(Icons.call_outlined, color: _transportBrown),
          ),
          IconButton(
            tooltip: 'Message on WhatsApp',
            onPressed: () => _launchContact(
              Uri.https(
                'wa.me',
                '/${quote.phone.replaceAll(RegExp(r'\D'), '')}',
              ),
            ),
            icon: const Icon(Icons.chat_outlined, color: _transportBrown),
          ),
        ],
        IconButton(
          tooltip: 'Remove quote',
          onPressed: () => setState(() => _quotes.remove(quote)),
          icon: const Icon(
            Icons.close_rounded,
            color: _transportMuted,
            size: 19,
          ),
        ),
      ],
    ),
  );

  Widget _panel({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    Widget? action,
  }) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _transportPanel,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE2C7AF)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x160F0804),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _iconTile(icon, size: 40),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _transportDark,
                      fontSize: 15,
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _transportMuted,
                      fontSize: 10,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            if (action != null) ...[const SizedBox(width: 5), action],
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );

  Widget _iconTile(IconData icon, {double size = 42}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFFFFEBD9),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: _transportBrown, size: size * .55),
  );

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 15),
    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFFB97440),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
      minimumSize: const Size(0, 36),
    ),
  );

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF9F4),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFF0E0D2)),
    ),
    child: Column(
      children: [
        Icon(icon, color: _transportOrange, size: 25),
        const SizedBox(height: 5),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _transportDark,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _transportMuted, fontSize: 10),
        ),
        if (action != null) ...[const SizedBox(height: 4), action],
      ],
    ),
  );

  Future<void> _createRequest() async {
    final request = await _openForm<_TransportRequest>(
      _TransportRequestForm(onSave: (value) => Navigator.pop(context, value)),
    );
    if (request != null && mounted) setState(() => _requests.add(request));
  }

  Future<void> _addVehicle() async {
    final vehicle = await _openForm<_TransportVehicle>(
      _TransportVehicleForm(onSave: (value) => Navigator.pop(context, value)),
    );
    if (vehicle != null && mounted) setState(() => _vehicles.add(vehicle));
  }

  Future<void> _addQuote() async {
    final quote = await _openForm<_TransportQuote>(
      _TransportQuoteForm(onSave: (value) => Navigator.pop(context, value)),
    );
    if (quote != null && mounted) setState(() => _quotes.add(quote));
  }

  Future<T?> _openForm<T>(Widget form) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFFFFFBF7),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: form,
    ),
  );

  Future<void> _launchContact(Uri uri) async {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the contact app.')),
      );
    }
  }
}

class _TransportRequest {
  const _TransportRequest({
    required this.crop,
    required this.quantity,
    required this.unit,
    required this.origin,
    required this.destination,
    required this.pickupDate,
  });

  final String crop;
  final String quantity;
  final String unit;
  final String origin;
  final String destination;
  final DateTime pickupDate;
}

class _TransportVehicle {
  const _TransportVehicle({
    required this.type,
    required this.registration,
    required this.capacity,
    required this.unit,
    required this.rcNumber,
    required this.insuranceNumber,
  });

  final String type;
  final String registration;
  final String capacity;
  final String unit;
  final String rcNumber;
  final String insuranceNumber;
}

class _TransportQuote {
  const _TransportQuote({
    required this.provider,
    required this.price,
    required this.phone,
  });

  final String provider;
  final String price;
  final String phone;
}

class _TransportRequestForm extends StatefulWidget {
  const _TransportRequestForm({required this.onSave});

  final ValueChanged<_TransportRequest> onSave;

  @override
  State<_TransportRequestForm> createState() => _TransportRequestFormState();
}

class _TransportRequestFormState extends State<_TransportRequestForm> {
  final _key = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _origin = TextEditingController();
  final _destination = TextEditingController();
  String? _crop;
  String? _unit;
  DateTime? _pickupDate;

  @override
  void dispose() {
    _quantity.dispose();
    _origin.dispose();
    _destination.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _formScaffold(
    context,
    title: 'Create transport request',
    subtitle: 'Enter the actual shipment details. No request is sent yet.',
    form: Form(
      key: _key,
      child: Column(
        children: [
          _formDropdown(
            'Produce',
            _crop,
            cropCatalog.map((crop) => crop.name).toSet().toList()..sort(),
            'Select crop',
            (value) => setState(() => _crop = value),
            validator: (value) => value == null ? 'Select produce' : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _formField(
                  _quantity,
                  'Load quantity',
                  hint: 'Enter amount',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    return parsed != null && parsed > 0
                        ? null
                        : 'Enter a valid load';
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _formDropdown(
                  'Unit',
                  _unit,
                  const ['Kg', 'Quintal', 'MT', 'Tonnes', 'Crates'],
                  'Unit',
                  (value) => setState(() => _unit = value),
                  validator: (value) => value == null ? 'Select unit' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _formField(
            _origin,
            'Pickup location',
            hint: 'Enter pickup village / town',
            validator: _required,
          ),
          const SizedBox(height: 10),
          _formField(
            _destination,
            'Delivery location',
            hint: 'Enter delivery village / town',
            validator: _required,
          ),
          const SizedBox(height: 10),
          _dateFieldWidget(context, _pickupDate, (date) {
            setState(() => _pickupDate = date);
          }),
          const SizedBox(height: 10),
          const Text(
            'This request stays on this device for now; it is not broadcast to transporters.',
            style: TextStyle(color: _transportMuted, fontSize: 11),
          ),
        ],
      ),
    ),
    onSave: () {
      if (!(_key.currentState?.validate() ?? false)) return;
      if (_pickupDate == null) {
        _showFormMessage(context, 'Select a pickup date.');
        return;
      }
      widget.onSave(
        _TransportRequest(
          crop: _crop!,
          quantity: _quantity.text.trim(),
          unit: _unit!,
          origin: _origin.text.trim(),
          destination: _destination.text.trim(),
          pickupDate: _pickupDate!,
        ),
      );
    },
  );
}

class _TransportVehicleForm extends StatefulWidget {
  const _TransportVehicleForm({required this.onSave});

  final ValueChanged<_TransportVehicle> onSave;

  @override
  State<_TransportVehicleForm> createState() => _TransportVehicleFormState();
}

class _TransportVehicleFormState extends State<_TransportVehicleForm> {
  final _key = GlobalKey<FormState>();
  final _registration = TextEditingController();
  final _capacity = TextEditingController();
  final _rc = TextEditingController();
  final _insurance = TextEditingController();
  String? _type;
  String? _unit;

  @override
  void dispose() {
    _registration.dispose();
    _capacity.dispose();
    _rc.dispose();
    _insurance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _formScaffold(
    context,
    title: 'Add vehicle',
    subtitle: 'Only details you enter are shown in your vehicle list.',
    form: Form(
      key: _key,
      child: Column(
        children: [
          _formDropdown(
            'Vehicle type',
            _type,
            const [
              'Mini truck',
              'Truck',
              'Tractor with trolley',
              'Pickup',
              'Refrigerated vehicle',
              'Other',
            ],
            'Select vehicle type',
            (value) => setState(() => _type = value),
            validator: (value) => value == null ? 'Select vehicle type' : null,
          ),
          const SizedBox(height: 10),
          _formField(
            _registration,
            'Registration number',
            hint: 'Enter vehicle registration',
            textCapitalization: TextCapitalization.characters,
            validator: _required,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _formField(
                  _capacity,
                  'Load capacity',
                  hint: 'Enter capacity',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    return parsed != null && parsed > 0
                        ? null
                        : 'Enter valid capacity';
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _formDropdown(
                  'Unit',
                  _unit,
                  const ['Kg', 'Quintal', 'MT'],
                  'Unit',
                  (value) => setState(() => _unit = value),
                  validator: (value) => value == null ? 'Select unit' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _formField(_rc, 'RC reference (optional)', hint: 'Enter RC number'),
          const SizedBox(height: 10),
          _formField(
            _insurance,
            'Insurance reference (optional)',
            hint: 'Enter policy reference',
          ),
          const SizedBox(height: 10),
          const Text(
            'Document files are not uploaded or verified in this UI preview.',
            style: TextStyle(color: _transportMuted, fontSize: 11),
          ),
        ],
      ),
    ),
    onSave: () {
      if (!(_key.currentState?.validate() ?? false)) return;
      widget.onSave(
        _TransportVehicle(
          type: _type!,
          registration: _registration.text.trim().toUpperCase(),
          capacity: _capacity.text.trim(),
          unit: _unit!,
          rcNumber: _rc.text.trim(),
          insuranceNumber: _insurance.text.trim(),
        ),
      );
    },
  );
}

class _TransportQuoteForm extends StatefulWidget {
  const _TransportQuoteForm({required this.onSave});

  final ValueChanged<_TransportQuote> onSave;

  @override
  State<_TransportQuoteForm> createState() => _TransportQuoteFormState();
}

class _TransportQuoteFormState extends State<_TransportQuoteForm> {
  final _key = GlobalKey<FormState>();
  final _provider = TextEditingController();
  final _price = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _provider.dispose();
    _price.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _formScaffold(
    context,
    title: 'Add transport quote',
    subtitle: 'Enter a quote you received from a provider.',
    form: Form(
      key: _key,
      child: Column(
        children: [
          _formField(
            _provider,
            'Provider name',
            hint: 'Enter provider name',
            validator: _required,
          ),
          const SizedBox(height: 10),
          _formField(
            _price,
            'Quoted price (₹)',
            hint: 'Enter quoted amount',
            keyboardType: TextInputType.number,
            validator: (value) {
              final parsed = double.tryParse(value?.trim() ?? '');
              return parsed != null && parsed > 0
                  ? null
                  : 'Enter a valid quote';
            },
          ),
          const SizedBox(height: 10),
          _formField(
            _phone,
            'Contact number (optional)',
            hint: 'Enter provider contact number',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          const Text(
            'Quotes are private local entries. No provider directory or market rates are loaded.',
            style: TextStyle(color: _transportMuted, fontSize: 11),
          ),
        ],
      ),
    ),
    onSave: () {
      if (!(_key.currentState?.validate() ?? false)) return;
      widget.onSave(
        _TransportQuote(
          provider: _provider.text.trim(),
          price: _price.text.trim(),
          phone: _phone.text.trim(),
        ),
      );
    },
  );
}

Widget _formScaffold(
  BuildContext context, {
  required String title,
  required String subtitle,
  required Widget form,
  required VoidCallback onSave,
}) => Padding(
  padding: const EdgeInsets.fromLTRB(17, 18, 17, 14),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: Container(
          width: 38,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFD8BCA2),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        title,
        style: const TextStyle(
          color: _transportDark,
          fontSize: 19,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: const TextStyle(color: _transportMuted, fontSize: 12),
      ),
      const SizedBox(height: 13),
      Flexible(child: SingleChildScrollView(child: form)),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: onSave,
        icon: const Icon(Icons.save_outlined),
        label: const Text('Save details'),
        style: FilledButton.styleFrom(
          backgroundColor: _transportBrown,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(47),
        ),
      ),
    ],
  ),
);

Widget _formDropdown(
  String label,
  String? value,
  List<String> options,
  String hint,
  ValueChanged<String?> onChanged, {
  String? Function(String?)? validator,
}) => DropdownButtonFormField<String>(
  initialValue: value,
  isExpanded: true,
  menuMaxHeight: 340,
  onChanged: onChanged,
  validator: validator,
  decoration: _formDecoration(label),
  hint: Text(
    hint,
    style: const TextStyle(color: _transportMuted, fontSize: 12),
  ),
  style: const TextStyle(color: _transportDark, fontSize: 13),
  items: options
      .map(
        (option) => DropdownMenuItem(
          value: option,
          child: Text(option, overflow: TextOverflow.ellipsis),
        ),
      )
      .toList(growable: false),
);

Widget _formField(
  TextEditingController controller,
  String label, {
  String? hint,
  TextInputType? keyboardType,
  TextCapitalization textCapitalization = TextCapitalization.none,
  String? Function(String?)? validator,
}) => TextFormField(
  controller: controller,
  keyboardType: keyboardType,
  textCapitalization: textCapitalization,
  validator: validator,
  style: const TextStyle(color: _transportDark, fontSize: 13),
  decoration: _formDecoration(label, hint: hint),
);

InputDecoration _formDecoration(String label, {String? hint, Widget? suffix}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFFFF9F4),
      labelStyle: const TextStyle(color: _transportMuted, fontSize: 12),
      hintStyle: const TextStyle(color: _transportMuted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2C7AF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2C7AF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _transportOrange, width: 1.5),
      ),
    );

Future<void> _dateField(
  BuildContext context,
  DateTime? value,
  ValueChanged<DateTime> onSelected,
) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    initialDate: value ?? now,
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: DateTime(now.year + 5),
    builder: (context, child) => Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme
            .copyWith(primary: _transportBrown, onPrimary: Colors.white),
      ),
      child: child!,
    ),
  );
  if (date != null) onSelected(date);
}

Widget _dateFieldWidget(
  BuildContext context,
  DateTime? date,
  ValueChanged<DateTime> onSelected,
) => InkWell(
  onTap: () => _dateField(context, date, onSelected),
  child: InputDecorator(
    decoration: _formDecoration(
      'Pickup date',
      suffix: const Icon(Icons.calendar_month_outlined),
    ),
    child: Text(
      date == null ? 'Select pickup date' : _formatDate(date),
      style: TextStyle(
        color: date == null ? _transportMuted : _transportDark,
        fontSize: 13,
      ),
    ),
  ),
);

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required' : null;

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')} ${_month(date.month)} ${date.year}';

String _month(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];

void _showFormMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
